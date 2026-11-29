import Mathlib.Data.Nat.Factors
import Mathlib.Data.Nat.Prime.Infinite
import Mathlib.NumberTheory.ArithmeticFunction.Misc
import Mathlib.Tactic

namespace PairedWindows

/-- The floor is inclusive: all prime factors are at least b. -/
def Rough (b n : ℕ) : Prop := ∀ p, p.Prime → p ∣ n → b ≤ p

/-- A length-J interval of candidate summands for an even target. -/
def Covers (u v J : ℕ) : Prop :=
  ∀ N a : ℕ, Even N → a + J ≤ N + 1 →
    ∃ t, a ≤ t ∧ t < a + J ∧ Rough u t ∧ Rough v (N - t)

def AvoidsBelow (u : ℕ) (x : ℤ) : Prop :=
  ∀ p : ℕ, p.Prime → p < u → ¬(p : ℤ) ∣ x

/-- Two progressions move in the same direction, as in the paired Jacobsthal function. -/
def Paired (u v J : ℕ) : Prop :=
  ∀ a b : ℤ, Even (b-a) → ∃ i : ℕ, i < J ∧
    AvoidsBelow u (a+i) ∧ AvoidsBelow v (b+i)

theorem covers_of_paired {u v J : ℕ} (h : Paired u v J) : Covers u v J := by
  intro N a he ha
  obtain ⟨m, hm⟩ := he
  have he' : Even (((a : ℤ) - N) - a) := ⟨-(m : ℤ), by omega⟩
  obtain ⟨i, hi, hleft, hright⟩ := h a ((a : ℤ) - N) he'
  refine ⟨a+i, by omega, by omega, ?_, ?_⟩
  · intro p hp hd
    by_contra! hlt
    exact hleft p hp hlt (by exact_mod_cast hd)
  · intro p hp hd
    by_contra! hlt
    apply hright p hp hlt
    rw [show (a:ℤ)-N+i = -((N-(a+i):ℕ):ℤ) by omega, dvd_neg]
    exact_mod_cast hd

private theorem list_floor (b : ℕ) (l : List ℕ) (h : ∀ p ∈ l, b ≤ p) :
    b ^ l.length ≤ l.prod := by
  induction l with
  | nil => simp
  | cons p l ih =>
    have hp := h p (by simp)
    have hr := ih (fun q hq => h q (by simp [hq]))
    simpa [pow_succ, Nat.mul_comm] using Nat.mul_le_mul hp hr

theorem factor_count {b n r : ℕ} (hb : 0 < b) (hn : 0 < n)
    (h : Rough b n) (hsize : n < b ^ (r+1)) :
    n.primeFactorsList.length ≤ r := by
  have ht := list_floor b n.primeFactorsList fun _ hp =>
    h _ (Nat.prime_of_mem_primeFactorsList hp) (Nat.dvd_of_mem_primeFactorsList hp)
  rw [Nat.prod_primeFactorsList hn.ne'] at ht
  by_contra! hfail
  exact (Nat.pow_le_pow_right hb hfail).not_gt (lt_of_le_of_lt ht hsize)

theorem prime_of_rough {b n : ℕ} (hn : 2 ≤ n) (h : Rough b n) (hsize : n < b^2) :
    n.Prime := by
  by_contra hnp
  have hf := h n.minFac (Nat.minFac_prime (by omega)) (Nat.minFac_dvd n)
  exact hsize.not_ge ((Nat.pow_le_pow_left hf 2).trans (Nat.minFac_sq_le_self (by omega) hnp))

/-- An entire band of even targets follows from one mixed covering estimate. -/
theorem band {u v J N r : ℕ} (hcov : Covers u v J) (he : Even N)
    (hv : 0 < v) (huCap : J+2 ≤ u^2) (hvCap : J+2 ≤ v^(r+1))
    (hlo : J+3 ≤ N) (hhi : N+J+1 ≤ u^2 + v^(r+1)) :
    ∃ p m : ℕ, p.Prime ∧ 2 ≤ m ∧ m.primeFactorsList.length ≤ r ∧ p+m=N := by
  let a := max 2 (N+1-v^(r+1))
  obtain ⟨p, hpa, hpJ, hpu, hmv⟩ := hcov N a he (by dsimp [a]; omega)
  have hp2 : 2 ≤ p := by dsimp [a] at hpa; omega
  have hsmall : p < u^2 := by dsimp [a] at hpJ; omega
  have hm2 : 2 ≤ N-p := by dsimp [a] at hpJ; omega
  have hmSize : N-p < v^(r+1) := by dsimp [a] at hpa; omega
  exact ⟨p, N-p, prime_of_rough hp2 hpu hsmall, hm2,
    factor_count hv (by omega) hmv hmSize, by omega⟩

/-- A simple sufficient uniform budget for the Goldbach-only consecutive slabs. -/
def budget (p : ℕ) := (p+1)^2 - 3

theorem consecutive_overlap {p q : ℕ} (hp : 3 ≤ p) (hg : p+2 ≤ q) :
    budget p + budget q + 4 ≤ 2*q^2 := by
  have h1 : 3 ≤ (p+1)^2 := by nlinarith
  have h2 : 3 ≤ (q+1)^2 := by nlinarith
  unfold budget
  zify [h1,h2] at *
  nlinarith [sq_nonneg ((q:ℤ)-p-2), mul_nonneg (show (0:ℤ)≤q-p-2 by omega)
    (show (0:ℤ)≤q+p+2 by omega)]

def PairedUpperBound : Prop :=
  ∀ p q : ℕ, 5 ≤ p → p.Prime → q.Prime → p < q →
    (∀ r, p < r → r < q → ¬ r.Prime) → Paired q q (budget p)

theorem all_goldbach_of_paired_bound (H : PairedUpperBound) (N : ℕ)
    (h4 : 4 ≤ N) (he : Even N) : ∃ a b : ℕ, a.Prime ∧ b.Prime ∧ a+b=N := by
  classical
  by_cases small : N < 36
  · have hcheck : ∀ x : Fin 36, 4 ≤ x.val → x.val % 2 = 0 →
        ∃ a : Fin 36, a.val.Prime ∧ (x.val-a.val).Prime ∧ a.val ≤ x.val := by decide
    obtain ⟨a, ha, hb, hal⟩ := hcheck ⟨N,small⟩ h4 (Nat.even_iff.mp he)
    exact ⟨a.val, N-a.val, ha, hb, by change a.val ≤ N at hal; omega⟩
  let s := (Finset.range (N+1)).filter (fun p => p.Prime ∧ (p+1)^2 ≤ N)
  have h5 : 5 ∈ s := Finset.mem_filter.mpr ⟨Finset.mem_range.mpr (by omega), by decide, by omega⟩
  let p := s.max' ⟨5,h5⟩
  have h5p : 5 ≤ p := s.le_max' 5 h5
  obtain ⟨_, hp, hpN⟩ := Finset.mem_filter.mp (s.max'_mem ⟨5,h5⟩)
  change p.Prime at hp
  change (p+1)^2 ≤ N at hpN
  let q := Nat.find (Nat.exists_infinite_primes (p+1))
  obtain ⟨hpq, hq⟩ := Nat.find_spec (Nat.exists_infinite_primes (p+1))
  change p+1 ≤ q at hpq
  change q.Prime at hq
  have hg : p+2 ≤ q := by
    obtain ⟨i, hi⟩ := hp.odd_of_ne_two (by omega)
    obtain ⟨j, hj⟩ := hq.odd_of_ne_two (by omega)
    omega
  have hnext : ∀ r, p < r → r < q → ¬r.Prime := by
    intro r hl hr hprime
    exact hr.not_ge (Nat.find_min' (Nat.exists_infinite_primes (p+1)) ⟨hl,hprime⟩)
  have hqN : N < (q+1)^2 := by
    by_contra! h
    have hmem : q ∈ s := Finset.mem_filter.mpr ⟨Finset.mem_range.mpr (by nlinarith),hq,h⟩
    exact (show q ≤ p from s.le_max' q hmem).not_gt hpq
  have hover := consecutive_overlap (by omega : 3 ≤ p) hg
  have hbq : budget q + 3 = (q+1)^2 := by
    unfold budget
    have hh : 3 ≤ (q+1)^2 := by nlinarith
    omega
  have hbcap : budget p + 2 ≤ q^2 := by
    unfold budget
    have hh : (p+1)^2 ≤ q^2 := Nat.pow_le_pow_left hpq 2
    have hp3 : 3 ≤ (p+1)^2 := by nlinarith
    omega
  have hblo : budget p + 3 ≤ N := by unfold budget; omega
  have hc := covers_of_paired (H p q h5p hp hq hpq hnext)
  have htop : N+budget p+1 ≤ q^2+q^2 := by omega
  obtain ⟨a,b,ha,hb,hlen,hab⟩ := band (r:=1) hc he hq.pos hbcap hbcap hblo htop
  have hlen' : 0 < ArithmeticFunction.cardFactors b :=
    ArithmeticFunction.cardFactors_pos_iff_one_lt.mpr (by omega)
  rw [ArithmeticFunction.cardFactors_apply] at hlen'
  exact ⟨a,b,ha, ArithmeticFunction.cardFactors_eq_one_iff_prime.mp
    (by rw [ArithmeticFunction.cardFactors_apply]; omega),hab⟩

#print axioms band
#print axioms consecutive_overlap
#print axioms covers_of_paired
#print axioms all_goldbach_of_paired_bound

end PairedWindows
