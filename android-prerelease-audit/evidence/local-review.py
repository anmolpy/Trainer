import re
import subprocess
from pathlib import Path
from xml.etree import ElementTree
import zipfile

root = Path("android")
out = Path(__file__).resolve().parent
rules = {
    "private_key_header": rb"-----BEGIN (?:[A-Z0-9]+ )*PRIVATE KEY-----",
    "recognizable_token": rb"(?:AIza[0-9A-Za-z_-]{35}|gh[pousr]_[0-9A-Za-z]{30,}|AKIA[0-9A-Z]{16}|sk_live_[0-9A-Za-z]{12,}|sb_secret_[0-9A-Za-z_-]{12,})",
    "jwt_form": rb"eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{10,}",
}
lines = []
paths = list((root / "app/src").rglob("*")) + list((root / "core/src").rglob("*"))
paths += list(root.glob("*.kts")) + list(root.glob("*/*.kts"))
sources = [p for p in paths if p.is_file()]
for kind, pattern in rules.items():
    hits = [str(p) for p in sources if re.search(pattern, p.read_bytes())]
    lines.append(f"Source {kind}: {len(hits)} files; locations={hits}")
    with zipfile.ZipFile(out.parent / "work/app-debug.apk") as archive:
        hits = [p for p in archive.namelist() if not p.endswith("/") and re.search(pattern, archive.read(p))]
        lines.append(f"APK {kind}: {len(hits)} entries; locations={hits}")
    history = subprocess.run(["git", "log", "--all", "--format=", "-p", "--", "android"],
                             capture_output=True, check=True).stdout
    lines.append(f"Android git history {kind}: {len(re.findall(pattern, history))} matches; patch bytes examined={len(history)}")
for name, pattern in {
    "network_or_webview": rb"\b(?:HttpURLConnection|OkHttpClient|Retrofit|WebView|TrustManager|HostnameVerifier|Socket)\b",
    "crypto_or_dynamic_loading": rb"\b(?:Cipher|SecretKeySpec|DexClassLoader|ObjectInputStream|PathClassLoader)\b",
    "logging_or_clipboard": rb"\b(?:Log\.[vdiew]|println\(|ClipboardManager)\b",
    "billing_or_cloud_sdk": rb"(?i)\b(?:billingclient|firebase|supabase|admob|sentry|leakcanary|openai)\b",
    "privacy_policy_surface": rb"(?i)privacy policy|privacy notice",
}.items():
    hits = []
    for path in sources:
        if path.suffix in {".kt", ".kts", ".xml"} and "src\\test" not in str(path):
            hits.extend(f"{path}:{index}" for index, line in enumerate(path.read_bytes().splitlines(), 1)
                        if re.search(pattern, line))
    lines.append(f"{name}: {hits}")
for project in ("core", "app"):
    for path in sorted((root / project / "build/test-results").rglob("TEST-*.xml")):
        suite = ElementTree.parse(path).getroot()
        counts = ", ".join(f"{key}={suite.attrib.get(key)}" for key in ("tests", "failures", "errors", "skipped"))
        lines.append(f"Pre-existing result {project}/{path.name}: {counts}. No artifact linkage claimed.")
(out / "local-review.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
