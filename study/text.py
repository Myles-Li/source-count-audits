"""CPU selection screen. Image ids are grouping labels only. No images downloaded."""
import os
for t in ('OMP_NUM_THREADS','MKL_NUM_THREADS','OPENBLAS_NUM_THREADS','NUMEXPR_NUM_THREADS'):os.environ[t]='1'
from pathlib import Path
import sys, json, math, re
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import make_pipeline
from scipy.cluster.hierarchy import linkage
from scipy.spatial.distance import squareform
import urllib.request as u,io,zipfile,hashlib,collections
url="https://github.com/jbrownlee/Datasets/releases/download/Flickr8k/Flickr8k_text.zip"
def get():
    with u.urlopen(url,timeout=38) as f:
        b=f.read(4000000)
    return b

digest='4992ddc8110e9aa49da5bf698522b0c8f11c448814a488584ee6bf040e5137e7'
b=Path(sys.argv[1]).read_bytes() if len(sys.argv)>1 else get()
assert hashlib.sha256(b).hexdigest()==digest
z=zipfile.ZipFile(io.BytesIO(b))
def lines(n):return z.read(n).decode('latin1').splitlines()
docs=collections.defaultdict(list)
for s in lines("Flickr8k.token.txt"):
    k,v=s.split('\t',1)
    docs[k.rsplit('#',1)[0]].append(v)
ids={sp:sorted(i for i in lines('Flickr_8k.'+sp+'Images.txt') if len(docs[i])==5)for sp in ['train','dev','test']}
assert len(set(sum(ids.values(),[])))==sum(map(len,ids.values()))
print('usable', {k:len(v)for k,v in ids.items()},flush=True)
enc=TfidfVectorizer(stop_words='english',ngram_range=(1,2),sublinear_tf=True,min_df=3,dtype=np.float32)
enc.fit(v for i in ids['train'] for v in docs[i])
def setup(split,theme=None):
    pool=ids[split]
    if theme:pool=[i for i in pool if any(re.search(theme,t.lower())for t in docs[i])]
    assert len(pool)>=48
    print('pool',split,theme,len(pool),flush=True)
    return len(pool),enc.transform(v for i in pool for v in docs[i])
def build(data,n,N,seed,kind):
    rng=np.random.default_rng(seed)
    M,X=data
    ii=[]
    for j in range(N):
        # Each pair is assembled with the less diverse side first. No repeated ids across sides.
        if kind=='matched':sizes=[[2]*(n//2),[1]*(n//2)+[3]*(n//6)]
        else:
            a=int(rng.integers(int(.47*n),int(.71*n)))
            b=a+max(1,n//6)
            sizes=[]
            for count in (a,b):
                span=5 if kind=='long' else 3
                w=np.ones(count,dtype=int)
                for _ in range(n-count):
                    v=rng.choice(np.flatnonzero(w<span))
                    w[v]+=1
                sizes.append(w)
        src=rng.choice(M,sum(map(len,sizes)),False)
        offset=0
        for ng in sizes:
            picks=[]
            for k in ng:
                i=src[offset]
                offset+=1
                picks.extend(5*i+rng.choice(5,k,False))
            rng.shuffle(picks)
            ii.append(picks)
    ii=np.asarray(ii)
    # Only within-bag similarities
    u,v=np.triu_indices(n,1)
    arr=np.empty((2*N,n,n),float)
    for k in range(0,len(ii),100):
        ix=ii[k:k+100]
        a=np.zeros((len(ix),n,n))
        a[:,u,v]=np.asarray(X[ix[:,u].ravel()].multiply(X[ix[:,v].ravel()]).sum(1)).reshape(len(ix),-1)
        arr[k:k+100]=a+a.transpose(0,2,1)
    return arr
def features(S):
    m,n,_=S.shape
    D={name:[] for name in ['pairs','cluster','row','triangle','wedge','hard','global']}
    grid=[.035,.07,.11,.16,.22,.30,.4,.53]
    for method in ['single','average','complete']:
        zz=np.array([linkage(squareform(np.maximum(0,1-s),checks=False),method=method)[:,2] for s in S])
        for t in grid:D['cluster'].append((zz>1-t).sum(axis=1))
    row=np.sort(S,axis=2)[:,:,::-1]
    D['row'].extend([row[:,:,0].mean(1),row[:,:,1].mean(1),row[:,:,2].mean(1)])
    u,v=np.triu_indices(n,1)
    rr=S[:,u,v]
    # Each learned method sees only fixed summaries. Block scores are additive over each side.
    for power in (1,2,3,4):D['pairs'].append((rr**power).sum(1)/n)
    for A in [S]+[(S>t).astype(float) for t in grid]:
        G=A.sum(2)
        D['pairs'].append(G.mean(1))
        D['row'].extend([G.max(1),(G==0).mean(1),(G>=2).mean(1),(1/(1+G)).mean(1)])
        D['wedge'].append(((G**2-(A*A).sum(2))).mean(1))
        D['triangle'].append(np.einsum('bij,bji->b',A@A,A)/n)
        # soft count at most two pronounced neighbors
        D['hard'].append(1-(1/(1+G)).mean(1))
    D['global'].extend([rr.max(1),rr.std(1)])
    val={k:np.stack(l,1) for k,l in D.items()}
    for name,fs in [('pair+tri',['pairs','triangle']),('row+cluster',['row','cluster','pairs','global','wedge']),('all',['pairs','global','row','cluster','triangle','wedge'])]:
        val[name]=np.concatenate([val[k] for k in fs],axis=1)
    return {k:v[1::2]-v[::2] for k,v in val.items()}
def fitlearn(x,c):
    a=np.concatenate([x,-x])
    y=np.repeat([1,0],len(x))
    return make_pipeline(StandardScaler(with_mean=False),LogisticRegression(fit_intercept=False,C=c,max_iter=1400,tol=1.e-8)).fit(a,y)
def outcome(v):return (v>1.e-8).astype(float)+.5*(np.abs(v)<=1.e-8)
def task(data,n,num,seed,kind):return features(build(data,n,num,seed,kind))
def run():
    tr=setup('train'); dv=setup('dev')
    funcs={}
    for mode in ('matched','mixed'):
        train=task(tr,24,1800,4231,mode);dev=task(dv,24,480,9421,mode)
        fits={}
        for name,x in train.items():
            models=[fitlearn(x,c)for c in (.001,.01,.1,1.,10.)]
            fits[name]=max(models,key=lambda f:outcome(f.decision_function(dev[name])).mean())
        funcs[mode]=fits
        print('dev',mode,{k:round(outcome(f.decision_function(dev[k])).mean(),4)for k,f in fits.items()},flush=True)
    ts=setup('test')
    dog=setup('test',r'\bdogs?\b')
    for k,(p,n,kind,ft) in enumerate([(ts,24,'matched','matched'),(ts,24,'mixed','mixed'),(ts,36,'matched','matched'),(ts,36,'mixed','mixed'),(dog,24,'matched','matched'),(dog,24,'mixed','mixed'),(ts,24,'long','mixed'),(ts,24,'matched','mixed')]):
        dev=task(p,n,900,8223+k,kind)
        res={key:outcome(f.decision_function(dev[key]))for key,f in funcs[ft].items()}
        print('test',k,kind,n,'trained',ft,{key:round(s.mean(),5) for key,s in res.items()},flush=True)
        for key in ('pairs','row+cluster','cluster'):
            d=res['all']-res[key]
            print('paired',key,round(d.mean(),5),int((d>0).sum()),int((d<0).sum()),flush=True)
if __name__=='__main__':run()
