"""Small independent checks of identities in the paper. No external modules."""
from audit import anchors, passive_three, passive, joint, weight, wedge, F
from math import prod, comb, factorial, perm
from itertools import combinations, product
from random import Random
from collections import Counter
def partitions(n):
    if not n:
        yield ()
    else:
        for p in partitions(n-1):
            yield p+((n-1,),)
            for i in range(len(p)):
                yield p[:i]+(p[i]+(n-1,),)+p[i+1:]

def same(p):
    return frozenset(edge for A in p for edge in combinations(A,2))
def graph(n,g):
    return [[int((min(i,j),max(i,j)) in g) for j in range(n)] for i in range(n)]
def checks():
    # Exact forward expectation on the full observation space, without
    # expanding into centered noise monomials.
    n=5
    a,b=F(3,4),F(1,4)
    es=list(combinations(range(n),2))
    ps=list(partitions(n))
    mean=[0]*len(ps)
    for bits in product([0,1],repeat=len(es)):
        g={e for e,h in zip(es,bits) if h}
        X=graph(n,g)
        est=passive(X,a,n,b)
        assert passive_three(X,a,b)==passive(X,a,3,b)
        assert abs(passive_three(X,a)-passive(X,a,3))<1e-12
        s=sum(bits)
        mu=F(s,len(es))
        deg=list(map(sum,X))
        if mu!=a:
            assert wedge(X,a,mu)==(sum(d*(d-1) for d in deg)-n*(n-1)*(n-2)*mu**2)/(n*(a-mu)**2)
        for j,p in enumerate(ps):
            mean[j]+=est*3**(len(es)-len(same(p)^g))
    assert all(x==4**len(es)*F(len(p),n) for x,p in zip(mean,ps))
    print('passive exact means',len(ps),'partitions x',2**len(es),'graphs')
    for a in [F(1,4),F(2,3),F(1)]:
        for s in range(1,11):
            pi=[a**j for j in range(s)]
            assert all(joint(i,pi)==weight(i,a) for i in range(s))
            assert sum(comb(s-1,i)*a**i*(1-a)**(s-1-i)*joint(i,pi) for i in range(s))==F(1,s)
    X=graph(n,es)
    for p in ps:
        for m in (9,10):
            q=[]
            def oracle(i,j):
                q.append((i,j))
                return (i,j) in same(p)
            v,k=anchors(X,oracle,F(1),5,m,Random(9))
            assert k==len(set(q))==len(q)<=m
            assert v==(F(len(p),n) if m==10 else None)
    print('anchors, joint correction, preflight and reuse OK')

def mixed(n,P,T):
    # Enumerate all labelled partitions. Compare with a closed formula
    # counting the edge choices from the two copies independently.
    graphs=[same(p) for p in partitions(n) if
            sorted(map(len,p))==[1]*(n-2*P-3*T)+[2]*P+[3]*T]
    law=Counter(len(graphs[0]&g) for g in graphs)
    for r in (F(-1),F(1),F(8,3)):
        predicted=0
        for j in range(T+1):
            for i in range(P+T-j+1):
                A=sum(comb(T-j,k)*3**k*comb(P,i-k) for k in range(min(T-j,i)+1))
                predicted+=F(perm(T,j)**2*6**j*A**2*factorial(i)*2**i,
                             factorial(j)*perm(n,3*j+2*i))*(3*r*r+r**3)**j*r**i
        assert predicted==F(sum((1+r)**j*v for j,v in law.items()),len(graphs))
    print('mixed overlap',n,P,T,len(graphs),sorted(law.items()))

def posterior():
    # Raw likelihood vs residual packing after every consistent history
    # of two pair questions (answers here reveal the block on a hit).
    n=6
    b=F(1,3)
    z={1:F(1),2:F(1,30),3:F(1,120)}
    g=set(combinations(range(n),2))-{(1,4),(2,3),(1,5)}
    sites=[a for s in [2,3] for a in combinations(range(n),s) if same((a,))<=g]
    raw={}
    for p in partitions(n):
        if max(map(len,p))>3 or not same(p)<=g:continue
        raw[tuple(a for a in p if len(a)>1)]=prod(z[len(a)] for a in p)*b**(len(g)-len(same(p)))*(1-b)**(15-len(g))
    def fraction(s):
        if not s:return {frozenset():F(1)}
        a,*left=s
        f=fraction(left)
        for bag,val in fraction([u for u in left if set(u).isdisjoint(a)]).items():
            f[bag|{a}]=val*z[len(a)]/b**comb(len(a),2)
        return f
    cnt=0
    for asks in combinations(combinations(range(n),2),2):
        obs={}
        for p,mass in raw.items():
            ans=tuple(next((A for A in p if set(pair)<=set(A)),()) for pair in asks)
            obs.setdefault(ans,{})[frozenset(p)-set(ans)]=mass
        for ans,f in obs.items():
            visible=set().union(*ans)
            s=[A for A in sites if visible.isdisjoint(A) and not any(set(e)<=set(A) for e in asks)]
            psi=fraction(s)
            assert {k:v/f[frozenset()] for k,v in f.items()}==psi
            cnt+=1
    print('conditional residual laws',cnt)
def dependent():
    # Reconstruct conditional weights from every emission pattern, without using a recursion.
    p,t,c,f=F(2,11),F(1,37),F(3,5),F(1,2)
    n=6
    def emits(a):
        if len(a)==1:return [((),F(1))]
        if len(a)==2:return [((),p*(1-c)),((a,),p*c)]
        return [((),t*(1-f-3*(c-f))),((a,),t*f)]+[((e,),t*(c-f)) for e in combinations(a,2)]
    cases=0
    for blocks in partitions(n):
        if max(map(len,blocks))>3:continue
        for pattern in product(*map(emits,blocks)):
            visible=[a for v,_ in pattern for a in v]
            w=prod(p*c if len(a)==2 else t*f for a in visible)
            for a in blocks:
                if len(a)==1 or a in visible:continue
                if len(a)==2:w*=p*(1-c)
                elif any(set(e)<=set(a) for e in visible):w*=t*(c-f)/(p*c)
                else:w*=t*(1-f-3*(c-f))
            assert w==prod(q for _,q in pattern)
            cases+=1
    print("dependent emission factorizations",cases)
    # Both independent-channel uncertain sensitivities hide the same visible intensity.
    y,u,b,a=F(1,120),F(1,1000),F(1,11),F(3,4)
    other=b+y*(a-b)/(y+u)
    assert b<other<a and y*(a-b)==(y+u)*(other-b)
    print("sensitivity example",a,other)
if __name__=='__main__':
    checks()
    for cfg in [(7,1,1),(8,1,2),(9,2,1),(10,2,2)]:mixed(*cfg)
    posterior()
    dependent()
