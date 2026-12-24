import json
import subprocess
import numpy as np

rng = np.random.default_rng(0)

def literal(m):
    rows = ["[" + ", ".join(f"{x:.4f}" for x in r) + "]" for r in m]
    return "[" + ", ".join(rows) + "]"

for _ in range(20):
    n, m = (int(v) for v in rng.integers(2, 7, size=2))
    a = rng.standard_normal((n, m)).round(4)
    b = rng.standard_normal((m, m)).round(4)
    src = f"var A = {literal(a)}; var B = {literal(b)}; var C = A @ B + A; print(C);"
    r = subprocess.run(["./_build/default/bin/main.exe"], input=src,
                       stdout=subprocess.PIPE, text=True, check=True)
    ours, ref = np.array(json.loads(r.stdout)), a @ b + a
    if ours.shape != ref.shape or not np.allclose(ours, ref, rtol=1e-6, atol=1e-6):
        print("FAILED", src)
        raise SystemExit(1)
print("C = A @ B + A ok")

for _ in range(20):
    n, m = (int(v) for v in rng.integers(2, 7, size=2))
    a = rng.standard_normal((n, m)).round(4)
    b = rng.standard_normal((n, m)).round(4)
    src = f"var A = {literal(a)}; var B = {literal(b)}; print -A.T @ B + (B.T @ A).T.T;"
    r = subprocess.run(["./_build/default/bin/main.exe"], input=src,
                       stdout=subprocess.PIPE, text=True, check=True)
    ours, ref = np.array(json.loads(r.stdout)), -a.T @ b + b.T @ a
    if ours.shape != ref.shape or not np.allclose(ours, ref, rtol=1e-6, atol=1e-6):
        print("FAILED", src)
        raise SystemExit(1)
print("A.T ok")
