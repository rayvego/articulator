import json
import math
import os
import statistics
import subprocess
import sys
import time
import uuid


env = dict(os.environ, ARTICULATOR_TEST_LIBRARY=str(uuid.uuid4()))
samples = {"launch": [], "edit": [], "scroll": [], "peakRSS": []}
command = [sys.argv[1], "--benchmark"]
subprocess.run(command + ["--seed"], env=env, check=True, stdout=subprocess.DEVNULL)
for _ in range(7):
    start = time.monotonic()
    with subprocess.Popen(command, stdout=subprocess.PIPE, env=env, text=True) as process:
        ready = process.stdout.readline()
        elapsed = (time.monotonic() - start) * 1000
        output = process.stdout.read()
        if process.wait() or ready != "ready\n":
            raise RuntimeError((ready, output))
        run = json.loads(output)
        samples["launch"].append(elapsed)
        samples["peakRSS"].append(run["peakRSS"][0])
        for action in ["edit", "scroll"]:
            if len(run[action]) != 40:
                raise RuntimeError(action)
            samples[action].extend(run[action])

with open(".build/baseline.json", "w") as file:
    json.dump(samples, file)
for name, values in samples.items():
    p95 = sorted(values)[math.ceil(len(values) * 0.95) - 1]
    unit = "MiB" if name == "peakRSS" else "ms"
    print(f"{name} n={len(values)} median={statistics.median(values):.2f} {unit} "
          f"p95={p95:.2f} {unit} range={min(values):.2f}..{max(values):.2f} {unit}")
