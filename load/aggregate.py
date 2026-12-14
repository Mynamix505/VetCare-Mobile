"""Агрегує сирий CSV-вивід k6 (--out csv=...gz) у часовий ряд по 5 с:
VUs, RPS, p95 / p50 затримки, частка помилок. Використовується в CI (ПЗ № 24)."""
import csv, gzip, sys
from collections import defaultdict

BUCKET = 5
src, dst = sys.argv[1], sys.argv[2]
dur = defaultdict(list); failed = defaultdict(lambda: [0, 0]); vus = {}
t0 = None
with gzip.open(src, "rt", newline="") as f:
    for row in csv.DictReader(f):
        t = int(float(row["timestamp"]))
        t0 = t if t0 is None else min(t0, t)
        b = t // BUCKET * BUCKET
        m = row["metric_name"]
        if m == "http_req_duration":
            dur[b].append(float(row["metric_value"]))
        elif m == "http_req_failed":
            failed[b][0] += float(row["metric_value"]) > 0; failed[b][1] += 1
        elif m == "vus":
            vus[b] = max(vus.get(b, 0), int(float(row["metric_value"])))

def pct(values, p):
    values = sorted(values); return values[min(len(values) - 1, int(len(values) * p))] if values else 0

with open(dst, "w", newline="") as f:
    w = csv.writer(f); w.writerow(["t", "vus", "rps", "p50_ms", "p95_ms", "error_rate"])
    for b in sorted(set(dur) | set(vus)):
        d = dur.get(b, []); fl, total = failed.get(b, [0, 0])
        w.writerow([b - t0 // BUCKET * BUCKET, vus.get(b, 0), round(len(d) / BUCKET, 1),
                    round(pct(d, .5), 1), round(pct(d, .95), 1), round(fl / total, 4) if total else 0])
print(f"{dst}: {len(set(dur) | set(vus))} buckets")
