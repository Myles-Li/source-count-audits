"""Independent calibration, one precommitted center and a hard cap on the same trials."""
import provenance as p
import sys,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from audit import anchors
from random import Random
import numpy as np
from itertools import combinations
t=p.tic()
def pi(pool):
    hist=np.zeros(5)
    for i in pool:
        # Every possible star at this source, with equal weight per source.
        a=p.X[p.groups[i]]
        s=(a@a.T).toarray()>.065
        np.fill_diagonal(s,False)
        d=s.sum(1)
        for j in range(5):
            hist[j]+=sum(math.comb(h,j) for h in d)/(len(d)*math.comb(len(d)-1,j))
    return hist/len(pool)
def test(s,y,k,seed):
    X=np.zeros((6,6),int)
    X[p.I,p.J]=s>.065
    X=X+X.T
    true=np.zeros_like(X)
    true[p.I,p.J]=y
    def oracle(i,j):return true[i,j]
    stats=[]
    for prob in rates:
        v,r=anchors(X,oracle,prob[1],1,2,Random(seed),pi=prob)
        stats.append(3.5 if v is None else 6*v)
    return [*stats,r,int(v is None),k]
cases=['mixed','matched','topic','complement','near','heavy']
results={k:[] for k in cases}
for f in range(3):
    pool=p.setup(f)
    tr=np.flatnonzero(p.foldid!=f)
    g=pi(tr)
    local=pi(tr[p.topic[tr]])
    rates=[g[1]**np.arange(5),g,local]
    print('training joint',f,g,local)
    for a,case in enumerate(cases):
        rng=np.random.default_rng(7489+100*f+a)
        for i in range(160):
            bags=p.make(pool,rng,case)
            results[case].append([test(*bag,800000*f+10000*a+2*i+j) for j,bag in enumerate(bags)])
for key,A in results.items():
    a=np.array(A)
    d=a[:,1,:3]-a[:,0,:3]
    e=a[:,:,:3]-a[:,:,5,None]
    print(key,'queries,overflows',a[:,:,3:5].mean((0,1)).round(4),
          'pair',((d>1e-9)+.5*(abs(d)<=1e-9)).mean(0).round(4),
          'mae',abs(e).mean((0,1)).round(4),'bias',e.mean((0,1)).round(4))
print('seconds',round(p.tic()-t,5))
