import hashlib
import json
import os
from pathlib import Path
import subprocess
import zipfile

root = Path.cwd()
out = Path(__file__).resolve().parent / "arm64"
out.mkdir(exist_ok=True)
bundle = root / "android/app/release/app-release.aab"
java = Path("C:/Program Files/Java/jdk-21/bin/java.exe")
cache = Path.home() / ".gradle/caches/modules-2/files-2.1"
deps = {
    "com.android.tools.build": ["bundletool", "aapt2-proto"],
    "com.google.auto.value": ["auto-value-annotations"],
    "com.google.errorprone": ["error_prone_annotations"],
    "com.google.guava": ["guava", "failureaccess", "listenablefuture"],
    "com.google.protobuf": ["protobuf-java", "protobuf-java-util"],
    "com.google.dagger": ["dagger"],
    "javax.inject": ["javax.inject"],
    "org.bitbucket.b_c": ["jose4j"],
    "org.slf4j": ["slf4j-api"],
    "com.google.code.gson": ["gson"],
}
classpath = []
for group, names in deps.items():
    for name in names:
        candidates = sorted((cache / group / name).glob(f"*/*/{name}-*.jar"), reverse=True)
        candidates = [p for p in candidates if p.name == f"{name}-{p.parent.parent.name}.jar"]
        fixed = {"bundletool": "1.18.1", "aapt2-proto": "8.13.2-14304508"}.get(name)
        matching = [p for p in candidates if p.parent.parent.name == fixed]
        if matching or candidates:
            classpath.append(str((matching or candidates)[0]))

def run(name, args):
    proc = subprocess.run([str(a) for a in args], capture_output=True, text=True, errors="replace", timeout=75)
    details = (proc.stdout + proc.stderr).replace(str(Path.home()), "<user-home>")
    (out / (name + ".txt")).write_text(f"exit={proc.returncode}\n{details}", encoding="utf-8")
    print(name, proc.returncode, details[-1400:], flush=True)
    if proc.returncode:
        raise SystemExit(proc.returncode)

tool = [java, "-cp", os.pathsep.join(classpath), "com.android.tools.build.bundletool.BundleToolMain"]
run("validate", [*tool, "validate", f"--bundle={bundle}"])
spec = out / "arm64-device.json"
spec.write_text(json.dumps({"supportedAbis": ["arm64-v8a"], "supportedLocales": ["en"],
                            "screenDensity": 420, "sdkVersion": 36}) + "\n", encoding="utf-8")
apks = out / "trainer-arm64.apks"
aapt = root / "android/.toolchain/sdk/build-tools/35.0.0/aapt2.exe"
run("build-apks", [*tool, "build-apks", f"--bundle={bundle}", f"--output={apks}",
                   f"--device-spec={spec}", f"--aapt2={aapt}", "--overwrite"])
lines = [f"AAB SHA-256: {hashlib.sha256(bundle.read_bytes()).hexdigest()}",
         "bundletool: 1.18.1; synthetic arm64-v8a-only API 36 device; local APK test signing."]
with zipfile.ZipFile(apks) as package:
    for name in package.namelist():
        if not name.endswith(".apk"):
            continue
        apk = out / Path(name).name
        apk.write_bytes(package.read(name))
        with zipfile.ZipFile(apk) as split:
            native = [p for p in split.namelist() if p.endswith(".so")]
        lines.append(f"{name}: {native}")
        if native:
            assert all(p.startswith("lib/arm64-v8a/") for p in native)
            run("zipalign", [root / "android/.toolchain/sdk/build-tools/35.0.0/zipalign.exe",
                             "-c", "-P", "16", "4", apk])
assert any("lib/arm64-v8a/libandroidx.graphics.path.so" in line for line in lines)
(out / "inventory.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("\n".join(lines))
