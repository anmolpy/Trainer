import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import zipfile

root = Path.cwd()
source = root / "android"
out = Path(__file__).resolve().parent
work = out.parent / "work"
work.mkdir(exist_ok=True)
apk = source / "app/build/intermediates/apk/debug/app-debug.apk"
copy = work / "app-debug.apk"
shutil.copy2(apk, copy)
sdk = source / ".toolchain/sdk"
bt = sdk / "build-tools/35.0.0"
jdk = Path("C:/Program Files/Java/jdk-21")
env = {**os.environ, "JAVA_HOME": str(jdk), "ANDROID_HOME": str(sdk)}
if len(os.sys.argv) > 1:
    env["GRADLE_OPTS"] = "-Dorg.gradle.native=false"
    env["GRADLE_USER_HOME"] = str(work / "gradle-home")
    if os.sys.argv[-1] == "cached":
        env["GRADLE_RO_DEP_CACHE"] = str(Path.home() / ".gradle/caches")

def run(name, args, cwd=root):
    try:
        proc = subprocess.run([str(a) for a in args], cwd=cwd, env=env,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        result = proc.stdout.decode("utf-8", errors="replace")
        result = re.sub(r"(?i)C:[/\\\\]+Users[/\\\\]+[^/\\\\\r\n]+", "<user-home>", result)
        if name == "devices":
            result = re.sub(r"(?m)^\S+(?=\s+(?:device|offline|unauthorized)\b)", "<serial-redacted>", result)
        (out / (name + ".txt")).write_text(f"exit={proc.returncode}\n{result}", encoding="utf-8")
        print(name, proc.returncode, flush=True)
    except OSError as error:
        print(name, type(error).__name__, flush=True)

if os.sys.argv[-1] in {"cached", "robolectric"}:
    env["GRADLE_RO_DEP_CACHE"] = str(Path.home() / ".gradle/caches")
    project = work / "project"
    gradle = source / ".toolchain/gradle-8.13/bin/gradle.bat"
    if os.sys.argv[-1] == "robolectric":
        jars = work / "robolectric-jars"
        jars.mkdir(exist_ok=True)
        for jar in (Path.home() / ".m2/repository/org/robolectric").rglob("android-all*.jar"):
            shutil.copy2(jar, jars / jar.name)
        init = work / "offline-tests.gradle"
        init.write_text("allprojects { tasks.withType(Test).configureEach { "
                        "systemProperty 'robolectric.offline', 'true'; "
                        "systemProperty 'robolectric.dependency.dir', '"
                        + jars.as_posix() + "' } }", encoding="utf-8")
        run("robolectric-offline", [gradle, "--offline", "--no-daemon", "--console", "plain",
            "-I", init, ":app:testDebugUnitTest", ":app:testReleaseUnitTest", "--continue"], project)
        raise SystemExit
    run("release-checks-cached", [gradle, "--offline", "--no-daemon", "--console", "plain",
        ":app:lintRelease", ":core:test", ":app:testDebugUnitTest", ":app:testReleaseUnitTest", "--continue"], project)
    run("release-dependencies-cached", [gradle, "--offline", "--no-daemon", "--console", "plain",
        ":app:dependencies", "--configuration", "releaseRuntimeClasspath"], project)
    raise SystemExit

run("apk-badging", [bt / "aapt.exe", "dump", "badging", copy])
run("apk-manifest", [bt / "aapt.exe", "dump", "xmltree", copy, "AndroidManifest.xml"])
run("apk-signature", [bt / "apksigner.bat", "verify", "--verbose", "--print-certs", copy])
run("apk-alignment", [bt / "zipalign.exe", "-c", "-P", "16", "-v", "4", copy])
run("adb-version", [sdk / "platform-tools/adb.exe", "version"])
run("devices", [sdk / "platform-tools/adb.exe", "devices", "-l"])
run("aapt-version", [bt / "aapt.exe", "version"])
run("apksigner-version", [bt / "apksigner.bat", "version"])
run("java-version", [jdk / "bin/java.exe", "-version"])
run("source-head", ["git", "rev-parse", "HEAD"])
run("tracked-android", ["git", "ls-files", "--", "android"])
run("android-status", ["git", "status", "--short", "--", "android"])
with zipfile.ZipFile(copy) as archive:
    dex = {i.filename: i.file_size for i in archive.infolist() if re.fullmatch(r"classes\d*\.dex", i.filename)}
    native = [p for p in archive.namelist() if p.endswith(".so")]
    if native:
        library = work / "libandroidx.graphics.path.so"
        library.write_bytes(archive.read(native[0]))
        run("elf-headers", ["readelf", "-W", "-h", "-l", "-d", library])
        run("readelf-version", ["readelf", "--version"])
    versions = [(p, archive.read(p).decode(errors="replace").strip()) for p in archive.namelist()
                if p.startswith("META-INF/") and p.endswith(".version")]
    files = [f"{p.name} {p.stat().st_size} {hashlib.sha256(p.read_bytes()).hexdigest()}"
             for p in [apk, source / "app/build/outputs/apk/debug/app-debug.apk"] if p.is_file()]
    (out / "apk-inventory.txt").write_text("\n".join([*files, f"DEX {dex}; total={sum(dex.values())}",
        f"Native libraries: {native}", *[f"{p} {v}" for p, v in versions]]), encoding="utf-8")

project = work / "project"
shutil.copytree(source, project, dirs_exist_ok=True,
                ignore=shutil.ignore_patterns("build", ".toolchain", ".gradle", ".idea", ".kotlin", "local.properties"))
gradle = source / ".toolchain/gradle-8.13/bin/gradle.bat"
run("gradle-version", [gradle, "--version"], project)
run("release-checks", [gradle, "--offline", "--no-daemon", "--console", "plain", ":app:lintRelease",
    ":core:test", ":app:testDebugUnitTest", ":app:testReleaseUnitTest", "--continue"], project)
run("release-dependencies", [gradle, "--offline", "--no-daemon", "--console", "plain", ":app:dependencies",
    "--configuration", "releaseRuntimeClasspath"], project)
