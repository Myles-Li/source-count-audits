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

for split,theme in [('train',None),('test',None),('test',r'\bdogs?\b'),('train',r'\bdogs?\b'),('test',r'\bdogs?\b')]:
    M,X=setup(split,theme)
    S=np.stack([(X[k:k+5]@X[k:k+5].T).toarray() for k in range(0,5*M,5)])
    edges=S>.065
    for k in range(5):edges[:,k,k]=False
    a=edges.sum()/(M*20)
    print('recall',a)
    if split=='train':
        pi=np.array([sum(math.comb(t,j) for t in edges.sum(2).ravel())/(M*5*math.comb(4,j)) for j in range(5)])
        print('joint-hit probability',pi)
    for t in [2,3,4,5]:
        probs=np.zeros(t)
        for j in range(5):
            d=edges[:,j].sum(1)
            # all subsets of t-1 neighbors from four possible
            for i in range(t):
                probs[i]+=sum(math.comb(x,i)*math.comb(4-x,t-1-i) for x in d)
        probs/=M*5*math.comb(4,t-1)
        indep=np.array([math.comb(t-1,k)*a**k*(1-a)**(t-1-k) for k in range(t)])
        corr=np.array([a*(1-((a-1)/a)**(k+1))/(k+1) for k in range(t)])
        assert abs(indep@corr-1/t)<1.e-8 and abs(probs.sum()-1)<1.e-7
        learned=np.array([sum((-1)**j*math.comb(k,j)/((j+1)*pi[j]) for j in range(k+1))for k in range(t)])
        simple=np.array([pi[1]*(1-((pi[1]-1)/pi[1])**(k+1))/(k+1)for k in range(t)])
        print('train-iid vs train-joint weights, expected total',round(t*(probs@simple),5),round(t*(probs@learned),5),'per-record variance',round(probs@(simple**2)-(probs@simple)**2,5),round(probs@(learned**2)-(probs@learned)**2,5))
        print('size',t,'P(no flag)',round(probs[0],5),'under iid',round(indep[0],5),'weighted count',round(t*(probs@corr),5),'target one')
