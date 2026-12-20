"""Diagnostic with gold SciFact evidence sentences. No texts are exported."""
from provenance import docs, train, dev, TfidfVectorizer, LogisticRegression, np, combinations, tic
from scipy.sparse import hstack, csr_matrix
import re
t0=tic()
def rows(claims,exclude):
    out=[]
    for c in claims:
        if not c["evidence"] or exclude.intersection(c["evidence"]): continue
        labels={r['label'] for e in c['evidence'].values() for r in e}
        assert len(labels)==1
        for d,e in c['evidence'].items():
            for i in sorted(set(j for r in e for j in r['sentences'])):
                out.append((c['id'],c['claim'],docs[d]['abstract'][i],d,int('SUPPORT' in labels)))
    return out
a=rows(train,{d for c in dev for d in c["evidence"]})
b=rows(dev,set())
assert not set(r[3] for r in a)&set(r[3] for r in b)
assert not set(r[1] for r in a)&set(r[1] for r in b)
enc=TfidfVectorizer(ngram_range=(1,2),min_df=2,sublinear_tf=True)
enc.fit(r[i] for r in a for i in [1,2])
def features(x):
    c,e=[enc.transform(r[i] for r in x) for i in [1,2]]
    neg=lambda s: int(bool(re.search(r"\b(not|no|never|cannot|nor|without|none|neither|failed)\b",s.lower())))
    z=csr_matrix([[neg(r[1]),neg(r[2]),neg(r[1])!=neg(r[2])] for r in x])
    return hstack((c,e,c.multiply(e)*5,z,csr_matrix(c.multiply(e).sum(1)*5)))
model=LogisticRegression(C=2,class_weight='balanced',max_iter=500).fit(features(a),[r[-1] for r in a])
pred=model.decision_function(features(b))
E=enc.transform(r[2] for r in b)
print('sentences and claims train/dev',[(len(s),len(set(r[0] for r in s))) for s in [a,b]])
res=[]
for idx in sorted(set(r[0] for r in b)):
    sel=np.array([j for j,r in enumerate(b) if r[0]==idx])
    np.random.default_rng(928+idx).shuffle(sel)
    src=np.array([b[j][3] for j in sel])
    s=pred[sel]
    truth=b[sel[0]][-1]
    X=(E[sel]@E[sel].T).toarray()
    ij=list(combinations(range(len(sel)),2))
    top=sorted(ij,key=lambda p:-X[p])[:2]
    rng=np.random.default_rng(167+idx)
    random=[ij[j] for j in rng.permutation(len(ij))[:2]]
    def score(pairs):
        g=np.arange(len(sel))
        for i,j in pairs:
            if src[i]==src[j]:g[g==g[i]]=g[j]
        return np.mean([s[g==j].mean() for j in np.unique(g)])
    m=[score(x) for x in [[],random,top,ij]]
    ok=np.array([(v>=0)==truth for v in m],int)
    res.append((len(set(src)),ok))
    if len(set(src))>1: print(idx,len(sel),len(set(src)),truth,*np.round(m,4),ok)
for group in [res,[r for r in res if r[0]>1]]:
    print('claims',len(group),'correct raw random similar id',sum(r[1] for r in group))
print('seconds',round(tic()-t0,5))
