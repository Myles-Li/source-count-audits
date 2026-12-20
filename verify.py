"""Offline, standard-library verification of packaged files and exact checks."""
import hashlib,subprocess,sys
from pathlib import Path
root=Path(__file__).resolve().parent
if not __debug__:raise RuntimeError("checks require assertions")
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
items=(root/"SHA256SUMS").read_text(encoding="ascii").splitlines()
for line in items:
    ref,name=line.split("  ",1)
    if sha(root/name)!=ref:raise ValueError("checksum mismatch in "+name)
print("verified",len(items),"recorded files",flush=True)
actual=subprocess.check_output([sys.executable,"-B",str(root/"check.py")]).decode()
assert actual.splitlines()==(root/"check.txt").read_text().splitlines()
print(actual,end="")
print("PASS")
