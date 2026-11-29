import Mathlib

namespace ChenGapSix
def Chen (p : ℕ) : Prop := p.Prime ∧ (p+2).primeFactorsList.length ≤ 2
instance : DecidablePred Chen := fun _ => inferInstanceAs (Decidable (_ ∧ _))
end ChenGapSix

namespace ChenGapSix

def shared (n : ℕ) : Prop := ∃ p q, Chen p ∧ Chen q ∧ Chen (q+6) ∧ p+q=n

private theorem saturate {d v : ℕ} (hd : d.primeFactorsList.length=2)
    (hd0 : d≠0) (hv : 0<v) (hl : v.primeFactorsList.length≤2) (h : d∣v) : v=d := by
  obtain ⟨k,rfl⟩ := h
  have hk : k≠0 := by rintro rfl; simp at hv
  have hlen := (Nat.perm_primeFactorsList_mul hd0 hk).length_eq
  rw [List.length_append,hd] at hlen
  have hnil : k.primeFactorsList=[] := List.length_eq_zero_iff.mp (by omega)
  have hk1 := (Nat.primeFactorsList_eq_nil k).mp hnil
  rcases hk1 with h|h
  · contradiction
  · simp [h]

private theorem twoFactors {a b : ℕ} (ha : a.Prime) (hb : b.Prime) :
    (a*b).primeFactorsList.length = 2 := by
  simpa [Nat.primeFactorsList_prime ha,Nat.primeFactorsList_prime hb] using
    (Nat.perm_primeFactorsList_mul ha.ne_zero hb.ne_zero).length_eq

private theorem hit9 {x : ℕ} (h : Chen x) (hd : 9 ∣ x+2) : x=7 := by
  have := saturate (d:=9) (twoFactors (by decide : Nat.Prime 3) (by decide : Nat.Prime 3)) (by decide) (by omega) h.2 hd
  omega
private theorem hit15 {x : ℕ} (h : Chen x) (hd : 15 ∣ x+2) : x=13 := by
  have := saturate (d:=15) (twoFactors (by decide : Nat.Prime 3) (by decide : Nat.Prime 5)) (by decide) (by omega) h.2 hd
  omega
private theorem prime_hit {x r : ℕ} (hp : x.Prime) (hr : r≠1) (hd : r∣x) : x=r :=
  ((hp.eq_one_or_self_of_dvd r hd).resolve_left hr).symm

theorem exceptional_summand {n p q : ℕ} (h6 : n%6=2)
    (hbad : n%18=2 ∨ n%5=1 ∨ n%5=4) (hp : Chen p) (hq : Chen q) (hq6 : Chen (q+6))
    (hs : p+q=n) : p=3 ∨ p=7 ∨ p=13 ∨ q=7 ∨ q=13 := by
  by_cases h3 : p=3
  · exact Or.inl h3
  have q3 : q≠3 := by rintro rfl; exact (by decide : ¬Nat.Prime 9) hq6.1
  have p2 : p≠2 := by
    rintro rfl
    have h := prime_hit hq.1 (by decide : 2≠1) (by omega)
    omega
  have q2 : q≠2 := by
    rintro rfl
    have h := prime_hit hp.1 (by decide : 2≠1) (by omega)
    omega
  have podd : ¬2∣p := fun h => p2 (prime_hit hp.1 (by decide) h)
  have qodd : ¬2∣q := fun h => q2 (prime_hit hq.1 (by decide) h)
  have pthree : ¬3∣p := fun h => h3 (prime_hit hp.1 (by decide) h)
  have qthree : ¬3∣q := fun h => q3 (prime_hit hq.1 (by decide) h)
  have pm : p%6=1 ∨ p%6=5 := by omega
  have qm : q%6=1 ∨ q%6=5 := by omega
  have hp6 : p%6=1 := by omega
  have hqm : q%6=1 := by omega
  rcases hbad with h9|h5
  · have hz : 9∣p+2 ∨ 9∣q+2 ∨ 9∣(q+6)+2 := by
      have qmod : q%9=1 ∨ q%9=4 ∨ q%9=7 := by omega
      rcases qmod with hh|hh|hh <;> omega
    rcases hz with h|h|h
    · exact Or.inr (Or.inl (hit9 hp h))
    · exact Or.inr (Or.inr (Or.inr (Or.inl (hit9 hq h))))
    · have := hit9 hq6 h
      have := hq.1.two_le
      omega
  · have hz : 5∣p ∨ 5∣q ∨ 5∣q+6 ∨ 5∣p+2 ∨ 5∣q+2 ∨ 5∣(q+6)+2 := by
      have hrem : q%5=0 ∨ q%5=1 ∨ q%5=2 ∨ q%5=3 ∨ q%5=4 := by omega
      rcases hrem with hh|hh|hh|hh|hh <;> rcases h5 with h|h <;> omega
    rcases hz with h|h|h|h|h|h
    · have := prime_hit hp.1 (by decide) h; omega
    · have := prime_hit hq.1 (by decide) h; omega
    · have := prime_hit hq6.1 (by decide) h; omega
    · have ht : 15∣p+2 := (by decide : Nat.Coprime 3 5).mul_dvd_of_dvd_of_dvd (by omega) h
      have := hit15 hp ht
      omega
    · have ht : 15∣q+2 := (by decide : Nat.Coprime 3 5).mul_dvd_of_dvd_of_dvd (by omega) h
      have := hit15 hq ht
      omega
    · have ht : 15∣(q+6)+2 := (by decide : Nat.Coprime 3 5).mul_dvd_of_dvd_of_dvd (by omega) h
      have := hit15 hq6 ht
      omega

theorem translate_prime {n : ℕ} (h6 : n%6=2)
    (hbad : n%18=2 ∨ n%5=1 ∨ n%5=4) (h : shared n) :
    ∃ a ∈ ({3,7,13} : Finset ℕ), ∃ r, r.Prime ∧ a+r=n := by
  obtain ⟨p,q,hp,hq,hq6,hs⟩ := h
  rcases exceptional_summand h6 hbad hp hq hq6 hs with h|h|h|h|h
  · exact ⟨3,by decide,q,hq.1,by omega⟩
  · exact ⟨7,by decide,q,hq.1,by omega⟩
  · exact ⟨13,by decide,q,hq.1,by omega⟩
  · exact ⟨7,by decide,p,hp.1,by omega⟩
  · exact ⟨13,by decide,p,hp.1,by omega⟩

theorem progression (t : ℕ) : ¬shared (630*t+308) := by
  intro h
  obtain ⟨a,ha,r,hr,heq⟩ := translate_prime (by omega) (Or.inl (by omega)) h
  simp only [Finset.mem_insert,Finset.mem_singleton] at ha
  rcases ha with rfl|rfl|rfl
  · have := prime_hit hr (by decide : 5≠1) (by omega); omega
  · have := prime_hit hr (by decide : 7≠1) (by omega); omega
  · have := prime_hit hr (by decide : 5≠1) (by omega); omega

theorem progression90 (t : ℕ) : ¬shared (90*t+2) := by
  rintro ⟨p,q,hp,hq,hq6,heq⟩
  have h := exceptional_summand (by omega : (90*t+2)%6=2) (Or.inl (by omega))
    hp hq hq6 heq
  rcases h with h|h|h|h|h
  · have := prime_hit hq6.1 (by decide : 5≠1) (by omega)
    omega
  · have := prime_hit hq.1 (by decide : 5≠1) (by omega)
    omega
  · have := hit9 hq (by omega)
    omega
  · have := prime_hit hp.1 (by decide : 5≠1) (by omega)
    omega
  · have := hit9 hp (by omega)
    omega

def residues : Finset ℕ := {2,14,20,26,38,44,56,74,86}
private theorem residue_data : residues.card=9 ∧
    ∀ r ∈ residues, 0<r ∧ r<90 ∧ r%6=2 ∧ (r%18=2 ∨ r%5=1 ∨ r%5=4) := by decide

noncomputable def allEvenExceptions (N : ℕ) := by
  classical
  exact (Finset.Icc 1 N).filter (fun n => Even n ∧ ¬ shared n)

theorem positive_density_bound (Y : ℕ) :
    9*Y ≤ (allEvenExceptions (90*Y)).card + 3*(90*Y).primeCounting := by
  classical
  let X := 90*Y
  let pairs := Finset.range Y ×ˢ residues
  let f := fun (a : ℕ × ℕ) => 90*a.1+a.2
  let U := pairs.image f
  let sums := (({3,7,13}:Finset ℕ) ×ˢ X.primesLE).image fun (a : ℕ × ℕ) => a.1+a.2
  have hU : U.card = 9*Y := by
    have hinj : Set.InjOn f (↑pairs) := by
      rintro ⟨t,a⟩ ht ⟨u,b⟩ hu he
      have ha := residue_data.2 a (Finset.mem_product.mp ht).2
      have hb := residue_data.2 b (Finset.mem_product.mp hu).2
      change 90*t+a=90*u+b at he
      have : t=u := by omega
      have : a=b := by omega
      congr
    rw [Finset.card_image_of_injOn hinj]
    simp [pairs,residue_data.1,Nat.mul_comm]
  have hsub : U ⊆ allEvenExceptions X ∪ sums := by
    intro n hn
    obtain ⟨⟨t,a⟩,ht,rfl⟩ := Finset.mem_image.mp hn
    obtain ⟨htr,har⟩ := Finset.mem_product.mp ht
    have ht' := Finset.mem_range.mp htr
    obtain ⟨ha0,ha90,ha6,hab⟩ := residue_data.2 a har
    let n := 90*t+a
    have hlo : 1 ≤ n := by dsimp [n]; omega
    have hhi : n ≤ X := by dsimp [n,X]; omega
    have hmod : n%6=2 := by dsimp [n]; omega
    have hb : n%18=2 ∨ n%5=1 ∨ n%5=4 := by dsimp [n]; omega
    apply Finset.mem_union.mpr
    by_cases h : shared n
    · obtain ⟨c,hc,r,hr,he⟩ := translate_prime hmod hb h
      exact Or.inr (Finset.mem_image.mpr ⟨(c,r),Finset.mem_product.mpr ⟨hc,
        Nat.mem_primesLE.mpr ⟨by omega,hr⟩⟩,he⟩)
    · have heven : Even n := Nat.even_iff.mpr (by omega)
      exact Or.inl (Finset.mem_filter.mpr ⟨Finset.mem_Icc.mpr ⟨hlo,hhi⟩,heven,h⟩)
  calc
    9*Y = U.card := hU.symm
    _ ≤ (allEvenExceptions X ∪ sums).card := Finset.card_le_card hsub
    _ ≤ (allEvenExceptions X).card + sums.card := Finset.card_union_le _ _
    _ ≤ _ := by
      apply Nat.add_le_add_left
      calc
        sums.card ≤ (({3,7,13}:Finset ℕ) ×ˢ X.primesLE).card := Finset.card_image_le
        _ = _ := by
          rw [Finset.card_product,Nat.primesLE_card_eq_primeCounting]
          rfl

end ChenGapSix

namespace ChenGapSix
open Filter

theorem sublinear_pi (ε : ℝ) (hε : 0<ε) :
    ∀ᶠ N : ℕ in atTop, (N.primeCounting:ℝ) ≤ ε*N := by
  have hpi := tendsto_natCast_atTop_atTop.eventually
    (Chebyshev.eventually_primeCounting_le (ε:=1) (by norm_num))
  have hlog : Tendsto (fun N : ℕ => Real.log (N:ℝ)) atTop atTop :=
    Real.tendsto_log_atTop.comp tendsto_natCast_atTop_atTop
  filter_upwards [hpi,hlog.eventually_ge_atTop ((Real.log 4 + 1)/ε),eventually_ge_atTop 2]
    with N hp hl hn
  simp only [Nat.floor_natCast] at hp
  have hnR : 1 < (N:ℝ) := by exact_mod_cast (show 1<N by omega)
  have hln := Real.log_pos hnR
  have hp' := (le_div_iff₀ hln).mp hp
  have hc := (div_le_iff₀ hε).mp hl
  apply (le_of_mul_le_mul_right · hln)
  nlinarith [mul_le_mul_of_nonneg_right hc (show (0:ℝ) ≤ N by positivity)]

theorem exception_lower_density (ε : ℝ) (hε : 0<ε) :
    ∀ᶠ N : ℕ in atTop, (1/10-ε)*(N:ℝ) ≤ ((allEvenExceptions N).card:ℝ) := by
  have hpi := sublinear_pi (ε/6) (by positivity)
  have hN := tendsto_natCast_atTop_atTop.eventually_ge_atTop (18/ε)
  filter_upwards [hpi,hN] with N hp hsize
  let Y:=N/90
  have hny : 90*Y ≤ N := by dsimp [Y]; omega
  have hm : (allEvenExceptions (90*Y)).card ≤ (allEvenExceptions N).card := by
    classical
    apply Finset.card_le_card
    intro n hn
    obtain ⟨hx,hy⟩ := Finset.mem_filter.mp hn
    exact Finset.mem_filter.mpr ⟨Finset.mem_Icc.mpr ⟨(Finset.mem_Icc.mp hx).1,
      (Finset.mem_Icc.mp hx).2.trans hny⟩,hy⟩
  have hy := positive_density_bound Y
  have hmono := Nat.monotone_primeCounting hny
  have hbound : 9*(Y:ℝ) ≤ ((allEvenExceptions N).card:ℝ) + 3*(N.primeCounting:ℝ) := by
    exact_mod_cast (show 9*Y ≤ (allEvenExceptions N).card + 3*N.primeCounting by omega)
  have hr : (N:ℝ) ≤ 90*(Y:ℝ)+89 := by
    exact_mod_cast (show N ≤ 90*Y+89 by dsimp [Y]; omega)
  have hs := (div_le_iff₀ hε).mp hsize
  nlinarith

end ChenGapSix

#print axioms ChenGapSix.progression90
#print axioms ChenGapSix.exception_lower_density
