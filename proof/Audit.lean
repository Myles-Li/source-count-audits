import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.GCongr

/- Low-activity packing posteriors and adaptive testing. All numbers are real.
   A site is an entire candidate pair or triple. N lists conflicts other
   than the site itself. No assumption on which remaining site is tested. -/
open Real Finset
noncomputable section
namespace SourceAudit
variable {ι : Type} [DecidableEq ι]

lemma log_step {x y : ℝ} (hx : 0 < x) (hy : 0 < y) :
    x * (log y - log x) ≤ y - x := by
  have h := log_le_sub_one_of_pos (div_pos hy hx)
  rw [log_div hy.ne' hx.ne'] at h
  have k := mul_le_mul_of_nonneg_left h hx.le
  rw [mul_sub x (y/x), mul_div_cancel₀ _ hx.ne'] at k
  linarith

lemma small_log {x y w d : ℝ} (hx : 0 < x) (hy : 0 < y)
    (ux : x ≤ w) (uy : y ≤ w) (hd : 0 ≤ d) (h : |log x - log y| ≤ d) :
    |log (1+x) - log (1+y)| ≤ w*d := by
  have u := log_step (show 0 < 1+x by linarith) (show 0 < 1+y by linarith)
  have v := log_step (show 0 < 1+y by linarith) (show 0 < 1+x by linarith)
  have a := mul_le_mul_of_nonneg_left (abs_le.mp h).2 hx.le
  have b := mul_le_mul_of_nonneg_left (abs_le.mp h).1 hy.le
  have wx := mul_le_mul_of_nonneg_right ux hd
  have wy := mul_le_mul_of_nonneg_right uy hd
  have hw := mul_nonneg (hx.le.trans ux) hd
  apply abs_le.mpr
  constructor
  · by_contra! bad
    nlinarith [log_step hy hx, mul_nonneg hx.le
      (show 0 ≤ log (1+y) - log (1+x) by linarith)]
  · by_contra! bad
    nlinarith [log_step hx hy, mul_nonneg hy.le
      (show 0 ≤ log (1+x) - log (1+y) by linarith)]

lemma telescope (f c : Finset ι → ℝ) (S : Finset ι)
    (localStep : ∀ T ⊆ S, ∀ i ∈ T, |f T - f (T.erase i)| ≤ c T - c (T.erase i)) :
    ∀ U ⊆ S, |f S - f U| ≤ c S - c U := by
  induction S using Finset.strongInductionOn with
  | _ S ih =>
    intro U hu
    by_cases e : U = S
    · simp [e]
    obtain ⟨i, hi, hni⟩ := (ssubset_iff_of_subset hu).mp (hu.ssubset_of_ne e)
    have sub : U ⊆ S.erase i := fun j hj =>
      mem_erase.mpr ⟨by rintro rfl; contradiction, hu hj⟩
    have t := ih _ (erase_ssubset hi) (fun T ht => localStep T (ht.trans (erase_subset _ _))) U sub
    linarith [abs_sub_le (f S) (f (S.erase i)) (f U), localStep S (by rfl) i hi]

structure Gas (N : ι → Finset ι) where
  z : ι → ℝ
  Z : Finset ι → ℝ
  pos : ∀ i, 0 < z i
  nz : ∀ S, 0 < Z S
  split : ∀ S i, i ∈ S → Z S = Z (S.erase i) + z i * Z (S.erase i \ N i)

variable {N : ι → Finset ι} (P Q : Gas N)
def Gas.odds (P : Gas N) (S : Finset ι) (i : ι) :=
  P.z i * P.Z (S.erase i \ N i) / P.Z (S.erase i)

lemma Gas.mono (P : Gas N) {U S : Finset ι} (h : U ⊆ S) : P.Z U ≤ P.Z S := by
  have t := telescope (fun _ => 0) P.Z S (by
    intro T _ i hi
    rw [P.split T i hi]
    simp only [sub_zero, abs_zero]
    linarith [mul_pos (P.pos i) (P.nz (T.erase i \ N i))]) U h
  simpa using t

lemma Gas.odds_bound (P : Gas N) (S : Finset ι) (i : ι) :
    0 < P.odds S i ∧ P.odds S i ≤ P.z i := by
  unfold Gas.odds
  exact ⟨div_pos (mul_pos (P.pos i) (P.nz _)) (P.nz _),
    (div_le_iff₀ (P.nz _)).mpr (mul_le_mul_of_nonneg_left (P.mono sdiff_subset) (P.pos i).le)⟩

lemma Gas.step (P : Gas N) (S : Finset ι) (i : ι) (hi : i ∈ S) :
    log (P.Z S) - log (P.Z (S.erase i)) = log (1 + P.odds S i) := by
  rw [← log_div (P.nz _).ne' (P.nz _).ne', P.split S i hi, add_div, div_self (P.nz _).ne']
  rfl

structure Close (P Q : Gas N) (w : ι → ℝ) (d : ℝ) : Prop where
  left : ∀ i, P.z i ≤ w i
  right : ∀ i, Q.z i ≤ w i
  dist : ∀ i, |log (P.z i) - log (Q.z i)| ≤ d
  sparse : ∀ i, ∑ j ∈ N i, w j ≤ 1/2
  nn : 0 ≤ d

variable {w : ι → ℝ} {d : ℝ}
def diff (S : Finset ι) := log (P.Z S) - log (Q.Z S)

theorem stable (h : Close P Q w d) (S : Finset ι) :
    ∀ i ∈ S, |log (P.odds S i) - log (Q.odds S i)| ≤ 2*d := by
  induction S using Finset.strongInductionOn with
  | _ S ih =>
    intro i hi
    let T := S.erase i
    have ht : T ⊂ S := erase_ssubset hi
    have a := telescope (diff P Q) (fun U => (∑ j ∈ U, w j)*(2*d)) T (by
      intro U hu j hj
      have k := ih U (Finset.ssubset_of_subset_of_ssubset hu ht) j hj
      have p := P.odds_bound U j
      have q := Q.odds_bound U j
      have b := small_log p.1 q.1 (p.2.trans (h.left j)) (q.2.trans (h.right j))
        (by linarith [h.nn]) k
      rw [← P.step U j hj, ← Q.step U j hj] at b
      unfold diff
      rw [← sub_mul, show ∑ k ∈ U, w k - ∑ k ∈ U.erase j, w k = w j by
        linarith [add_sum_erase U w hj]]
      convert b using 2
      ring) (T \ N i) sdiff_subset
    have s : T \ (T \ N i) ⊆ N i := by
      intro j hj
      obtain ⟨h1,h2⟩ := mem_sdiff.mp hj
      exact by_contra fun hh => h2 (mem_sdiff.mpr ⟨h1,hh⟩)
    have b := (sum_le_sum_of_subset_of_nonneg s
      (fun j _ _ => (P.pos j).le.trans (h.left j))).trans (h.sparse i)
    have c := sum_sdiff (f := w) (show T \ N i ⊆ T from sdiff_subset)
    have e : |diff P Q T - diff P Q (T \ N i)| ≤ d := by
      apply a.trans
      rw [← sub_mul]
      nlinarith [h.nn]
    change |log (P.z i * P.Z (T \ N i) / P.Z T) - log (Q.z i * Q.Z (T \ N i) / Q.Z T)| ≤ _
    rw [log_div (mul_pos (P.pos _) (P.nz _)).ne' (P.nz _).ne',
        log_div (mul_pos (Q.pos _) (Q.nz _)).ne' (Q.nz _).ne',
        log_mul (P.pos _).ne' (P.nz _).ne', log_mul (Q.pos _).ne' (Q.nz _).ne']
    unfold diff at e
    obtain ⟨e1,e2⟩ := abs_le.mp e
    obtain ⟨t1,t2⟩ := abs_le.mp (h.dist i)
    apply abs_le.mpr
    constructor <;> linarith

def hit (x : ℝ) := x / (1+x)
lemma hit_ok {x : ℝ} (h : 0 < x) : 0 < hit x ∧ hit x < 1 :=
  ⟨div_pos h (by linarith), (div_lt_iff₀ (by linarith : 0 < 1+x)).mpr (by linarith)⟩

def kl (p q : ℝ) :=
  p*(log p - log q) + (1-p)*(log (1-p) - log (1-q))

lemma log_odds {x : ℝ} (h : 0 < x) : log (hit x) - log (1-hit x) = log x := by
  rw [← log_div (hit_ok h).1.ne'
    (sub_pos.mpr (hit_ok h).2).ne']
  congr 1
  unfold hit
  have : 0 < 1+x := by linarith
  field_simp
  ring

lemma hit_lip {x y c : ℝ} (hx : 0 < x) (hy : 0 < y)
    (h : x-y ≤ c) (hc : 0 ≤ c) : hit x - hit y ≤ c := by
  unfold hit
  have h1 : 0 < 1+x := by linarith
  have h2 : 0 < 1+y := by linarith
  field_simp
  nlinarith [mul_nonneg hc hx.le, mul_nonneg hc hy.le, mul_nonneg hc (mul_pos hx hy).le]

lemma kl_bound {x y c : ℝ} (hx : 0 < x) (hy : 0 < y)
    (ux : x ≤ c) (uy : y ≤ c) (hd : 0 ≤ d)
    (h : |log x - log y| ≤ 2*d) : kl (hit x) (hit y) ≤ 4*d^2*c := by
  have p := hit_ok hx
  have q := hit_ok hy
  have hd' : 0 ≤ 2*d := by linarith
  have hc := mul_nonneg (hx.le.trans ux) hd'
  have a : |hit x - hit y| ≤ c*(2*d) := by
    obtain ⟨l,r⟩ := abs_le.mp h
    apply abs_sub_le_iff.mpr
    constructor
    · apply hit_lip hx hy _ hc
      nlinarith [log_step hx hy, mul_le_mul_of_nonneg_right ux hd',
        mul_le_mul_of_nonneg_left r hx.le]
    · apply hit_lip hy hx _ hc
      nlinarith [log_step hy hx, mul_le_mul_of_nonneg_right uy hd',
        mul_le_mul_of_nonneg_left l hy.le]
  have b : 0 ≤ kl (hit y) (hit x) := by
    unfold kl
    linarith [log_step q.1 p.1, log_step (sub_pos.mpr q.2) (sub_pos.mpr p.2)]
  have e : kl (hit x) (hit y) + kl (hit y) (hit x) =
      (hit x-hit y)*(log x-log y) := by
    rw [← log_odds hx, ← log_odds hy]
    unfold kl
    ring
  have g := mul_le_mul a h (abs_nonneg _) hc
  rw [← abs_mul, ← e] at g
  linarith [le_abs_self (kl (hit x) (hit y) + kl (hit y) (hit x))]

lemma combine {p q A B : ℝ} (hp : 0 < p) (hp' : p < 1) (hq : 0 < q)
    (hq' : q < 1) (ha : 0 < A) (hb : 0 < B) :
    p*log A + (1-p)*log B ≤ log (q*A+(1-q)*B) + kl p q := by
  let C := q*A+(1-q)*B
  have hc : 0 < C := add_pos (mul_pos hq ha) (mul_pos (sub_pos.mpr hq') hb)
  have aux : ∀ (r s t : ℝ), 0 < r → 0 < s → 0 < t →
      r*(log s + log t - log C - log r) ≤ s*t/C-r := by
    intro r s t hr hs ht
    have u := log_step hr (div_pos (mul_pos hs ht) hc)
    rwa [log_div (mul_pos hs ht).ne' hc.ne', log_mul hs.ne' ht.ne'] at u
  have h := add_le_add (aux p q A hp hq ha)
    (aux (1-p) (1-q) B (sub_pos.mpr hp') (sub_pos.mpr hq') hb)
  have e : q*A/C + (1-q)*B/C = 1 := by rw [← add_div]; exact div_self hc.ne'
  change _ ≤ log C + _
  unfold kl
  linarith


/-- cost is expected total cap under P. A whole pair question is implemented
by testing its candidate blocks in sequence up to the first hit. -/
inductive Test (P Q : Gas N) (w : ι → ℝ) : Finset ι → ℝ → ℝ → ℝ → Prop where
  | stop (S) (a : ℝ) (ha : 0 ≤ a) (ha' : a ≤ 1) : Test P Q w S a a 0
  | ask {S : Finset ι} {i : ι} (hi : i ∈ S) {u v c a b t : ℝ}
     (yes : Test P Q w (S.erase i \ N i) u v c)
     (no : Test P Q w (S.erase i) a b t) :
     Test P Q w S
       (hit (P.odds S i)*u + (1-hit (P.odds S i))*a)
       (hit (Q.odds S i)*v + (1-hit (Q.odds S i))*b)
       (w i + hit (P.odds S i)*c + (1-hit (P.odds S i))*t)

theorem adaptive (h : Close P Q w d) {S : Finset ι} {u v c : ℝ}
    (T : Test P Q w S u v c) (s : ℝ) (hs : 1 ≤ s) :
    0 < 1+(s-1)*v ∧ u*log s ≤ log (1+(s-1)*v) + 4*d^2*c := by
  induction T with
  | stop S a ha ha' =>
    have sa : 0 < 1+(s-1)*a := by nlinarith
    refine ⟨sa, ?_⟩
    have u := log_step sa (show 0 < s by linarith)
    have v := log_step sa (show (0:ℝ) < 1 by norm_num)
    rw [log_one] at v
    have t := add_le_add (mul_le_mul_of_nonneg_left u ha)
      (mul_le_mul_of_nonneg_left v (sub_nonneg.mpr ha'))
    apply le_of_mul_le_mul_left _ sa
    linarith
  | @ask S i hi u v c a b t _ _ iy ino =>
    let p := hit (P.odds S i)
    let q := hit (Q.odds S i)
    have xp := P.odds_bound S i
    have xq := Q.odds_bound S i
    have hp := hit_ok xp.1
    have hq := hit_ok xq.1
    have L := kl_bound xp.1 xq.1 (xp.2.trans (h.left i)) (xq.2.trans (h.right i))
      h.nn (stable P Q h S i hi)
    have C := combine hp.1 hp.2 hq.1 hq.2 iy.1 ino.1
    have e : 1+(s-1)*(q*v+(1-q)*b) =
        q*(1+(s-1)*v)+(1-q)*(1+(s-1)*b) := by ring
    rw [e]
    refine ⟨add_pos (mul_pos hq.1 iy.1) (mul_pos (sub_pos.mpr hq.2) ino.1), ?_⟩
    dsimp [q]
    linarith [mul_le_mul_of_nonneg_left iy.2 hp.1.le,
      mul_le_mul_of_nonneg_left ino.2 (sub_nonneg.mpr hp.2.le)]

theorem lower (h : Close P Q w d) {S : Finset ι} {u v c r : ℝ}
    (T : Test P Q w S u v c) (hr : 0 < r) (hr' : r ≤ 1/2)
    (errP : 1-u ≤ r) (errQ : v ≤ r) :
    (log (1/r))/2 - log 2 ≤ 4*d^2*c := by
  have g : 1 ≤ 1/r := (le_div_iff₀ hr).mpr (by linarith)
  obtain ⟨pos,t⟩ := adaptive P Q h T (1/r) g
  have e : 1+(1/r-1)*v ≤ 2 := by
    have aux : 1/r*r = 1 := div_mul_cancel₀ _ hr.ne'
    nlinarith [mul_le_mul_of_nonneg_left errQ (sub_nonneg.mpr g)]
  linarith [log_le_log pos e, mul_le_mul_of_nonneg_right
    (show 1/2 ≤ u by linarith) (log_nonneg g)]

#print axioms stable
#print axioms kl_bound
#print axioms adaptive
#print axioms lower
-- Concrete partition functions of finite conflict graphs.
def allowed (N : ι → Finset ι) (S : Finset ι) := by
  classical
  exact S.powerset.filter (fun A => ∀ i ∈ A, ∀ j ∈ A, j ∉ N i)

omit [DecidableEq ι] in
lemma mem_allowed {A S : Finset ι} : A ∈ allowed N S ↔
    A ⊆ S ∧ ∀ i ∈ A, ∀ j ∈ A, j ∉ N i := by
  classical
  simp only [allowed, mem_filter, mem_powerset]

def packing (N : ι → Finset ι) (symm : ∀ i j, i ∈ N j → j ∈ N i)
    (irr : ∀ i, i ∉ N i) (z : ι → ℝ) (pos : ∀ i, 0 < z i) : Gas N where
  z := z
  pos := pos
  Z := fun S => ∑ A ∈ allowed N S, ∏ i ∈ A, z i
  nz S := by
    apply sum_pos' (fun A _ => (prod_pos (fun i _ => pos i)).le)
    exact ⟨∅, mem_allowed.mpr (by simp), by simp⟩
  split S i hi := by
    classical
    have e : (allowed N S).filter (fun A => i ∉ A) = allowed N (S.erase i) := by
      ext A
      simp only [mem_filter, mem_allowed]
      constructor
      · rintro ⟨⟨hs,ha⟩,hn⟩
        exact ⟨fun j hj => mem_erase.mpr ⟨by rintro rfl; contradiction, hs hj⟩, ha⟩
      · rintro ⟨hs, ha⟩
        exact ⟨⟨hs.trans (erase_subset _ _), ha⟩,fun h => notMem_erase _ _ (hs h)⟩
    rw [← sum_filter_add_sum_filter_not (allowed N S) (fun A => i ∈ A),
      e, add_comm, mul_sum]
    congr 1
    symm
    refine sum_bij (fun A _ => insert i A) ?_ ?_ ?_ ?_
    · intro A hA
      obtain ⟨hs, ha⟩ := mem_allowed.mp hA
      refine mem_filter.mpr ⟨mem_allowed.mpr ⟨?_,?_⟩, mem_insert_self _ _⟩
      · exact insert_subset hi ((hs.trans sdiff_subset).trans (erase_subset _ _))
      · intro j hj k hk
        rcases mem_insert.mp hj with rfl|hjA <;> rcases mem_insert.mp hk with rfl|hkA
        · exact irr _
        · exact (mem_sdiff.mp (hs hkA)).2
        · exact fun h => (mem_sdiff.mp (hs hjA)).2 (symm _ _ h)
        · exact ha j hjA k hkA
    · intro A hA B hB h
      have ax : i ∉ A := fun g => notMem_erase _ _ (mem_sdiff.mp ((mem_allowed.mp hA).1 g)).1
      have bx : i ∉ B := fun g => notMem_erase _ _ (mem_sdiff.mp ((mem_allowed.mp hB).1 g)).1
      simpa [erase_insert ax, erase_insert bx] using congrArg (fun U : Finset ι => U.erase i) h
    · intro B hB
      obtain ⟨hb,hbi⟩ := mem_filter.mp hB
      obtain ⟨hs,ha⟩ := mem_allowed.mp hb
      refine ⟨B.erase i, mem_allowed.mpr ⟨?_,?_⟩, insert_erase hbi⟩
      · intro j hj
        obtain ⟨hne,hj'⟩ := mem_erase.mp hj
        exact mem_sdiff.mpr ⟨mem_erase.mpr ⟨hne,hs hj'⟩,ha i hbi j hj'⟩
      · exact fun j hj k hk => ha j (mem_of_mem_erase hj) k (mem_of_mem_erase hk)
    · intro A hA
      exact (prod_insert (fun g => notMem_erase _ _ (mem_sdiff.mp ((mem_allowed.mp hA).1 g)).1)).symm

#print axioms packing
/-- A paid pair can open a batch with credit W. On a miss the unused
credit is available for the rest of that batch. A hit closes the batch.
The last real index is the expected number of paid batches under P. -/
inductive Batch (P Q : Gas N) (w : ι → ℝ) (W : ℝ) :
    Finset ι → ℝ → ℝ → ℝ → ℝ → Prop where
  | stop (S r a) (hr : 0 ≤ r) (ha : 0 ≤ a) (ha' : a ≤ 1) : Batch P Q w W S r a a 0
  | pay {S r u v m} (hr : 0 ≤ r) (inner : Batch P Q w W S W u v m) :
      Batch P Q w W S r u v (1+m)
  | step {S : Finset ι} {i : ι} (hi : i ∈ S) {r u v c a b t : ℝ}
      (yes : Batch P Q w W (S.erase i \ N i) 0 u v c)
      (no : Batch P Q w W (S.erase i) (r-w i) a b t) :
      Batch P Q w W S r
        (hit (P.odds S i)*u + (1-hit (P.odds S i))*a)
        (hit (Q.odds S i)*v + (1-hit (Q.odds S i))*b)
        (hit (P.odds S i)*c + (1-hit (P.odds S i))*t)

variable {W : ℝ}
theorem charge (h : Close P Q w d) {S : Finset ι} {u v r m : ℝ}
    (T : Batch P Q w W S r u v m) :
    0 ≤ r ∧ ∃ c, Test P Q w S u v c ∧ c ≤ r+W*m := by
  induction T with
  | stop S r a hr ha hb => exact ⟨hr,0,.stop _ _ ha hb,by simpa⟩
  | pay hr _ ih =>
    obtain ⟨_,c,t,b⟩ := ih
    exact ⟨hr,c,t,by linarith⟩
  | @step S i hi r u v c a b t _ _ iy ino =>
    obtain ⟨_,y,ty,byes⟩ := iy
    obtain ⟨hn,n,tn,bno⟩ := ino
    have p := hit_ok (P.odds_bound S i).1
    refine ⟨by linarith [P.pos i,h.left i],_,.ask hi ty tn,?_⟩
    linarith [mul_le_mul_of_nonneg_left byes p.1.le,
      mul_le_mul_of_nonneg_left bno (sub_nonneg.mpr p.2.le),mul_nonneg p.1.le hn]

theorem batch_lower (h : Close P Q w d) {S : Finset ι} {u v m r : ℝ}
    (T : Batch P Q w W S 0 u v m) (hr : 0 < r) (hr' : r ≤ 1/2)
    (errP : 1-u ≤ r) (errQ : v ≤ r) :
    log (1/r)/2 - log 2 ≤ 4*d^2*(W*m) := by
  obtain ⟨_,c,t,b⟩ := charge P Q h T
  rw [zero_add] at b
  exact (lower P Q h t hr hr' errP errQ).trans (mul_le_mul_of_nonneg_left b (by positivity))

#print axioms batch_lower
-- Averaging on an arbitrary common submeasure of initial observations.
lemma point_bound (h : Close P Q w d) {S : Finset ι} {u v m : ℝ}
    (T : Batch P Q w W S 0 u v m) {s : ℝ} (hs : 1 ≤ s) :
    u*log s ≤ (s-1)*v + 4*d^2*W*m := by
  obtain ⟨_,c,t,b⟩ := charge P Q h T
  rw [zero_add] at b
  obtain ⟨a,g⟩ := adaptive P Q h t s hs
  linarith [log_le_sub_one_of_pos a, mul_le_mul_of_nonneg_left b (by positivity : 0 ≤ 4*d^2)]

theorem common {G : Type} (graphs : Finset G) (mass u v m : G → ℝ)
    (M : G → Gas N) (R : G → Gas N) (cap : G → ι → ℝ) (sites : G → Finset ι)
    (hc : ∀ g ∈ graphs, Close (M g) (R g) (cap g) d)
    (ht : ∀ g ∈ graphs, Batch (M g) (R g) (cap g) W (sites g) 0 (u g) (v g) (m g))
    (nonneg : ∀ g ∈ graphs, 0 ≤ mass g) (hw : 0 ≤ W)
    {r budget : ℝ} (hr : 0 < r) (hs : r ≤ 1/4)
    (overlap : 1/2 ≤ ∑ g ∈ graphs, mass g)
    (errP : ∑ g ∈ graphs, mass g*(1-u g) ≤ r)
    (errQ : ∑ g ∈ graphs, mass g*v g ≤ r)
    (cost : ∑ g ∈ graphs, mass g*m g ≤ budget) :
    log (1/r)/4 - 1 ≤ 4*d^2*W*budget := by
  have s : 1 ≤ 1/r := (le_div_iff₀ hr).mpr (by linarith)
  have t : (∑ g ∈ graphs, mass g*u g)*log (1/r) ≤
       (1/r-1)*(∑ g ∈ graphs, mass g*v g) + 4*d^2*W*(∑ g ∈ graphs, mass g*m g) := by
    rw [sum_mul, mul_sum, mul_sum, ← sum_add_distrib]
    apply sum_le_sum
    intro g hg
    linarith [mul_le_mul_of_nonneg_left (point_bound _ _ (hc g hg) (ht g hg) s) (nonneg g hg)]
  simp only [mul_sub, mul_one, sum_sub_distrib] at errP
  have j : 1/4 ≤ ∑ g ∈ graphs, mass g*u g := by linarith
  linarith [mul_le_mul_of_nonneg_right j (log_nonneg s),
    mul_le_mul_of_nonneg_left errQ (sub_nonneg.mpr s),div_mul_cancel₀ (1:ℝ) hr.ne',
    mul_le_mul_of_nonneg_left cost (show 0 ≤ 4*d^2*W by positivity)]

#print axioms common
end SourceAudit

