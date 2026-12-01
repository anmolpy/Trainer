import hashlib
import json
from pathlib import Path
import re
import subprocess
from xml.etree import ElementTree
import zipfile

out = Path(__file__).resolve().parent
base = out.parent
source = Path("android")
artifact = source / "app/build/intermediates/apk/debug/app-debug.apk"
document = json.loads((base / "findings.json").read_text(encoding="utf-8"))
report = (base / "audit-report.md").read_text(encoding="utf-8")
digest = hashlib.sha256(artifact.read_bytes()).hexdigest()
assert digest == document["artifactSha256"] and digest in report
assert digest == hashlib.sha256((base / "work/app-debug.apk").read_bytes()).hexdigest()
assert document["verdict"] == "NO-GO" and "NO-GO" in report
assert [f["id"] for f in document["findings"]] == re.findall(r"^### ((?:REL|PRIV|SIZE|UX)-\d+) ", report, re.M)
assert not list((source / "app/build").rglob("*.aab"))
manifest = (out / "apk-manifest.txt").read_text(encoding="utf-8")
assert all(re.search(flag + r".*=\(type 0x12\)0xffffffff", manifest) for flag in ["debuggable", "testOnly"])
assert "CN=Android Debug" in (out / "apk-signature.txt").read_text()
with zipfile.ZipFile(artifact) as apk:
    assert [p for p in apk.namelist() if p.endswith(".so")] == ["lib/x86_64/libandroidx.graphics.path.so"]
assert not subprocess.check_output(["git", "ls-files", "--", "android"]).strip()
assert digest != hashlib.sha256((source / "app/build/outputs/apk/debug/app-debug.apk").read_bytes()).hexdigest()
settings = next((source / "app/src/main").rglob("SettingsScreen.kt")).read_text(encoding="utf-8")
assert "Your training stays on this device" in settings and not re.search(r"privacy policy|privacy notice", settings, re.I)
subprocess.run(["git", "apply", "--check", str(base / "proposed-fixes.diff")], check=True)

lines = ["Re-verified original and copy hash, no AAB, APK debug/test flags and signer, x86-64-only native content, "
         "untracked source and distinct output APK, missing in-app policy, findings parity, and dry-run patch checks.",
         "Privacy policy URL status taken from the supplied brief."]
for project, suite in [("core", "test"), ("app", "testDebugUnitTest"), ("app", "testReleaseUnitTest")]:
    for path in (base / "work/project" / project / "build/test-results" / suite).glob("TEST-*.xml"):
        root = ElementTree.parse(path).getroot()
        counts = ", ".join(f"{key}={root.attrib[key]}" for key in ("tests", "failures", "errors", "skipped"))
        lines.append(f"{project}:{suite}: {counts}")

# Check output text, never print the contents of a candidate match.
markers = re.compile(r"(?i)C:[/\\\\]+Users[/\\\\]+[^\s/\\\\]+|-----BEGIN [A-Z ]*PRIVATE KEY-----"
                     r"|AIza[\w-]{35}|gh[pousr]_[\w]{30,}|sk_live_[\w]{12,}|sb_secret_[\w-]{12,}")
checks = [*out.glob("*.txt"), base / "audit-report.md", base / "findings.json", base / "proposed-fixes.diff"]
assert not any(markers.search(p.read_text(encoding="utf-8")) for p in checks)
lines.append("Saved text evidence passed the path and recognizable-secret pattern review.")
(out / "final-verification.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("\n".join(lines))
