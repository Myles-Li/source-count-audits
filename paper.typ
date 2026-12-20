#set document(title: "Counting sources from noisy links and exact pair audits")
#set page(paper:"a4", margin:(x:22mm,y:23mm),header:context {
  if counter(page).get().first()>1 {
    text(size:8pt,fill:rgb("#30625e"),tracking:.5pt)[COUNTING SOURCES #h(1fr) STATISTICAL THEORY AND EXPERIMENTS]
    v(3pt)
    line(length:100%,stroke:.45pt+rgb("#99b8b1"))
  }
}, footer:context {
  text(size:8pt,fill:rgb("#476369"))[Research manuscript #h(1fr) #counter(page).display("1 / 1",both:true)]
})
#set text(font:"Libertinus Serif",size:12pt,lang:"en",fill:rgb("#17242d"))
#set par(justify:true,leading:.66em)
#set block(spacing: .83em)
#let teal=rgb("#17615c")
#show heading.where(level:1):set text(size:18pt,fill:teal)
#show heading.where(level:2):set text(size:13pt,fill:teal)
#show math.equation.where(block:true):set block(above:.68em,below:.68em)
#let call(body)=block(width:100%,inset:10pt,fill:rgb("#edf5f2"),stroke:(left:1.6pt+teal),body)
#let pg(title)={pagebreak(); heading(level:1,title)}
#let tab(..args)={
  set text(size:10pt)
  set table(stroke:none,inset:5pt,fill:(x,y)=>if y==0 {rgb("#dcece8")} else if calc.even(y) {rgb("#f2f6f7")})
  table(..args)
}
#text(fill:teal,size:9pt,tracking:.7pt)[STATISTICS  /  PROVENANCE  /  QUERY COMPLEXITY]
#v(10pt)
#text(size:25pt,weight:"bold")[Counting sources from noisy links \ and exact pair audits]
#v(7pt)
#call[*Abstract.* Several reports can trace back to one observation. Suppose every pair has a noisy link and a costly audit can reveal whether the pair shares a source. We study how many audits suffice to estimate the number of sources to additive error $epsilon n$. With independent binary links, known sensitivity and a fixed group-size cap $B>=3$, the critical false-positive scales are $n^(-1/3)$ for a known background and $n^(-1/2)$ for an unknown background. At and above the respective noise scales, the minimax audit cost is of order $n b epsilon^(-2) log(1/delta)$ in a specified precision range. The lower bound allows adaptive queries and expected budgets. Its proof combines an overlap estimate for disjoint edges and triangles with a uniform bound on how much a query changes the odds between models. Correlated misses or much higher precision can change the cost. A text experiment illustrates both the value of auditing and the gap between counting and answering a claim.]
= 1.  The counting problem
Six reports may consist of three pairs of retellings. They may instead consist of three retellings of one event and three single reports. Both arrangements have three true links. Their source counts are three and four. This example appears in Klusowski and Wu [1, Eq. 38]. It shows why learning just the number of true links can fail.

We observe $n$ labelled records. An arbitrary partition has $K$ blocks of size at most a fixed integer $B >= 3$. For each unordered pair $e$, let $D_e$ indicate membership in the same block. Conditional on the partition, the bits $X_e$ are independent with
$ Pr(X_e=1) = b + (a-b) D_e, quad 0 < b < a <= 1. $
Sensitivity $a$ is a known fixed constant. The observer sees all of $X$ before paying one unit per exact query of $D_e$, even for $X_e=0$. Randomization and adaptation are allowed. The guarantee is
$ sup Pr(abs(hat(K)-K)>epsilon n) <= delta, $
where the supremum ranges over partitions and allowed backgrounds. We count either the largest number of queries on any path or its largest expectation over inputs. Consistency means that for every fixed $epsilon>0$ the worst error probability vanishes. A source is a unit of provenance defined before counting. Two sources can share biases or reach the same conclusion. Neither truth nor statistical independence follows from their number.

#pg[2.  Results and scope]
Let $b in [l_n,h_n]$, with both endpoints comparable to $beta_n=n^(-alpha)$ for fixed $0<alpha<1$. Put $Delta_n=h_n-l_n$. We include a singleton interval. Constants may depend on $a,B$ and the comparison constants, and on a stated positive lower bound on interval width.
#call[*Theorem 1 (consistency).* With no audits, uniform consistency holds exactly when
$ alpha>1/3 quad "and" quad ( alpha>1/2 quad "or" quad n Delta_n -> 0 ). $
For $alpha <= 1/3$, consistency is equivalent to $m_n/(n beta_n) -> infinity$. For $1/3 < alpha <= 1/2$, the same divergence is needed along every subsequence with $n Delta_n$ bounded below by a positive constant, and suffices on those subsequences. Both cost conventions give these conditions.]
#tab(columns:(1.15fr,1fr,1fr),[False-positive rate],[No audits suffice],[Audits necessary],
[Known to $o(1/n)$],[$alpha>1/3$],[$alpha<=1/3$],
[Interval of width $asymp beta_n$],[$alpha>1/2$],[$alpha<=1/2$])
#v(3pt)
*Theorem 2 (accuracy and confidence).* In either hard region, take $0<epsilon<=epsilon_0$, $0<delta<=delta_0$ and $n epsilon^2 >= C log(1/delta)$, for sufficiently small fixed $epsilon_0,delta_0$ and sufficiently large $C$. The second region, $1/3 < alpha <= 1/2$, requires $Delta_n >= C_0 epsilon/n$. For all sufficiently large $n$ the minimax cost satisfies
$ m^* asymp n beta_n epsilon^(-2) log(1/delta). $
The lower bound holds for worst expected cost, the upper for hard cost. Centers can be chosen before seeing $X$, and the whole query set can be fixed after seeing $X$ but before receiving answers. For each fixed confidence strictly above one half the same order holds for sufficiently small fixed error, with constants depending on confidence. We give the argument for this last extension in Section 9.

*Theorem 3 (finer resolution).* On either side of the passive thresholds, for $0<=epsilon<=epsilon_0$, $n epsilon^2 <= c log(1/delta)$, $0<delta<=delta_0$, the cost is $Theta(n^2)$ if $a<1$. For $a=1$ the worst expected cost is $Theta(n^2 beta_n)$. Writing $R=n^2 beta_n$ and $t=log(1/delta)$, the hard cost is
$ Theta(min(n^2,R+t/log(e+t/R))). $ This includes exact counting at fixed small failure probability. The constants $c,C$ leave a transition band. We do not determine sharp constants or a full risk curve inside it.

*Interpretation.* A positive result for coarse estimation need not extend to exact counts. Reading the whole graph already costs quadratic time in a dense representation. Statistical query savings alone imply no end-to-end speedup. For two lists of length $n$, separate estimates compare correctly with probability at least $1-2delta$ if their counts differ by more than $2epsilon n$. The lower bounds concern estimation.

#pg[3.  Estimation by preselected centers]
Sample $t<=n$ distinct records uniformly, independently of $X$. For each sampled record ask about all its positive incident pairs, reusing answers. Before querying, abort with a default estimate if the union exceeds the budget. For each center let $H$ count its confirmed hits. Return $n$ times the mean of
$ w(H)=a/(H+1) (1-((a-1)/a)^(H+1)). $
For a center in a block of size $s$, $H$ has the binomial law with parameters $s-1,a$ in the uncapped experiment. Using $binom(s-1,k)/(k+1)=binom(s,k+1)/s$ and the binomial theorem gives $bb(E) w(H)=1/s$. The contribution is the sampled-clique correction of [1, Eq. 26], shared among sampled members and multiplied by $a$. Summing the means over all records gives $K$.

== A finite hard cap
Let $L=max(1,max_(0<=k<B) abs(w(k)))$. For $eta in (0,1)$ set
$ m=t(B-1)+ceil(2 t n h_n + log(1/eta)). $
The number of distinct cross-block queries conditional on centers is dominated by a binomial variable of parameters $t n,h_n$. Its exponential moment at one is at most $exp((e-1)t n h_n)$. Markov's inequality bounds overflow by $eta$. Conditional on the centers, uncapped sums from distinct blocks are independent. A block with $j$ sampled members contributes a variable of range length at most $2 L j$, with $sum j^2 <= B t$. Hoeffding's inequality, then its sampling-without-replacement version for the conditional means $1/s$, give
$ Pr(abs(hat(K)-K)>epsilon n) <= eta + 2 exp(-t epsilon^2/(8 B L^2)) + 2 exp(-t epsilon^2/2). $
Thus $eta=delta/3$ and $t=ceil(8 B L^2 epsilon^(-2) log(6/delta))$ suffice whenever $t<=n$. This proves the upper half of Theorem 2. For consistency alone one can take $t$ tending slowly to infinity under the available budget and $eta=exp(-t)$. Every query is fixed before any reply. Stopping after the last affordable center can bias the estimate and is outside this proof.

== Implementation
An adjacency list makes the planning work proportional to the selected degrees plus $t$, apart from sampling and set operations. Without preprocessing a scan costs $O(t n)$. An alternative requiring no distribution assumptions audits every pair incident to each center and uses its exact reciprocal block size. This costs at most $t(n-1)$ and needs only the sampling term. Exact source identifiers, if reliable and available, bypass this experiment entirely.

#pg[4.  Counting without queries]
Put $Y_e=(X_e-b)/(a-b)$ and $C_(j) (Y)=sum_(abs(A)=j) product_(e in binom(A,2)) Y_e$, with $C_1=n$. These are the noisy subgraph corrections of [3, Eq. 19]. Independence gives $bb(E) C_j=sum_s N_s binom(s,j)$ for block counts $N_s$. Hence $sum_(j=1)^B (-1)^(j+1) C_j$ is unbiased by inclusion-exclusion. The relevant error is on the scale $n$.

*Lemma 4.* Set
$ F_n^2=1/n+sum_(h=2)^B n^(h-2)b^(binom(h,2)). $
For $j>=3$ and deterministic $abs(u)<=L/n$, the mean of $C_(j) (Y-u)$ differs from $bb(E) C_(j) (Y)$ by $O_(L) (1)$ and its variance is $O_(L) (n^2 F_n^2)$. The variance bound also holds for $j=2$ at $u=0$.

*Proof.* Here and below the cap and sensitivity are fixed. A set meeting $h$ blocks has $O(n^h)$ choices and at least $h-1$ cross edges incident to a vertex from one of them. More precisely the minimum cross count for multiplicities summing to $j$ is $(h-1)(j-h/2)$, at least $h$ when $j>=3,h>=2$. Each such edge costs $O(1/n)$ in expectation. Within one block the perturbation costs $O(1/n)$ per set.

Write $Y=D+Z$. Products of distinct nonempty sets of centered noises are orthogonal. For a fixed noise edge set $R$, let its endpoints meet $h$ blocks. Its coefficient is the sum over extensions to $j$ vertices of products of the remaining means $D_e-u$. If $k$ cross edges among the endpoints are missing from $R$, these contribute $O(n^(-k))$. For each of $l$ additional blocks, one new vertex must connect by a mean edge to an old endpoint, paying $O(1/n)$ against $O(n)$ choices. Other vertices in any chosen block have boundedly many choices. The coefficient is therefore $O(n^(-k))$. With $r$ cross edges in $R$, the noise product has second moment $O(b^r)$, since only cross-edge variances are $O(b)$. There are $O(n^h)$ choices per pattern. Now $r+k>=binom(h,2)$ and $n^(-2)<=b$ eventually. Summing over finitely many patterns proves the bound. #h(1fr) □

The same bound in probability holds uniformly over this whole range of shifts. The difference from the unshifted target is a polynomial in $n u$ (here $n$ times $u$) of bounded degree. Interpolate at a fixed grid on $[-L,L]$ and use Chebyshev at each node. In particular a data-dependent shift is allowed. Since $F_n -> 0$ precisely for $alpha>1/3$ when $B>=3$, this proves the known-background upper bound. For a supplied approximation $b'$ within $L/n$, the same interpolation argument for pairs bounds normalized error by $O_(P) (F_n)+O(n abs(b'-b))$, including rescaling. In fact for pairs the shift simply subtracts $binom(n,2) u$. Thus error $o(1/n)$ in the background is sufficient. For each fixed $j$ a direct implementation takes $O(n^j)$ operations. For triples one can also count triangles, wedges and edges of $X$ before applying the polynomial correction.

#pg[5.  Learning the background from the same graph]
Let $d=2 sum_s N_s binom(s,2)/n$ and $t_3=6 sum_s N_s binom(s,3)/n$. The mean of $Y$ over unordered edges has expectation $r=d/(n-1)$. Write $overline(Y)$ for this sample mean. Define the ordered wedge statistic
$ W(U)=1/n sum_(i,j,k " distinct") U_(i j) U_(i k). $
Exactly,
$ W(Y-overline(Y))=W(Y)-(n-1)(n-2) overline(Y)^2. $
For the true block graph $W(D)=t_3$. Independence gives $bb(E)W(Y)=t_3$. In the noise expansion the linear coefficients before dividing by $n$ are bounded by $4(B-1)$. Quadratic terms correspond to adjacent edges, with multiplicity two. The sums of incident variances are $O(1+n b)$ at every vertex. Orthogonality therefore gives
$ "Var" W(Y) = O(1/n+b+n b^2), quad "Var" overline(Y)=O(b/n^2+1/n^3). $

== Removing the unknown scale
Let $overline(X)$ denote graph density and use $U=(X-overline(X))/(a-overline(X))$, returning a default if $overline(X)>=a/2$. In the proof, $U=(Y-overline(Y))/(1-overline(Y))$. With probability tending to one $abs(overline(Y))<=2B/n$. Lemma 4 and interpolation then control $C_(j) (U)$ simultaneously for $j>=3$. Define
$ hat(d) = sqrt(max(0,(n-1)/(n-2) (frac(6 C_(3) (U),n)-W(U)))) ,
 quad hat(K)/n=1-hat(d)/2+sum_(j=3)^B (-1)^(j+1) frac(C_(j) (U),n). $
Indeed $(n-1)(n-2)r^2=d^2 (n-2)/(n-1)$. Put $G_n=sqrt(1/n+b+n b^2)$. For $alpha>1/2$ both $G_n$ and $F_n$ vanish. For fixed $lambda>=1$ and all large $n$, with failure probability at most $C/lambda^2$ the errors in the normalized higher clique counts are at most $C lambda F_n$, and the error before the square root relative to $d^2$ is at most $C(lambda F_n+lambda^2 G_n)$. To see the latter, bound $n abs(overline(Y)-r)$ by $C lambda sqrt(b+1/n)$ and expand the square. The rescaling costs $O(1/n)$ on bounded statistics. Taking a nonnegative square root loses at most the square root of the error, including when $d=0$.

For intermediate widths, use the midpoint estimator when $n Delta_n$ is small and the center procedure when $n beta_n/m_n$ is smaller, interpreting division by zero as infinity. For $1/3<alpha<=1/2$ the subsequence criterion in Theorem 1 says exactly that the minimum tends to zero. This proves sufficiency. The statistic uses the signed wedge of [5] together with a triangle term to handle groups larger than two.

#pg[6.  Why the free graphs overlap]
We first work at sensitivity one with background $p$. Plant a uniformly labelled packing of $P$ pairs and $T$ triples, completing every block to a clique. Let $ell=P+3T$, $M=binom(n,2)$, $r=ell/M$, $q=p+(1-p)r$ and $Q=G(n,q)$. Assume $ell<=n/12$. Denote the graph likelihood relative to $Q$ by $L$. Define $lambda=(1-p)^2/(q(1-q))$, $A=1-lambda r(1-r)$ and $u=lambda/A^2$.
#call[*Lemma 5.* For large $n$ and $n p -> infinity$,
$ log bb(E)_Q L^2 <= 8 M r^3 lambda^2 + (6 T^2)/(n)_3 (3u^2+u^3). $
Here $(n)_j$ is a falling factorial. The second term vanishes for matchings.]
*Proof.* If $J$ counts common planted edges of two independent packings, multiplying Bernoulli likelihoods gives
$ bb(E)_Q L^2 = A^(2 ell)(1+lambda r^2)^(M-2 ell) bb(E) (1+u)^J. $
The factor at one edge for planted indicators $d,e$ is $1+lambda (d-r)(e-r)$. The ratio for a shared edge follows by multiplying the both-planted and neither-planted factors, whose product is $A^2+lambda$.

Expand over subsets of the first packing's edges. Take $j$ triangles with two or three selected edges and $i$ single-edge components. Each of the former must occupy a separate triangle in the second packing, with six embeddings. Single edges need distinct remaining blocks, with two orientations each. Write $H_(i j)$ for the coefficient of $x^i$ in $(1+x)^P (1+3x)^(T-j)$. Counting both the selection and its images gives exactly
$ bb(E)(1+u)^J = sum_(i,j) ((T)_j^2 6^j (3u^2+u^3)^j H_(i j)^2 i! 2^i u^i)/(j! (n)_(3j+2i)). $
The sum is over feasible nonnegative indices. Use $i! H_(i j) <=(ell-3j)_i$. At triangle step $k<j$ the numerator loss factor $(1-k/T)^2$ is at most $product_(s=0)^2 (1-3k/(n-s))$, since $9T<=n-2$. At single-edge step $k<i$ use $(1-(3j+k)/ell)^2 <= product_(s=0)^1 (1-(3j+2k)/(n-s))$. For either inequality, the sum of denominator losses is at most the numerator's unsquared loss. Thus the series is bounded by $exp(ell^2 u/M+6T^2 (3u^2+u^3)/(n)_3)$. Finally $log(1+x)<=x$ bounds the log prefactor by $-M r^2 lambda$, and $u-lambda<=8r lambda^2$ since $lambda r<=1/2$ eventually. #h(1fr) □

*Connection to the formal bound.* If $f_(j i)$ denotes a summand extended by zero, counting all ways to extend a single-edge selection gives
$ (i+1) H_((i+1)j) <= (ell-3j-i) H_(i j) $
on the feasible range. Combining this with the same loss inequalities bounds $(i+1) f_(j(i+1))$ by $(ell^2 u/M) f_(j i)$. Similarly $(j+1) f_((j+1)0)$ is at most $frac(6 T^2 (3u^2+u^3),(n)_3) f_(j 0)$. The Lean theorem takes these two recurrences as inputs.

#pg[7.  Two close experiments with different counts]
Use a prior with independent Poisson numbers of singles, pairs and triples of means $n x,n y,n z$, conditioned on using exactly $n$ vertices and then uniformly labelled. Here $x=1-2y-3z>=1/2$. The probability of a specific packing is proportional to the product of activities
$ z_2=2y/(n x^2), quad z_3=6z/(n^2 x^3) $
over its nonsingleton blocks, by the labelled partition count. The conditional law of the last two counts is dominated by a constant times their unconditioned law. Indeed the maximum singleton point probability is $O(n^(-1/2))$ and the normalizing probability is $Omega(n^(-1/2))$ by restricting both other counts to within $C sqrt(n)$ of their means and using Stirling's formula. Consequently $K/n$ differs from $1-y-2z$ by more than $epsilon$ with probability at most $C exp(-c n epsilon^2)$ for $0<epsilon<=1$, by Poisson tails.

Choose a small fixed $rho>0$ and $s=6epsilon<=rho/4$. Use the following alternatives.
#tab(columns:(1.4fr,1fr,1fr,1.3fr),[Region],[First $(y,z)$],[Second $(y,z)$],[Background],
[$alpha<=1/3$],[$(rho,rho)$],[$(rho-3s,rho+s)$],[common $p$],
[$1/3<alpha<=1/2$ with room],[$(rho,0)$],[$(rho+s,0)$],[adjusted $p$])
The centers of $K/n$ differ by $s$. Match $q_*=p+(1-p)n(y+3z)/M$ in both worlds. In the second row solve for the second $p$ keeping the first at $h_n$. This decreases $p$ by $O(s/n)$. For general sensitivity, simulate the original observer by independently sending input ones to ones with probability $a$ and zeros with probability $p_0 (1-a)/(1-p_0)$, where $p_0$ is the first background. This fixes $p_0$, maps the second background into the allowed interval if $Delta_n>=C_0 epsilon/n$, and preserves audit answers. The channel is identical under both laws.

== Common mass
Restrict counts to within $H sqrt(n)$ of their nominal values, losing arbitrarily little by taking $H$ large. Then $abs(q-q_*)=O_(H) (n^(-3/2))$, so the product graph laws differ in total variation by $O_(H) ((n p)^(-1/2))$ using the Bernoulli chi-square bound. Lemma 5 gives log second moment $O(rho^3/(n p^2)+rho^2/(n p^3))$ in row one and $O(rho^3/(n p^2))$ in row two. These can be made arbitrarily small uniformly by choosing $rho$ small. Cauchy-Schwarz and mixing give common mass arbitrarily near one, including at equality. The restriction is used only to bound distance. All posterior calculations use the original priors.

#pg[8.  What an adaptive audit can reveal]
On the common graph retain only graphs of maximum degree $O(n p)$ and, in row one, maximum pair codegree $O(n p^2)$. These events have probability tending to one under $G(n,q_*)$ by binomial tails and a union bound, since the respective means dominate $log n$. The pointwise minimum of the two graph laws restricted to this event has mass $gamma$ as close to one as needed. Simulator randomness can be included in this measure.

At sensitivity one, conditional on the graph, the sites are its edges and, in row one, its triangles. Each site has weight $z_2/p$ or $z_3/p^3$. Only vertex-disjoint choices are allowed. A negative audit deletes all sites containing the pair. Strengthen a positive reply to reveal its whole block and remove that site and every conflict. At every reachable history the remaining law is the same weighted packing on the remaining sites. This follows by factoring out the forced weights. It also follows for histories selected using the entire initial graph and a fixed random seed.

For site $i$, let $w_i$ be the larger weight under the two laws. The log weights differ by at most $d=C_rho s$, by the formulas of Section 7 and $abs(Delta p)/p=O(s/(n p))$. Each vertex belongs to $O(n p)$ edges and $O(n^2 p^3)$ triangles by the two degree bounds. With small $rho$, the sum of caps over conflicts of any site is at most $1/2$. All sites containing one queried pair have total cap at most $W=C/(n p)$, including its $O(n p^2)$ possible triangles.

*Lemma 6 (uniform odds).* In any remaining set $S$ the two log odds of including a site differ by at most $2d$.

*Proof.* Let $Z(S)$ be the sum of products over allowed packings, $N_i$ the conflicts of $i$ excluding itself, and $T=S without {i}$. For weight $v_i$, the odds are
$ x_i=v_i Z(T without N_i)/Z(T) <= w_i, quad Z(S)/Z(T)=1+x_i. $
Induct on $abs(S)$. Denote the other odds by $y_i$. On smaller sets, deleting one site $j$ changes the difference of log partition functions by at most $2d w_j$, since the derivative of $log(1+exp(t))$ is bounded by $exp(t)$. Delete $T ∩ N_i$ one by one. This costs at most $d$, and the site's own log weight costs at most $d$. The empty case is vacuous. #h(1fr) □

The key uniformity is over all subsets, including those resulting from long runs of misses. Conditional on a graph, an exceptionally likely positive cannot invalidate the cap. Averaging a prior hit probability before selecting a pair would miss this issue.


#pg[9.  From posterior odds to query complexity]
A strengthened audit can be simulated by testing membership of its candidate sites until a hit or exhaustion. Pairs resolved by earlier answers cost no tests. The conditional probabilities at one binary test are $u=x/(1+x)$ and $v=y/(1+y)$ for the two odds. The relative entropy in either direction is bounded by their sum
$ (u-v)(log x-log y) <= 4 d^2 w_i. $
Indeed the logistic function of log odds has derivative at most $w_i$ throughout the interval. Summing the conditional divergences by the chain rule charges at most $4d^2 W$ per paid question in expectation. There is no union bound over histories. We can remove repeated questions, bound depth by $M$ paid questions, and sample any randomized decision rule as a mixture of deterministic trees. For testing two worlds all choices and final decisions are finite.

Let $U_g,V_g$ be the probabilities of deciding for the first model given graph and seed $g$, and $m_g$ the first model's conditional expected cost. For $t>=1$, the binary variational inequality gives
$ U_g log t <= log(1+(t-1)V_g)+4 d^2 W m_g. $
For example, tilt the second law by a factor $t$ on the event of choosing the first and use nonnegativity of relative entropy. A direct induction is checked in Lean. Integrate against the common submeasure from Section 8. If each unconditional testing error is at most $r$, then
$ (gamma-r) log t <= (t-1) r +4 d^2 W m. $
This uses domination by the first law for the cost. It works for an expected budget even if rare histories are expensive.

== Finishing Theorems 1 and 2
Threshold the estimate at the midpoint of the two nominal counts. If truth lies within $epsilon n$ of its center and the estimator errs by at most $epsilon n$, this decision is correct. Thus take $r=delta+C exp(-c n epsilon^2)<=2delta$ in Theorem 2. With $gamma>=1/2$ and $t=1/r$, the last display gives the required $Omega(n beta_n epsilon^(-2) log(1/delta))$ for sufficiently small $delta_0$. For any fixed $delta<1/2$, choose $gamma>2delta$ and $t$ slightly above one. The difference of the two sides excluding the cost has positive derivative at one in the limit. This proves the fixed-confidence extension, with $epsilon_0$ chosen after $rho$.

If $m/(n beta_n)$ stays bounded on a hard subsequence, choose a fixed small admissible $epsilon$ and then a fixed $delta$ small enough to contradict that bound. Uniform consistency is impossible. Conversely Sections 3 to 5 supply the upper bounds. The argument covers every integer $n$ sufficiently large without divisibility restrictions.

#pg[10.  When almost every pair can matter]
*Proof of Theorem 3.* Use only singletons and pairs with prior activity $theta/n$ for a small fixed $theta>0$. Fix an admissible background. For $a<1$ even give away the truth on all alarms. The remaining candidates are nonalarms on the remaining vertices, of posterior weight $w=theta(1-a)/(n(1-b))$. For $a=1$ the candidates are the alarms, of weight $w=theta/(n b)$. These formulas are likelihood ratios. Revealed true pairs remove both endpoints, misses delete the pair, and the residual law always remains a weighted matching.

Write $D=n$ or $n b$ respectively. Initially, with probability bounded away from zero, the graph of candidates has $Omega(n D)$ edges and maximum degree $O(D)$. For the first case the expected number of true pairs is at most $theta n/2$ by deleting a site in the prior. Markov bounds the endpoints lost, and the total alarm count is $o(n^2)$ in probability. For the second case use the background graph plus at most one extra edge per vertex and binomial tails. Fix constants in these events. With expected cost at most $c_1 n D$, Markov ensures that only a small fraction of these edges are queried with high probability for small $c_1$. Each fresh feasible query hits with conditional probability at most $w=O(1/D)$. The expected number of hits is at most $w c_1 n D$. Another Markov bound controls the extra edges removed at their endpoints. A set of transcripts of probability bounded below thus leaves $Omega(n D)$ edges, maximum degree $O(D)$, and weight $w asymp 1/D$.

Draw two independent residual matchings from that posterior. Their multigraph union has in expectation $Omega(n)$ isolated single edges. Indeed in either draw a vertex is covered with probability at most its degree times $w$. Take $theta$ small enough that the two endpoints of any edge are both free with probability at least $1/2$. Adding the edge bijects such matchings with those containing it and multiplies weight by $w$. Hence each candidate contributes at least $w/4$ to the expectation. Since the count is at most $n$, with constant probability it is at least $c_2 n$.

Condition on the union and the colors of all other edges. The isolated single edges receive independent fair colors, because all colorings preserve product weight. The difference of the two matching sizes is a translate of a fair sign sum. For $k>=c_2 n$ signs its probability of leaving any interval of radius $2 epsilon n$ is at least $c_3 exp(-C_3 n epsilon^2)$ for small $epsilon$. Indeed one tail beyond this radius from zero must escape. Sum the next $floor(sqrt(k))$ admissible masses on that side. Stirling bounds each below by $c k^(-1/2) exp(-C(1+n epsilon^2))$ since the offsets stay below $k/2$. At least one posterior count must then miss the same estimate by more than $epsilon n$.

#pg[11.  Dependence and calibration]
Averaging the bound of Section 10 and dividing by two gives worst failure at least $c_4 exp(-C_3 n epsilon^2)$. Choosing $c,delta_0$ small proves the lower bounds of Theorem 3. Audit all pairs for the first upper bound. With perfect sensitivity audit all alarms up to $n(B-1)/2+2 M h_n+log(1/delta)$ rounded up, using the overflow bound of Section 3. This settles the expected cost (all alarms can always be queried) and the hard cost for $log(1/delta)=O(n^2 beta_n)$. Appendix A treats higher confidence.

== What is needed for calibration
Suppose each specified set of $j$ true neighbors of a center all fires with probability $pi_j>0$, common across centers and sizes, with $pi_0=1$. Conditional on block size $s$,
$ bb(E) binom(H,j)=binom(s-1,j) pi_j, quad
 w_(pi) (H)=sum_(j=0)^H ((-1)^j binom(H,j))/((j+1)pi_j). $
Integrating $(1-x)^(s-1)$ on the unit interval gives mean $1/s$. With independent within-block vectors across blocks and independent cross-block bits the same hard-cap proof applies using the new range. With estimates $tilde(pi)_j$ from an external sample the conditional bias per record is bounded by
$ sum_(j=1)^(s-1) binom(s-1,j)/(j+1) abs(pi_j/tilde(pi)_j-1). $
This covers drift by comparing deployment to calibration probabilities. With one prespecified star per independent labelled example for each order, $L$ examples per order, Hoeffding and a union bound bound all sampling errors by $sqrt(log(2B/eta)/(2L))$ with failure $eta$. If deployment and training differ by at most $tau$, add $tau$. Use a positive lower bound on the denominators or decline to estimate. These examples require known origins and have their own cost. Cross-validation does not certify small drift. For three records, using the independence weights when the two-hit probability is $c$ biases expected total contribution by $c/a^2-1$.

== A lower bound with the same marginals
*Theorem 7.* For $0<a<1$, even known $a,b$, independent blocks, independent cross edges and exchangeability within each block size permit minimax cost $Theta(n epsilon^(-2) log(1/delta))$ under the accuracy and confidence constraints of Theorem 2. Here the within-block joint law is unknown and may depend on size. All-pairs center sampling gives the upper bound. The next page proves necessity. If $a=1$, true edges always fire and this obstruction disappears. Even with arbitrary dependence of false positives, Markov on the total center cost gives consistency for $m/(n b) -> infinity$, with no exponential overflow guarantee from marginals alone.

#pg[12.  A construction with dependent misses]
*Proof of Theorem 7.* Generate a visible subgraph inside each true block and then take its union with an independent background graph of rate $b$ on all pairs. We may give both layers to the observer. Let $c=(a-b)/(1-b)$, bounded away from zero and one for large $n$. A true pair is visible with probability $c$. A triple is complete with probability $f$, shows each specified single edge alone with probability $c-f$ and is empty otherwise. This has exactly the required marginals.

Use the Poisson prior of Section 7 with $y=H rho-3u$, $z=rho+u$, $u in {0,6epsilon}$. Here $H$ is a large fixed constant and $rho$ is sufficiently small. Take $f_0=c-v$ with small fixed $v>0$ and $f=f_0 rho/z$. At $u=0$ the empty-triple probability is $1-c-2v>0$. For $epsilon/rho$ small all probabilities stay uniformly positive. The nominal source densities differ by $6epsilon$. Before conditioning the mean numbers of visible cliques of sizes three and two, divided by $n$, are $z f$ and $y c+3z(c-f)$, both invariant. The mean number of visible singles is then invariant by vertex conservation.

*Overlap.* Poisson splitting gives independent counts for singles, empty pairs, visible pairs, empty triples, and triples showing one edge, plus a sixth for complete triples. All means are of order $n$. For every visible pair and triple count within $sqrt(n)$ of their common means, let the three hidden counts (empty pairs, empty triples, partial triples) range independently within $sqrt(n)$ of their respective means. These choices determine the remaining three counts by subtraction using the visible singles, pairs and triples. Each is within $O(sqrt(n))$ of its mean. Stirling gives $Omega(n^(-3))$ per six-tuple and there are $Omega(n^(3/2))$ choices. Divide by the $O(n^(-1/2))$ conditioning probability. Thus each visible count pair has mass $Omega(1/n)$ under both laws. There are $Omega(n)$ such count pairs and conditional labellings are uniform by symmetry. Common mass is bounded below by a constant.

*Residual experiment.* Visible components are indivisible. Hidden sites are two or three visible singletons, or one visible pair with one singleton. Relative to leaving components separate their activities are
$ z_2 (1-c), quad z_3 (1-f-3(c-f)), quad z_3 (c-f)/(z_2 c), $
respectively. This follows by comparing the labelled prior and the exact visible pattern. Incident cap sums are $O(H rho + rho + 1/H)$ per component, hence small. Log differences are $O_(H,rho)(epsilon)$ and any question between components has cap sum $O(1/n)$. Questions within a component are settled. Sections 8 and 9 apply with this constant common mass and sufficiently small $delta_0$. This proves the claim. #h(1fr) □


#pg[13.  What should one ask in a small bag?]
For a finite prior, the best next question for a binary decision with one step remaining maximizes the sum, over both replies, of the larger joint mass of reply and class. This is decision-theoretic active learning [10]. The most probable duplicate can be almost certain under both classes. In the six-record example of Section 1, take equiprobable classes, uniform labels, $a=3/4,b=1/4$. Exact summation over 32,768 graphs gives 64.40% without queries, 68.31% for one random question, 71.28% for the most probable link, 73.84% for closest to one half with favorable ties and 80.50% for the best decision. Two questions fixed after the graph attain 87.73%, compared to 89.33% with optimal adaptation. These numbers use the true prior.

== Held-out sources
We created bags of six sentences drawn from abstracts in SciFact [11]. The reference source is the abstract ID. Different abstracts may share underlying research. We used all 4,792 abstracts with at least five sentences, split by ID into three folds. For each held-out fold we trained TF-IDF and binned same-source versus different-source cosine likelihood ratios on the other two folds. We fit no language model. A working posterior over the 202 partitions with maximum block size five multiplies these ratios over within-block pairs. It assumes independence for scoring. Text similarities do not satisfy that model.

In the mixed design, each comparison draws a low-count bag of shape $(2,2,2)$ or $(1,2,3)$ and a high-count bag of shape $(1,1,1,3)$ or $(1,1,2,2)$ with uniform choices. We put 96% prior mass on this design, uniform over shapes then labellings, and 4% uniformly on all 202 partitions. This is substantial design information. Audit replies remove incompatible partitions. Each bag is scored separately by posterior probability of $K>=4$. We award half credit for ties when comparing scores. This downstream comparison differs from the per-bag classification loss used to select questions.

#tab(columns:(1.4fr,1fr,1fr,1fr,1fr,1fr),[Design],[Blind],[Similar],[Uncertain],[Greedy],[Two-step],
[Mixed],[71.46],[77.40],[88.02],[88.33],[87.92],
[Matched],[87.29],[90.94],[97.29],[98.33],[97.50],
[Topic],[70.94],[75.63],[86.35],[88.02],[87.92],
[Complement],[53.02],[57.81],[67.81],[69.90],[66.46],
[Near titles],[68.33],[74.79],[87.71],[89.17],[88.54],
[Heavy],[94.38],[94.58],[96.77],[97.92],[97.50])
#text(size:9.4pt)[Table 1. Percent correct across 480 comparisons per design. Blind uses no queries. All others spend two per bag. Similar ranks cosine. Uncertain minimizes distance of same-source probability to one half. Greedy optimizes one decision at a time. Two-step plans for both replies to the first question. All use the same final scoring rule.]

#pg[14.  What the comparison leaves out]
Matched uses the two shapes in Section 1. Topic restricts abstracts to cancer-related terms. Complement minimizes mutual cosine within a source among five sampled sentences. Near titles tries to substitute a nearest title neighbor for a distinct source. Heavy uses $(5,1)$ versus $(3,1,1,1)$. The trials reuse sources. Percentages are descriptive and the folds share training data.

In mixed bags random questions scored 76.04%, most probable 78.02%, starting with a random center and ranking its pairs by cosine 77.81%, and an optimized fixed pair of questions 87.19%. Complete linkage with a training-selected cut scored 65.73%. Counting records covered by confirmed links and favoring fewer covered records scored 70.42% after similarity selection and 83.02% after greedy selection. Retaining source IDs scores 100%. Greedy beat uncertainty on 23 trials and lost on 22. Mean absolute errors using posterior means were 0.235 and 0.230 sources respectively. In the complement condition the sign of the comparison advantage changes when one fold is omitted. We find no stable case for preferring greedy selection over uncertainty.

For greedy selection in mixed bags the per-bag false-positive and false-negative rates at a half cutoff were 24.79% and 10.00%. Restricting to scores outside $[0.25,0.75]$ retained 86.04% with 13.80% error. For complement the latter error rose to 37.04%. Topic-only calibration raised the topic comparison from 88.02% to 88.75%. A single uniform center with alarms above 0.065 and cap two, using Section 3 and default 3.5 on overflow, scored 59.79% in mixed bags at 0.645 audits per bag. The joint correction scored 57.29%. In heavy bags 23.54% overflowed. A rate-optimal procedure need not work well this far from its sample-size guarantee.

== A reversal in an earlier screen
On Flickr8k [12] we compared two bags of 48 captions with an eight-image count gap and up to 24 audits per side. Each cell uses 400 resampled comparisons. Test images were reused during exploration. A topic bag restricts images to those with a dog caption. Matched holds true pair counts equal.
#tab(columns:(1.5fr,1fr,1fr,1fr,1fr),[Design],[Blind],[Hit features],[Richer fit],[Coverage],
[Mixed],[88.50],[94.75],[95.25],[92.38],
[Topic mixed],[65.00],[85.00],[85.75],[87.63],
[Matched],[71.50],[57.50],[70.25],[94.25],
[Topic matched],[57.75],[50.25],[53.75],[73.25])
#text(size:9.4pt)[Table 2. Percent correct. The last three use identical highest-cosine queries. Ridge regression on mixed training bags uses graph summaries alone, adds hit features, then adds coverage and connectivity. The last column uses only confirmed coverage, a post hoc baseline. The image, rather than an event or a fact, defines the reference label.]

#pg[15.  From source counts to answers]
Three captions of a common Flickr8k test image miss both links at a random center 12.64% of the time, versus 7.65% under independence. Over all test triples the expected total weight per source was 1.0888 under the training independence correction and 0.9880 with training joint rates. On the dog subset these became 1.0317 and 0.9259. Using dog-only calibration gave 1.0725 and 0.9934. This calculation averages all triples and uses labels. It measures bias separately from budgeted performance.

== A diagnostic on annotated evidence
We tested a different endpoint on SciFact. We supply the annotated evidence sentences for development claims with evidence, excluding claims without such annotations. We train a class-balanced logistic classifier on claim and evidence TF-IDF, overlap and negation features, after excluding training claims sharing evidence documents with development. We use 707 sentence examples from 339 training claims and evaluate 366 sentences from 188 claims. A sentence inherits the evidence-set label for training. Evidence sets can require multiple sentences, so this is a weak stance model even with gold retrieval.

Average logits within confirmed components, then average components. Compare raw sentences, up to two random or highest-cosine audits per claim, and full document IDs. All four give 131 correct out of 188 and six out of ten on the multi-abstract subset, with the same decisions there. There are only three contradiction labels among those ten. All annotated documents per claim agree in stance. For example, claim 873 has twelve evidence sentences from five abstracts. Full grouping reduces the positive score from 0.938 to 0.884 but leaves the incorrect sign. These results provide no evidence of improved answers. Neither conflicting-source reasoning nor open retrieval is evaluated.

== Costs and limits
One recorded single-thread CPU run took 6.88 seconds for fitting and indexing and 2.94 seconds for drawing and building all comparison graphs. Across 5,760 bags the two-query loops including scoring took about 0.44 seconds for cosine, 0.57 for uncertainty and 0.69 for greedy. The latter figures exclude common preparation. File loading, software setup and human investigation are outside those loops. Adding two real audits at cost $c$ each adds $2c$ per bag. Our simulated oracle is an ID comparison with no failures. Enumeration scales poorly beyond small bags. Precommitting to retain reliable identifiers would remove the need to reconstruct provenance here.

The statistical results concern homogeneous binary signals, single membership and bounded multiplicities. Continuous scores can contain more information. Drift in detection rates, missing archives, correlated errors, multiple observations in one document and dependence across distinct sources each require additional assumptions. We make no claim of a general improvement to agent accuracy.

#pg[16.  Relationship to earlier work]
Klusowski and Wu [1] analyze component estimation under vertex sampling. Their example and correction explain the starting point of this paper. Chen, Shrivastava and Steorts [2] already verify candidate links for unique-entity estimation. Their LSHE variance analysis assumes preservation of larger components. Mathew et al. [13] compare practical entity estimators. Our lower bound ranges over all strategies estimating one count after seeing every noisy pair. Mazumdar and Saha [6] study similar access for full clustering, where their lower bound allows the number of clusters to be given. Huleihel [7] queries the observed graph itself. Those lower bounds do not address our combination of observation model and target.

The unbiased motif construction follows Chang, Kolaczyk and Yao [3]. Guo et al. [9] analyze triangle estimation in a noisy adjacency model. Our use of small cross-edge variances, bounded block extensions and simultaneous shifts in Section 4 is tailored to linear-size counts. We make no claim to invent inverse-probability weighting, the signed wedge, or expected-loss query selection.

For the unknown-background passive obstruction, Addario-Berry et al. [4, Theorem 3.1] already cover $alpha<1/2$ by comparing a planted perfect matching to all singletons at matched density and applying the channel of Section 7. At equality Wee and Mao [5, Assumption 2.9 and Theorem 2.12] give nonvanishing optimal testing error for a small fixed matching activity coefficient (at most $1/60$ in their parametrization). Their random matching has linear concentrated size, also immediate from our conditioned Poisson description with $2y/x^2$ equal to that coefficient. Their null can likewise be realized by singletons. These reductions use a sufficiently wide interval, for instance fixed distinct positive multiples of the reference rate. A convergent density coefficient can be selected on a subsequence. We do not claim these passive obstructions as new.

The main additional steps here are mixed packing overlap at a common background, a local perturbation bound valid after arbitrary exact answers, and its use with a cost charged per queried pair. The low-activity recursion is related to hypergraph matching correlation decay [8]. The dependent-miss example separates joint calibration from known one-edge rates. Related work on repeated evidence [14,15] motivates the distinction between counting and belief.

== Verification status
The accompanying Lean proofs derive the finite packing recursion from sums, the odds bound, adaptive testing inequality, batch accounting and integration against a common submeasure. Other files check selected moment inequalities, calibration identities and the real-valued center correction. Random graph concentration, the embedding counts feeding the two recurrences in Section 6, statistical reductions, asymptotic claims and experiments require separate review. This manuscript and its code were developed with OpenAI Codex. The results have not undergone external peer review.


#pg[Appendix A.  Very small failure probabilities]
Here $a=1$. Take $t=log(1/delta)$, $R=n^2 beta_n$, and assume $s=t/R$ exceeds a sufficiently large constant. Fix a small constant $kappa>0$ to be chosen below. This appendix distinguishes a pathwise cap from a worst-case expectation.

== Hard upper bound
The number of false alarms is stochastically bounded by a binomial with mean at most $C R$. For $u>=C R$ its upper tail is at most $(e C R/u)^u$. For $u=C' t/log(e+s)$ and large $s$,
$ log(u/(e C R))=log(s)-log log(e+s)+log(C'/(e C)) >= log(e+s)/2. $
Thus $C'>=2$ suffices for sufficiently large $s$. Preflight the number of alarms, budgeting also for $n(B-1)/2$ true ones. A cap of $binom(n,2)$ is always enough. This proves the upper bound, including saturation. The constant range of $s$ follows from Section 11.

== Hard lower bound
Fix the observer, tuned to a background $b$ in the specified interval. Use the same prior on pairs as in Section 10 and analyze the observer under an auxiliary background
$ p'=kappa min(1,t/(n^2 log(e+s))) . $
Choose $s$ large enough, after fixing $kappa$, so that $p'>=b$. The observer still receives its original parameter. A hard cap holds on all these paths because conditional graph supports coincide. Section 10 only used concentration of the degree and edge counts and the two posterior weight bounds. Its argument for perfect sensitivity applies uniformly with $D=n p'$ between $n b$ and $n$, and with $w=theta/D$. We can keep the event that the original observation has at most $C_1 n^2 p'$ alarms, for an absolute $C_1$, as part of the good transcripts. Hence for budget below $c_1 n^2 p'$, failure jointly with this event has probability at least $c_4 exp(-C_3 n epsilon^2)$ in the auxiliary experiment.

For each fixed truth and graph on this event the original likelihood divided by the auxiliary likelihood is at least
$ (b/p')^(C_1 n^2 p') >= exp(-2 C_1 kappa t), $
since $log(p'/b)<=2 log(e+s)$ for large $s$. Zeros only increase the ratio. The audit answers are deterministic given truth and the policy uses the same seed law. Take $2 C_1 kappa<=1/4$. As $t>=R$ grows faster than $n$, the transferred error exceeds $exp(-t)$ even for any sufficiently small constant tolerance. This supplies the missing lower bound in Theorem 3. In contrast, the expected cost of verifying all alarms is $O(R)$ even at zero error. #h(1fr) □

#pg[Appendix B.  Uncertain sensitivity]
Keep independence but let sensitivity lie in a separate interval $I_n subset.eq [a_0,1-a_0]$, $a_0>0$, of width $A_n$. This restriction keeps the constant in the following uniform statement away from degeneracy at perfect sensitivity.

#call[*Proposition 8.* Under the precision and confidence restrictions of Theorem 2, if $A_n>=C_1 epsilon$ then the cost is $Theta(n epsilon^(-2) log(1/delta))$ under either convention, even for known $b$. For consistency, add to Theorem 1 the requirement that $m_n/n -> infinity$ along every subsequence where $A_n$ stays bounded below by a positive constant.]

*Proof.* Use only pairs in the Poisson construction, with $y=rho$ or $rho+s$, $s=6epsilon$, and fixed small $rho$. Let $a_1$ be the upper endpoint. For the second world choose $a_2$ solving
$ (rho+s)(a_2-b)=rho(a_1-b). $
This is allowed under the stated width. Before adding independent background, retain true pairs with probabilities $c_i=(a_i-b)/(1-b)$. Even reveal these retained pairs. In either experiment the preconditioning visible count is Poisson with the same mean $n rho c_1$. For each integer within $sqrt(n)$ of this mean, let the hidden pair count vary within $sqrt(n)$ of its own mean. The singleton count is then forced within $O(sqrt(n))$ of its mean. Each of the three point masses is $Omega(n^(-1/2))$. Summing over hidden counts and conditioning on the total gives $Omega(n^(-1/2))$ probability per visible count in both laws. Labellings are uniform. Common mass is bounded below.

The remaining sites are pairs of unmatched vertices with activity $2 y (1-c_i)/(n(1-2y)^2)$. Their incident sums are small, log changes are $O_(rho) (epsilon)$ and each query costs $O(1/n)$ in the cap accounting. Sections 8 and 9 prove the lower bound. Full center scans give the upper bound.

For sufficiency when $A_n -> 0$, replacing $a$ by the midpoint changes bounded center weights uniformly by $O(A_n)$. Each passive normalized motif or wedge gets a multiplicative factor $1+O(A_n)$ by homogeneity, on the high-probability event that the empirical background stays below $a_0/2$. The consistency proofs therefore survive. For oscillating widths choose full center scans when $n/m_n < A_n$ and otherwise use the original rule. Along full scans $n/m_n$ must tend to zero, and along the other branch $A_n$ must vanish, by the stated subsequence requirement. Necessity follows by fixing one sensitivity for Theorem 1 and applying the two-world bound on wide subsequences. □

*Cap two.* When all blocks have size at most two and sensitivity is known, the known-background edge count suffices for every $alpha>0$. With unknown background set $t_3=0$ in Section 5. The matching row of Sections 7 to 9, valid also for $alpha<=1/3$ when the interval permits it, then gives the $1/2$ threshold throughout the wide-interval case.

#pg[References]
#set text(size:11.5pt)
#set block(spacing:10pt)
#let entry(n,names,title,url,wherefrom)=grid(columns:(22pt,1fr),[#text(fill:teal)[#n.]],[#names. #link(url,text(fill:teal)[#title]). #wherefrom.])
#entry(1,[J. M. Klusowski and Y. Wu],[Estimating the number of connected components in a graph via subgraph sampling],"https://doi.org/10.3150/19-BEJ1147",[Bernoulli 26, 2020])
#entry(2,[B. Chen, A. Shrivastava and R. C. Steorts],[Unique entity estimation with application to the Syrian conflict],"https://arxiv.org/abs/1710.02690",[Annals of Applied Statistics, 2018])
#entry(3,[J. Chang, E. D. Kolaczyk and Q. Yao],[Estimation of subgraph density in noisy networks],"https://arxiv.org/abs/1803.02488",[Journal of the American Statistical Association, DOI 10.1080/01621459.2020.1778482])
#entry(4,[L. Addario-Berry, O. Angel, G. Lugosi, M. Z. Rácz and T. Schramm],[The statistical threshold for planted matchings and spanning trees],"https://arxiv.org/abs/2602.07669",[arXiv 2602.07669])
#entry(5,[T. L. H. Wee and C. Mao],[Cluster expansion of the log-likelihood ratio: Optimal detection of planted matchings],"https://arxiv.org/abs/2512.14567",[arXiv 2512.14567])
#entry(6,[A. Mazumdar and B. Saha],[Query complexity of clustering with side information],"https://arxiv.org/abs/1706.07719",[NeurIPS, 2017])
#entry(7,[W. Huleihel],[Fundamental limits of query-based subgraph detection],"https://arxiv.org/abs/2607.17118",[arXiv 2607.17118])
#entry(8,[R. Song, Y. Yin and J. Zhao],[Counting hypergraph matchings up to uniqueness threshold],"https://doi.org/10.4230/LIPIcs.APPROX-RANDOM.2016.46",[APPROX/RANDOM, 2016])
#entry(9,[J. Guo, Y. Zhou, C. Li, G. Luo and Y. Hu],[Locally private subgraph counting via noisy adjacency matrix and differential privacy on randomized data],"https://arxiv.org/abs/2507.06508",[arXiv 2507.06508])
#entry(10,[A. Kapoor, E. Horvitz and S. Basu],[Selective supervision: Guiding supervised learning with decision-theoretic active learning],"https://www.microsoft.com/en-us/research/wp-content/uploads/2016/11/selective_supervision_IJCAI-07.pdf",[IJCAI, 2007])
#entry(11,[D. Wadden et al.],[Fact or fiction: Verifying scientific claims],"https://aclanthology.org/2020.emnlp-main.609/",[EMNLP, 2020. SciFact annotations and Semantic Scholar S2ORC corpus])
#entry(12,[M. Hodosh, P. Young and J. Hockenmaier],[Framing image description as a ranking task: Data, models and evaluation metrics],"https://hockenmaier.cs.illinois.edu/Framing_Image_Description/KCCA.html",[JAIR, 2013. Flickr8k captions])
#entry(13,[J. G. Mathew et al.],[Evaluating methods for efficient entity count estimation],"https://www.vldb.org/pvldb/vol18/p2589-mathew.pdf",[PVLDB 18, 2025])
#entry(14,[R. Zhou et al.],[Evidence laundering: Deep research agents mistake correlated sources for independent evidence],"https://aclanthology.org/2026.emnlp-main.509/",[EMNLP, 2026])
#entry(15,[M. Bara],[Epistemic Sybil resistance: Multiplying AI agents without multiplying evidence],"https://arxiv.org/abs/2609.01873",[arXiv 2609.01873])
