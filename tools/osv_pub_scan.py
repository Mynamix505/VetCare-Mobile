"""SCA для Dart/Flutter-залежностей (ПЗ № 18): перевіряє пакети з pubspec.lock за базою OSV.dev.

Використання: python tools/osv_pub_scan.py pubspec.lock
Код виходу 1, якщо знайдено вразливі пакети (придатно для CI-гейта).
"""
import json
import re
import sys
import urllib.request

OSV_BATCH = "https://api.osv.dev/v1/querybatch"
DIRECT = {"dio", "provider", "flutter_screenutil", "flutter_lints"}


def hosted_packages(lock_text):
    pattern = r'^  (\S+):\n(?:    .*\n)*?    source: hosted\n    version: "([^"]+)"'
    return re.findall(pattern, lock_text, re.M)


def main(path):
    packages = hosted_packages(open(path, encoding="utf-8").read())
    query = {"queries": [{"package": {"name": n, "ecosystem": "Pub"}, "version": v} for n, v in packages]}
    request = urllib.request.Request(OSV_BATCH, json.dumps(query).encode(), {"Content-Type": "application/json"})
    results = json.load(urllib.request.urlopen(request, timeout=30))["results"]
    print(f"Scanned {len(packages)} hosted Pub packages from {path} (OSV.dev, ecosystem Pub)")
    vulnerable = 0
    for (name, version), result in zip(packages, results):
        ids = [v["id"] for v in result.get("vulns", [])]
        vulnerable += bool(ids)
        if name in DIRECT or ids:
            status = "VULNERABLE: " + ", ".join(ids) if ids else "no known vulnerabilities"
            print(f"  {name:<22} {version:<10} {status}")
    print(f"Total vulnerable packages: {vulnerable}")
    return 1 if vulnerable else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "pubspec.lock"))
