import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.GCongr

open Real
namespace SourceMoments
-- The fractional depletion of a reservoir of components is x.
-- The three fractional losses of available vertices are y,z,w.
theorem reservoir {x y z w : ℝ} (hx : x ≤ 1)
    (hy : 0 ≤ y) (hz : 0 ≤ z) (hw : 0 ≤ w) (h : y+z+w ≤ x) :
    (1-x)^2 ≤ (1-y)*(1-z)*(1-w) := by
  have t : 0 ≤ x := by linarith
  have u : (1-y-z) ≤ (1-y)*(1-z) := by nlinarith
  have m := mul_le_mul_of_nonneg_right u (show 0 ≤ 1-w by linarith)
  nlinarith [mul_nonneg (add_nonneg hy hz) hw]

theorem ratio (r l : ℝ) :
    (1+l*(1-r)^2)*(1+l*r^2) = (1-l*r*(1-r))^2+l := by ring

-- Cancellation of the leading exponential from isolated edges.
theorem cancellation {r l M : ℝ} (hr : 0 ≤ r) (hr' : r ≤ 1/2)
    (hl : 0 ≤ l) (hM : 0 ≤ M) (small : l*r ≤ 1/2) :
    2*M*r*log (1-l*r*(1-r)) + (M-2*M*r)*log (1+l*r^2)
      + M*r^2*(l/(1-l*r*(1-r))^2) ≤ 8*M*r^3*l^2 := by
  let A := 1-l*r*(1-r)
  have a : 1/2 ≤ A := by unfold A; nlinarith [mul_nonneg (mul_nonneg hl hr) hr]
  have b : A ≤ 1 := by unfold A; nlinarith [mul_nonneg (mul_nonneg hl hr) (show 0 ≤ 1-r by linarith)]
  have aa : 1/4 ≤ A^2 := by nlinarith
  have u : 1-A ≤ l*r := by unfold A; nlinarith [mul_nonneg (mul_nonneg hl hr) hr]
  have v : 1-A^2 ≤ 2*l*r := by nlinarith [sq_nonneg (1-A)]
  have diff : l/A^2 ≤ l+8*r*l^2 := by
    apply (div_le_iff₀ (by linarith : 0 < A^2)).mpr
    nlinarith [mul_le_mul_of_nonneg_left v hl,
      mul_le_mul_of_nonneg_left aa (show 0 ≤ r*l^2 by positivity)]
  have f := mul_le_mul_of_nonneg_left (log_le_sub_one_of_pos
    (show 0 < A by linarith)) (show 0 ≤ 2*M*r by positivity)
  have g := mul_le_mul_of_nonneg_left (log_le_sub_one_of_pos
    (show 0 < 1+l*r^2 by positivity)) (show 0 ≤ M-2*M*r by nlinarith)
  have q := mul_le_mul_of_nonneg_left diff (show 0 ≤ M*r^2 by positivity)
  unfold A at f q
  linarith

-- Ordered wedge count at empirical centering. E is unordered total edge
-- weight and H = n(n-1). W is the uncentered ordered sum.
theorem centered (W E n r : ℝ) (h : n*(n-1)*r = 2*E) :
    W-4*E*(n-2)*r+n*(n-1)*(n-2)*r^2 = W-n*(n-1)*(n-2)*r^2 := by
  linear_combination 2*(n-2)*r*h

-- Three nontrivial latent outcomes: hidden pair, hidden triple,
-- and a triple seen as just one pair. Independent thinning would impose
-- more than the shared one-edge marginal used here.
theorem same_visible (p t u c f g : ℝ) (h : (t+u)*g=t*f) :
    (p-3*u)*c+(t+u)*3*(c-g)=p*c+t*3*(c-f) ∧
    (1-2*(p-3*u)-3*(t+u)) + 2*(p-3*u)*(1-c) +
      (t+u)*(3*(1-g-3*(c-g))+3*(c-g)) =
      (1-2*p-3*t)+2*p*(1-c)+t*(3*(1-f-3*(c-f))+3*(c-f)) ∧
    (1-(p-3*u)-2*(t+u)) - (1-p-2*t)=u := by
  constructor
  · linarith
  constructor <;> linarith
#print axioms reservoir
#print axioms ratio
#print axioms cancellation
#print axioms centered
#print axioms same_visible
open Finset

lemma majorant {a b : ℝ} (f : ℕ → ℝ) (ha : 0 ≤ a) (hb : 0 ≤ b)
    (base : f 0 ≤ b) (step : ∀ i : ℕ, ((i:ℝ)+1)*f (i+1) ≤ a*f i) (m : ℕ) :
    ∑ i ∈ range m, f i ≤ b*exp a := by
  have k (i : ℕ) : f i ≤ b*(a^i/(i.factorial:ℝ)) := by
    induction i with
    | zero => simpa using base
    | succ i ih =>
      apply le_of_mul_le_mul_left _ (show (0:ℝ) < (i:ℝ)+1 by positivity)
      apply (step i).trans
      apply (mul_le_mul_of_nonneg_left ih ha).trans
      rw [Nat.factorial_succ, Nat.cast_mul, Nat.cast_add, Nat.cast_one, pow_succ]
      have h : (0:ℝ) < (i.factorial:ℝ) := by positivity
      apply le_of_eq
      field_simp
  have z := mul_le_mul_of_nonneg_left (sum_le_exp_of_nonneg ha m) hb
  rw [mul_sum] at z
  exact (sum_le_sum (fun i _ => k i)).trans z

/-- f j i is the contribution of j multi-edge and i single-edge components.
The two recurrence inequalities are inputs from the embedding count. -/
theorem mixed {r l M b : ℝ} (hr : 0 ≤ r) (hr' : r ≤ 1/2)
    (hl : 0 ≤ l) (hM : 0 ≤ M) (small : l*r ≤ 1/2) (hb : 0 ≤ b)
    (f : ℕ → ℕ → ℝ) (base : f 0 0 ≤ 1) (nn : ∀ j, 0 ≤ f j 0)
    (tri : ∀ j : ℕ, ((j:ℝ)+1)*f (j+1) 0 ≤ b*f j 0)
    (edge : ∀ j i : ℕ, ((i:ℝ)+1)*f j (i+1) ≤
        (M*r^2*(l/(1-l*r*(1-r))^2))*f j i)
    (m n : ℕ) (pos : 0 < ∑ j ∈ range n, ∑ i ∈ range m, f j i) :
    2*M*r*log (1-l*r*(1-r)) + (M-2*M*r)*log (1+l*r^2) +
      log (∑ j ∈ range n, ∑ i ∈ range m, f j i) ≤ 8*M*r^3*l^2+b := by
  let a := M*r^2*(l/(1-l*r*(1-r))^2)
  have ha : 0 ≤ a := by unfold a; positivity
  have col := majorant (fun j => f j 0) hb zero_le_one base tri n
  rw [one_mul] at col
  have row := sum_le_sum (s := range n) (fun j _ =>
    majorant (f j) ha (nn j) (le_refl _) (edge j) m)
  rw [← sum_mul] at row
  have u := row.trans (mul_le_mul_of_nonneg_right col (exp_pos _).le)
  rw [← exp_add] at u
  have v := (log_le_iff_le_exp pos).mpr u
  unfold a at v
  linarith [cancellation hr hr' hl hM small]

#print axioms mixed
end SourceMoments
