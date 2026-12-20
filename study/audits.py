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

from sklearn.linear_model import Ridge
from scipy.sparse.csgraph import connected_components
from scipy.optimize import linear_sum_assignment
def trial(split,theme,seed,N,n,mode):
    rng=np.random.default_rng(seed)
    M,X=setup(split,theme)
    # Estimate sensitivity for analysis on all pairs of captions at an image.
    a=np.arange(5*M).reshape(M,5)
    v,w=np.triu_indices(5,1)
    pos=np.asarray(X[a[:,v].ravel()].multiply(X[a[:,w].ravel()]).sum(1)).ravel()
    thr=.065
    hit=float((pos>thr).mean())
    global hit_train
    if split=="train":hit_train=hit
    print("same-source sensitivity",round(hit,4),flush=True)
    ix=[]; y=[]
    for it in range(N):
        if mode=="matched":
            sizes=([2]*(n//2),[3]*(n//6)+[1]*(n//2))
        else:
            a=int(rng.integers(int(.47*n),int(.71*n)))
            sizes=[]
            for k in (a,a+n//6):
                p=np.ones(k,dtype=int)
                for _ in range(n-k):p[rng.choice(np.flatnonzero(p<3))]+=1
                sizes.append(p)
        src=rng.choice(M,sum(map(len,sizes)),False)
        off=0
        for sizeside in sizes:
            arr=[]
            for size in sizeside:
                arr.extend(5*src[off]+rng.choice(5,size,False))
                off+=1
            rng.shuffle(arr)
            ix.append(arr); y.append(len(sizeside)/n)
    # sparse row-products, one block at a time
    ix=np.asarray(ix);y=np.asarray(y)
    u,v=np.triu_indices(n,1)
    features=[]; gold=[]; budget=n//2
    for start in range(0,len(ix),112):
        group=ix[start:start+112]
        # Direct row-wise products are small on this corpus.
        A=np.empty((len(group),n,n))
        for ixA,rows in enumerate(group):
            A[ixA]=(X[rows]@X[rows].T).toarray()
        for s,rows in zip(A,group):
            np.fill_diagonal(s,0)
            truth=(rows[:,None]//5==rows[None,:]//5)
            np.fill_diagonal(truth,False)
            sim=s[u,v]; flags=sim>thr
            correct=truth[u,v]
            basic=[sim.sum()/n,(sim**2).sum()/n]
            order=np.sort(s,axis=1)
            basic.extend(order[:,-3:].mean(0))
            for t in (.04,.065,.11,.16,.22,.30,.45):
                adj=s>t
                deg=adj.sum(1)
                basic.extend([deg.mean(),(deg==0).mean(),(deg==1).mean(),(1/(1+deg)).mean(),connected_components(adj,directed=False,return_labels=False)/n])
            cf=np.flatnonzero(flags)
            rec={'blind':np.array([])}
            for key,query in [('random',rng.choice(len(u),budget,False)),('most',np.argsort(-sim,kind='stable')[:budget]),('flag',rng.permutation(cf)[:budget])]:
                count=correct[query].sum()
                rec[key]=np.asarray([count/budget,count/max(1,len(query))*len(cf)/n])
                # Count covered records and components of the verified matching graph.
                def measure(inds):
                    z=np.zeros((n,n),bool)
                    z[u[inds],v[inds]]=True
                    z=z|z.T
                    deg=z.sum(1)
                    return [(deg>=1).mean(),(deg>=2).mean(),connected_components(z,directed=False,return_labels=False)/n]
                kept=query[correct[query]]
                rec[key+'Rich']=np.r_[rec[key],measure(kept),measure(query)]
                if key=='most':
                    # Strong scoring rules. Distinct vertices and components over top-scoring audited links.
                    rec['coverage']=np.r_[rec[key],measure(kept),measure(query),s[u[query],v[query]].mean()]
            # Query all flagged pairs incident to a uniformly chosen row, reusing duplicates. Count isolated rows too.
            visited=np.zeros_like(truth); est=[];hist=[]; num=0
            for i in rng.permutation(n):
                adj=s[i]>thr
                todo=adj&~visited[i]
                c=todo.sum()
                if num+c>budget:break
                num+=c
                visited[i,todo]=True;visited[todo,i]=True
                h=(truth[i]&adj).sum()
                hist.append(h)
                r=hit_train
                est.append(r/(h+1)*(1-(-(1-r)/r)**(h+1)))
            hist=np.asarray(hist)
            rec['star']=np.array([np.mean(hist) if len(hist) else 0,np.mean(hist==2) if len(hist) else 0,np.mean(est) if len(est) else 1])
            rec['starRich']=np.r_[rec['star'],len(hist)/n,num/n,measure(np.flatnonzero(visited[u,v]&correct)),measure(np.flatnonzero(visited[u,v]))]
            features.append((basic,rec))
            gold.append([flags[~correct].mean(),num,len(hist),rec['star'][-1],len(cf),min(budget,len(cf))])
    M=np.array(gold)
    # Side-specific scoring uses only local features, independent of side order.
    res={key:np.array([np.r_[basic,v[key]] for basic,v in features]) for key in features[0][1]}
    print("false+ budget used rows and flagged-count, flagged-used",np.round(M[:,[0,1,2,4,5]].mean(0),4),flush=True)
    for key in ['coverage','starRich','mostRich','flagRich']:
        A=res[key]
        res[key+'Local']=A[:,len(features[0][0]):]
    return res,y,M[:,3]
def evaluate(y,h):
    d=h[1::2]-h[::2]
    return np.array([np.mean(np.abs(y-h)),np.mean((d>1e-8)+.5*(np.abs(d)<=1.e-8)),np.mean(y-h)])
hit_train=.8
X,y,raw=trial('train',None,111,750,48,'mixed')
D,d,rd=trial('dev',None,112,200,48,'mixed')
def fit(name):
    fs=[make_pipeline(StandardScaler(),Ridge(alpha=c)).fit(X[name],y) for c in [1.,10.,100.,1000.]]
    return min(fs,key=lambda f:evaluate(d,f.predict(D[name]))[0])
models={k:fit(k)for k in X}
for j,(theme,mode) in enumerate([(None,'mixed'),(r'\bdogs?\b','mixed'),(None,'matched'),(r'\bdogs?\b','matched')]):
    print('block',j,theme,mode,flush=True)
    Z,z,raw=trial('test',theme,881+j,400,48,mode)
    for k,m in models.items():
        print('test',k,'mae, decision acc, signed error',np.round(evaluate(z,m.predict(Z[k])),5).tolist(),flush=True)
    print('raw correction',evaluate(z,raw),flush=True)
    print('counts-only rules evaluated on highest ranked pairs')
    for i in (2,3,4):
        h=Z['mostRichLocal'][:,i]
        if i<4:h=-h
        print('column',i,evaluate(z,h)[1],flush=True)
    base=models['blind'].predict(Z['blind'])
    for key in ['most','mostRich','star','starRich']:
        h=models[key].predict(Z[key])
        print('gained lost over blind',key,int(((h[1::2]>h[::2])&(base[1::2]<=base[::2])).sum()),int(((h[1::2]<=h[::2])&(base[1::2]>base[::2])).sum()))
