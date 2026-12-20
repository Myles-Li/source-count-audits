"""Reference algorithms for the independent model. Python standard library.
Supply a symmetric, zero-diagonal 0/1 matrix. Output estimates are for K/n.
The small-graph functions work over Fraction, without clipping by default.
"""
from itertools import combinations
from math import comb, prod
from fractions import Fraction as F

def weight(h, a):
    return a*(1-((a-1)/a)**(h+1))/(h+1)

def joint(h, pi):
    return sum(F((-1)**j * comb(h,j), j+1)/pi[j] for j in range(h+1))

def plan(X, t, m, rng, all_edges=False):
    n=len(X)
    centers=rng.sample(range(n),t)
    edges=set()
    for i in centers:
        for j in range(n):
            if i!=j and (all_edges or X[i][j]):
                edges.add((min(i,j),max(i,j)))
                if len(edges)>m:
                    return None
    return centers,sorted(edges)

def anchors(X, oracle, a, t, m, rng, pi=None, all_edges=False):
    """Precommit and abort before querying on overflow. No size cap is enforced on truth."""
    result=plan(X,t,m,rng,all_edges)
    if result is None:return None,0
    centers,edges=result
    d=[0]*len(X)
    for i,j in edges:
        if oracle(i,j):d[i]+=1; d[j]+=1
    def one(h):
        if all_edges:return F(1,h+1)
        return joint(h,pi) if pi is not None else weight(h,a)
    return sum(one(d[i]) for i in centers)/t,len(edges)

def clique(X, a, beta, j):
    return sum(prod((X[u][v]-beta)/(a-beta) for u,v in combinations(A,2))
               for A in combinations(range(len(X)),j))

def wedge(X,a,beta):
    n=len(X)
    total=0
    for i,row in enumerate(X):
        y=[(x-beta)/(a-beta) for j,x in enumerate(row) if j!=i]
        total+=sum(y)**2-sum(x*x for x in y)
    return total/n

def passive(X,a,B,b=None):
    n=len(X)
    if b is not None:
        return 1+sum((-1)**(j+1)*clique(X,a,b,j)/n for j in range(2,B+1))
    if n<3 or B<3:raise ValueError("unknown-background formula requires n,B >= 3")
    beta=F(sum(map(sum,X)),n*(n-1))
    if beta>=a/2:return 1
    c={j:clique(X,a,beta,j)/n for j in range(3,B+1)}
    d2=max(0,(6*c[3]-wedge(X,a,beta))*F(n-1,n-2))
    return 1-d2**.5/2+sum((-1)**(j+1)*c[j] for j in c)

if __name__=='__main__':
    from random import Random
    X=[[int(i//2==j//2 and i!=j) for j in range(6)] for i in range(6)]
    print(anchors(X,lambda i,j:i//2==j//2,F(1),6,3,Random(1)))
    print(passive(X,F(1),3,F(0)))

def passive_three(X,a,b=None):
    """B=3. Exact sufficient integer statistics via bitset intersections.
    With a,b rational the known-background path uses exact arithmetic.
    """
    n=len(X)
    if n<3:raise ValueError("at least three records required")
    masks=[sum(1<<j for j,x in enumerate(row) if x) for row in X]
    edges=sum(x.bit_count() for x in masks)//2
    forks=sum(comb(x.bit_count(),2) for x in masks)
    triangles=sum((masks[i]&masks[j]).bit_count() for i,j in combinations(range(n),2) if X[i][j])//3
    beta=F(edges,comb(n,2)) if b is None else b
    if b is None and beta>=a/2:return 1
    scale=a-beta
    c3=(triangles-beta*forks+beta**2*(n-2)*edges-beta**3*comb(n,3))/(n*scale**3)
    if b is not None:return 1-(edges-beta*comb(n,2))/(n*scale)+c3
    w=(2*forks-n*(n-1)*(n-2)*beta**2)/(n*scale**2)
    return 1-max(0,(6*c3-w)*F(n-1,n-2))**.5/2+c3

