"""Held-out source-count experiments. No source strings are written to disk."""
import os
for var in ("OMP_NUM_THREADS","MKL_NUM_THREADS","OPENBLAS_NUM_THREADS","NUMEXPR_NUM_THREADS"):
    os.environ[var]="1"
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from scipy.cluster.hierarchy import linkage
from itertools import combinations
import hashlib, json, time, tarfile, sys, re
from pathlib import Path
from collections import Counter
tic=time.perf_counter
start=tic()
raw=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(raw).hexdigest()=="11c621288d41ac144d29b13b0f8503b3820b7d6e8b1f6ff24dff335c196d76be"
import io
with tarfile.open(fileobj=io.BytesIO(raw)) as tf:
    def get(name):
        return [json.loads(x) for x in tf.extractfile('data/'+name+'.jsonl')]
    docs={str(d['doc_id']):d for d in get('corpus')}
    train,dev=get('claims_train'),get('claims_dev')
ids=sorted(k for k,d in docs.items() if len(d['abstract'])>=5)
topic=np.array([bool(re.search('cancer|tumor|tumour|carcinoma',
              (docs[k]['title']+' '+' '.join(docs[k]['abstract'])).lower())) for k in ids])
# Six records. Enumerate all partitions except one six-record block.
def words(t):
    if len(t)==6:
        if max(t): yield t
    else:
        for j in range(max(t)+2):
            yield from words(t+[j])
L=np.array(list(words([0])))
K=L.max(1)+1
I,J=np.triu_indices(6,1)
T=(L[:,I]==L[:,J]).astype(float)
P=(K>=4).astype(float)
assert len(K)==202
# Training design has two equally likely shapes per side. Small full-support contamination.
shapes=[tuple(sorted(Counter(t).values())) for t in L]
freq=Counter(shapes)
standard=[(2,2,2),(1,2,3),(1,1,1,3),(1,1,2,2)]
prior=np.array([.96*(s in standard)/4/freq[s]+.04/len(L) for s in shapes])
edges=np.array([.000001,.02,.05,.1,.2,.35,.6])
foldid=np.random.default_rng(3581).permutation(len(ids))%3
def setup(fold):
    global X,R,groups,lr,tlr,close,cut
    rng=np.random.default_rng(4914+fold)
    tr=np.where(foldid!=fold)[0]
    te=np.where(foldid==fold)[0]
    lines=[docs[k]['abstract'] for k in ids]
    enc=TfidfVectorizer(stop_words='english',sublinear_tf=True,min_df=2)
    enc.fit(s for i in tr for s in lines[i])
    X=enc.transform(s for row in lines for s in row)
    groups=np.split(np.arange(X.shape[0]),np.cumsum(list(map(len,lines)))[:-1])
    R=enc.transform(docs[k]['title'] for k in ids)
    score=(R[te]@R[te].T).toarray()
    np.fill_diagonal(score,-1)
    close={i:te[j] for i,j in zip(te,score.argmax(1))}
    def estimate(pool):
        hist=[]
        for neg in [0,1]:
            pairs=[]
            for i in pool:
                r=rng.choice(groups[i],5,False)
                o=rng.choice(groups[rng.choice(pool[pool!=i])],5,False) if neg else r
                pairs.extend((r[a],o[b]) for a,b in combinations(range(5),2))
            a,b=np.array(pairs).T
            sim=np.asarray(X[a].multiply(X[b]).sum(1)).ravel()
            hist.append(np.bincount(np.searchsorted(edges,sim),minlength=len(edges)+1)+1.)
        return np.log(hist[0]/hist[1])
    lr=estimate(tr)
    tlr=estimate(tr[topic[tr]])
    # Train a scalar cut for complete linkage, classifying K>=4 by the third merge.
    vals=np.array([[linkage(1-np.minimum(1,s),method='complete')[2,2] for s,_,_ in
                    make(tr,rng,'mixed')] for _ in range(300)])
    grid=np.linspace(.4,1,121)
    cut=grid[np.argmax([(vals[:,0]<=t).sum()+(vals[:,1]>t).sum() for t in grid])]
    return te

def make(pool,rng,kind):
    if kind=='matched':
        sizes=((2,2,2),(1,1,1,3))
    elif kind=='heavy':
        sizes=((5,1),(1,1,1,3))
    else:
        sizes=(standard[rng.integers(2)],standard[2+rng.integers(2)])
    if kind=='topic':pool=pool[topic[pool]]
    src=list(rng.choice(pool,sum(map(len,sizes)),False))
    if kind=='near':
        for j in (0,len(sizes[0])):
            if close[src[j]] not in src:src[j+1]=close[src[j]]
    assert len(set(src))==len(src)
    out=[]
    for side in sizes:
        sel=[]
        gold=[]
        for k in side:
            i=src.pop(0)
            options=rng.choice(groups[i],5,False)
            chosen=options[:k]
            if kind=='complement' and k>1:
                m=(X[options]@X[options].T).toarray()
                chosen=options[list(min(combinations(range(5),k),key=lambda g:
                    sum(m[a,b] for a,b in combinations(g,2))))]
            sel.extend(chosen)
            gold.extend([i]*k)
        p=rng.permutation(6)
        rows=X[np.array(sel)[p]]
        s=(rows@rows.T).toarray()[I,J]
        gold=np.array(gold)[p]
        out.append((s,gold[I]==gold[J],len(side)))
    return out

def posterior(s,weights):
    v=np.log(prior)+T@weights[np.searchsorted(edges,s)]
    v=np.exp(v-v.max())
    return v/v.sum()
def assess(s,y,k,kind,mode,budget,seed):
    rng=np.random.default_rng(seed)
    p=posterior(s,tlr if mode=='local-loss' else lr)
    asked=np.zeros(15,bool)
    if mode in ('fixed','dynamic'):
        assert budget==2
        signed=p*(2*P-1)
        both=T.T@(T*signed[:,None])
        one=signed@T
        yes=abs(both)+abs(one[:,None]-both)
        no=abs(one[None,:]-both)+abs(signed.sum()-one[:,None]-one[None,:]+both)
        if mode=='dynamic':
            first=np.argmax(yes.max(1)+no.max(1))
        else:
            plan=yes+no
            np.fill_diagonal(plan,-1)
            first,second=np.unravel_index(plan.argmax(),plan.shape)
    order=np.argsort(-s,kind='stable')
    if mode=='center':
        # Preselect one row. Spend any spare slots in similarity order elsewhere.
        i=rng.integers(6)
        order=np.argsort(-s-2*((I==i)|(J==i)),kind='stable')
    for _ in range(budget):
        if mode=='fixed':j=(first,second)[_]
        elif mode=='dynamic':
            if _==0:j=first
            else:
                a=(yes if y[first] else no)[first].copy()
                a[first]=-1
                j=a.argmax()
        elif mode=='random':j=rng.choice(np.where(~asked)[0])
        elif mode in ('center','similar'):j=order[~asked[order]][0]
        else:
            q=p@T
            if mode=='probable':score=q
            elif mode=='uncertain':score=-abs(q-.5)
            else:
                # Expected accuracy of deciding K>=4 after this one question.
                signed=p*(2*P-1)
                yes=signed@T
                score=abs(yes)+abs(signed.sum()-yes)
            score[asked]=-np.inf
            j=np.flatnonzero(score>=score.max()-1e-12)[0]
        asked[j]=True
        p*=T[:,j]==y[j]
        p/=p.sum()
    pos=y&asked
    count=pos.sum()
    covered=len(set(I[pos])|set(J[pos]))
    return np.array([p@P,-covered,-count,p@K,count,k])
def metrics(A):
    # Pair scoring is symmetric. A[0] has lower K only for evaluation.
    diff=A[:,1]-A[:,0]
    cmp=np.mean((diff>1e-9)+.5*(abs(diff)<=1e-9),axis=0)
    p=A[:,:,0]
    g=A[:,:,5]
    pred=A[:,:,3]
    good=abs(p-.5)>.25
    wrong=(p>.5)!=(g>=4)
    return [*cmp[:3],np.mean(abs(pred-g)),np.mean(pred-g),np.mean((p-(g>=4))**2),
            np.mean(good),np.sum(good&wrong)/max(1,good.sum()),np.mean(A[:,:,4]),
            np.mean(p[:,0]>.5),np.mean(p[:,1]<=.5)]
def report():
    modes=['blind','random','similar','probable','uncertain','center','loss','local-loss','fixed','dynamic']
    cases=['mixed','matched','topic','complement','near','heavy']
    output={}
    timings=Counter()
    sing={}
    fail={}
    for f in range(3):
        t=tic()
        pool=setup(f)
        timings['fit+index']+=tic()-t
        print('fold',f,'test',len(pool),'topic',sum(topic[pool]),'cut',round(cut,4),flush=True)
        for a,case in enumerate(cases):
            rng=np.random.default_rng(7489+100*f+a)
            for i in range(160):
                t=tic()
                bags=make(pool,rng,case)
                timings['draw+graph']+=tic()-t
                t=tic()
                kk=[6-sum(linkage(1-np.minimum(s,1),method='complete')[:,2]<=cut) for s,_,_ in bags]
                sing.setdefault(case,[]).append((kk[1]>kk[0])+.5*(kk[1]==kk[0]))
                timings['cluster']+=tic()-t
                for m in modes:
                    if m=='local-loss' and case!='topic': continue
                    for budget in ([0] if m=='blind' else [1,2]):
                        if budget==1 and m in ('fixed','dynamic'):continue
                        t=tic()
                        pair=np.array([assess(*bag,case,m,budget,800000*f+10000*a+2*i+j)
                                for j,bag in enumerate(bags)])
                        timings[m,budget]+=tic()-t
                        output.setdefault((case,m,budget),[]).append(pair)
                        if budget==2 and pair[0,0]>pair[1,0]+1e-9:
                            fail.setdefault((case,m),(f,i,pair[:,0].round(5).tolist()))
    print('case mode budget: posterior-pair coverage-pair hit-pair MAE bias Brier retained error-retained hits FPR FNR | posterior-pair by fold')
    for key,rows in output.items():
        A=np.array(rows)
        print(*key,*(f'{x:.5f}' for x in metrics(A)),'|',*(f'{metrics(v)[0]:.4f}' for v in np.split(A,3)))
    for case in cases:
        def wins(m):
            a=np.array(output[case,m,2])[:,:,0]
            d=a[:,1]-a[:,0]
            return (d>1e-9)+.5*(abs(d)<=1e-9)
        for m in ['uncertain','similar','fixed','dynamic']:
            d=wins('loss')-wins(m)
            print('loss minus',m,case,'gain/loss/tie',sum(d>0),sum(d<0),sum(d==0),
                  'leave-one-fold-out',np.round([(d.sum()-g.sum())/320 for g in np.split(d,3)],4))
    print('complete-linkage', {k:round(float(np.mean(v)),5) for k,v in sing.items()})
    print('identifier 1.00000 pair, 0 MAE')
    print('first reversals (fold,trial,posterior scores)',fail)
    print('seconds', {str(k):round(v,4) for k,v in timings.items()},flush=True)

if __name__=='__main__':report()
