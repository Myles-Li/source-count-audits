"""Run selected studies and compare numerical output against the recorded runs."""
from pathlib import Path
import argparse,os,subprocess,sys,hashlib,time
root=Path(__file__).resolve().parent
args=argparse.ArgumentParser()
args.add_argument("--scifact",type=Path)
args.add_argument("--flickr",type=Path)
args.add_argument("--finite",action="store_true")
opt=args.parse_args()
if not __debug__:raise RuntimeError("checks require assertions")
if not (opt.scifact or opt.flickr or opt.finite):args.error("choose at least one study")
for var in ("OPENBLAS_NUM_THREADS","OMP_NUM_THREADS","NUMEXPR_NUM_THREADS","MKL_NUM_THREADS"):
    os.environ[var]="1"
def report(lines):
    return [s.rstrip() for s in lines.splitlines() if not s.startswith("seconds ")]
def run(name,*files):
    f=root/"study"/(name+".py")
    t=time.perf_counter()
    output=subprocess.check_output([sys.executable,"-B","-X","utf8",str(f),*map(str,files)]).decode()
    expected=report(f.with_suffix(".txt").read_text(encoding="utf8"))
    actual=report(output)
    if actual!=expected:
        for j,(a,b) in enumerate(zip(expected,actual)):
            if a!=b:
                print(name,'line',j+1,'expected',a,'observed',b)
                break
        raise RuntimeError(f"{name} differs from reference, inspect numerical environment")
    print("PASS",name,len(actual),"lines",round(time.perf_counter()-t,2),"s",flush=True)
if opt.finite:run("finite")
if opt.scifact:
    for n in ["provenance","stars","stance"]:run(n,opt.scifact)
if opt.flickr:
    for n in ["calibration","audits","text"]:run(n,opt.flickr)

