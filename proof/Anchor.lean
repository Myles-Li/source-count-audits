import Mathlib.Data.Real.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Ring
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.LinearCombination
noncomputable section
/- Real-valued finite-binomial check. bin a f n j averages f(j+X) over
   n independent Bernoulli(a) comparison hits. This is not the adaptive
   stopping estimator or a proof of asymptotic limits. -/
namespace Evidence
def bin (a : ℝ) (f : Nat → ℝ) : Nat → Nat → ℝ
 | 0, j => f j
 | n+1, j => (1-a)*bin a f n j + a*bin a f n (j+1)
def w (a r : ℝ) (k : Nat) : ℝ :=
  a*(1-r^(k+1))/((k:ℝ)+1)
theorem formula (a r : ℝ) (k : Nat) :
    ((k:ℝ)+1)*w a r k = a*(1-r^(k+1)) := by
  unfold w
  have : (k:ℝ)+1 ≠ 0 := by positivity
  field_simp

def H (a r : ℝ) : Nat → ℝ
| 0 => 0
| j+1 => w a r j
def G (a r : ℝ) (j : Nat) := a*(1-r^j)
theorem iden (a r : ℝ) (j : Nat) :
    G a r j = (j:ℝ)*H a r j := by
  cases j with
  | zero => simp [G,H]
  | succ k =>
    have h := formula a r k
    simpa [G,H] using h.symm

theorem shift (a r : ℝ) (n j : Nat) :
    bin a (H a r) n (j+1) = bin a (w a r) n j := by
  induction n generalizing j with
  | zero => rfl
  | succ n ih => simp only [bin,ih]
theorem stein (a r : ℝ) (n j : Nat) :
    bin a (G a r) (n+1) j =
    (j:ℝ)*bin a (H a r) (n+1) j + ((n:ℝ)+1)*a*bin a (H a r) n (j+1) := by
  induction n generalizing j with
  | zero =>
    simp only [bin,iden,Nat.cast_add,Nat.cast_one]
    ring
  | succ n ih =>
    have u := ih j
    have v := ih (j+1)
    rw [bin,u,v]
    simp only [bin,Nat.cast_add,Nat.cast_one]
    ring

theorem gm (a r : ℝ) (hr : a*r=a-1) (n j : Nat) :
    bin a (G a r) (n+1) j = a := by
  induction n generalizing j with
  | zero =>
    simp only [bin,G,pow_succ]
    linear_combination -a*r^j*hr
  | succ n ih =>
    rw [bin, ih, ih]
    ring

theorem unbiased (a r : ℝ) (ha : a ≠ 0) (hr : a*r=a-1) (n : Nat) :
    ((n:ℝ)+1)*bin a (w a r) n 0 = 1 := by
  have h := stein a r n 0
  rw [gm a r hr n 0, shift] at h
  have he : a * (((n:ℝ)+1)*bin a (w a r) n 0 - 1) = 0 := by
    push_cast at h
    linarith
  exact sub_eq_zero.mp ((mul_eq_zero.mp he).resolve_left ha)
end Evidence
#print axioms Evidence.unbiased

namespace Evidence
theorem explicit_correction (a : ℝ) (ha : a ≠ 0) (n : Nat) :
    bin a (w a ((a-1)/a)) n 0 = 1 / ((n:ℝ)+1) := by
  have hr : a*((a-1)/a)=a-1 := by field_simp
  have eq := unbiased a ((a-1)/a) ha hr n
  have : (n:ℝ)+1 ≠ 0 := by positivity
  apply (eq_div_iff this).mpr
  rwa [mul_comm]
-- A six-report ambiguity repeated t times: same reports and true-pair
-- counts, different number of distinct origins.
def records (x y z : Nat) := x + 2*y + 3*z
def links (y z : Nat) := y + 3*z
def roots (x y z : Nat) := x+y+z
theorem mass (x y z : Nat) :
    roots x y z + links y z = records x y z + z := by
  unfold records links roots
  omega
theorem ambiguous (t : Nat) :
    records 0 (3*t) 0 = records (3*t) 0 t ∧
    links (3*t) 0 = links 0 t ∧
    roots 0 (3*t) 0 + t = roots (3*t) 0 t := by
  unfold records links roots
  omega
end Evidence
#print axioms Evidence.explicit_correction


