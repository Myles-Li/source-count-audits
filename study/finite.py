"""Full finite experiment. Same number of positives in each noiseless graph.
Classes are equiprobable. Count graph likelihoods using integers."""
import itertools, numpy as np
from fractions import Fraction
def go(hit,fp,den):
    E=list(itertools.combinations(range(6),2))
    e=len(E)
    match=[set(M)for M in itertools.combinations(E,3)if len(set(sum(M,())))==6]
    tri=[set(itertools.combinations(T,2))for T in itertools.combinations(range(6),3)]
    assert len(match)==15 and len(tri)==20
    atoms=match+tri
    T=np.array([[int(pair in a)for pair in E]for a in atoms],dtype=np.int64)
    ix=np.array([sum(int(w)<<j for j,w in enumerate(t))for t in T])
    prior=np.array([4]*15+[3]*20,dtype=np.int64)
    sgn=np.array([1]*15+[-1]*20,dtype=np.int64)
    code=np.arange(1<<e)
    pop=np.array([int(x).bit_count() for x in code],dtype=np.int64)
    totals=np.zeros(12,dtype=np.int64)
    for slice in np.array_split(code,128):
        pos=pop[slice,None]
        tp=pop[slice[:,None]&ix[None,:]]
        fpos=pos-tp
        p=prior*hit**tp*(den-hit)**(3-tp)*fp**fpos*(den-fp)**(12-fpos)
        mass=p.sum(1)
        t=p*sgn
        u=t.sum(1)
        one=t@T
        # Signed masses on the two answers to query i, then on all answers to j.
        both=(t@(T[:,:,None]*T[:,None,:]).reshape(len(T),-1)).reshape(-1,e,e)
        yes=np.abs(both)+np.abs(one[:,:,None]-both)
        no=np.abs(one[:,None,:]-both)+np.abs(u[:,None,None]-one[:,None,:]-one[:,:,None]+both)
        gain1=np.abs(one)+np.abs(u[:,None]-one)
        gain2=yes.max(2)+no.max(2)
        post=p@T
        pick=post.argmax(1)
        dup=(gain1*(post==post.max(1,keepdims=True))).max(1)
        err=np.abs(2*post-mass[:,None])
        half=(gain1*(err==err.min(1,keepdims=True))).max(1)
        half0=err.argmin(1)
        j=np.arange(len(slice))
        data=[mass,np.abs(u),gain1[:,0],gain1[j,pick],gain1.max(1),(yes+no).max((1,2)),gain2[j,pick],gain2.max(1),gain2[:,0],dup,half,gain1[j,half0]]
        assert (data[7]>=data[5]).all() and (data[5]>=data[4]).all() and (data[4]>=data[3]).all()
        totals+=np.array([v.sum() for v in data])
    N=int(totals[0]);assert N==120*den**e
    print('hit fp den',hit,fp,den)
    for k,x in zip(['no audit','random one','most likely one','optimal one','two fixed after graph','most likely first then optimal','optimal adaptive two','random first then optimal','most likely best tie','most uncertain best tie','most uncertain first tie'],totals[1:]):
        a=Fraction(N+int(x),2*N)
        print(k,str(a),round(100*float(a),5))
if __name__=='__main__':
    for hit,fp,den in [(3,1,4),(4,1,5),(4,2,5),(5,1,6),(5,2,6),(6,2,6),(3,3,6)]:
        go(hit,fp,den)
