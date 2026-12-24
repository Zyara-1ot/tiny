import subprocess
import numpy as np

rng = np.random.default_rng(0)

# what NumPy says each op should give
REFS = {
    "+": lambda a, b: a + b,
    "-": lambda a, b: a - b,
    "*": lambda a, b: a * b,
    "/": lambda a, b: a / b,
    "T": lambda a, b: a.T,
    "S": lambda a, b: a[1:, 1:],
    "E": lambda a, b: np.broadcast_to(a[0:1], a.shape),
    "V": lambda a, b: a[1:, 1:] + b[1:, 1:],
    "N": lambda a, b: -a,
    "@": lambda a, b: a @ b.T,
    "W": lambda a, b: a[1:][:, 1:],
}

def run(op, a, b):
    nums = np.concatenate([a.ravel(), b.ravel()])
    text = f"{op} {a.shape[0]} {a.shape[1]} " + " ".join(f"{x:.17g}" for x in nums)
    r = subprocess.run(["./_build/default/test/run_op.exe"], input=text,
                       stdout=subprocess.PIPE, text=True, check=True)
    vals = r.stdout.split()
    rows, cols = int(vals[0]), int(vals[1])
    return np.array([float(v) for v in vals[2:]]).reshape(rows, cols)

for op, ref_fn in REFS.items():
    for _ in range(20):
        shape = tuple(int(n) for n in rng.integers(2, 7, size=2))
        a = rng.standard_normal(shape)
        b = rng.standard_normal(shape)
        ours, ref = run(op, a, b), ref_fn(a, b)
        if ours.shape != ref.shape or not np.allclose(ours, ref, rtol=1e-12, atol=1e-12):
            print("FAILED", op, shape)
            print("ours:\n", ours)
            print("ref:\n", ref)
            raise SystemExit(1)
    print(op, "ok")
