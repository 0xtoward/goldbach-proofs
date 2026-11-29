import GapSix

namespace SharedChenClasses

def divisor (x : ℕ) := if 3 ∣ x then 3 else if 5 ∣ x then 5 else 1
def existsBelow (P : ℕ → Bool) : ℕ → Bool
  | 0 => false
  | k+1 => P k || existsBelow P k

theorem existsBelow_iff (P : ℕ → Bool) (k : ℕ) :
    existsBelow P k = true ↔ ∃ i < k, P i = true := by
  induction k with
  | zero => simp [existsBelow]
  | succ k ih =>
    simp only [existsBelow,Bool.or_eq_true,ih]
    constructor
    · rintro (h|⟨i,hi,h⟩)
      · exact ⟨k,by omega,h⟩
      · exact ⟨i,by omega,h⟩
    · rintro ⟨i,hi,h⟩
      by_cases he : i=k
      · exact Or.inl (he ▸ h)
      · exact Or.inr ⟨i,by omega,h⟩
end SharedChenClasses

namespace ChenLocalForms

def eval {R : Type*} [CommRing R] (l : R × R) (t : R) := l.1*t+l.2
theorem linear_family_avoids {p : ℕ} [Fact p.Prime] (hp : 6 < p)
    (f : Fin 6 → ZMod p × ZMod p) (h : ∀ i, (f i).1 ≠ 0) :
    ∃ t, ∀ i, eval (f i) t ≠ 0 := by
  classical
  let root := fun i => -(f i).2 / (f i).1
  let forbidden := Finset.univ.image root
  have hc : forbidden.card ≤ 6 := by
    simpa [forbidden] using (Finset.card_image_le (s := Finset.univ) (f := root))
  have hlt : forbidden.card < (Finset.univ : Finset (ZMod p)).card := by
    simpa [ZMod.card] using lt_of_le_of_lt hc hp
  obtain ⟨t,_,hout⟩ := Finset.exists_mem_notMem_of_card_lt_card hlt
  refine ⟨t,fun i hi => hout (Finset.mem_image.mpr ⟨i,Finset.mem_univ _,?_⟩)⟩
  apply (div_eq_iff (h i)).mpr
  unfold eval at hi
  linear_combination -hi
end ChenLocalForms

namespace VariableChenGap
open ChenGapSix

def shared (h n : ℕ) : Prop := ∃ p q, Chen p ∧ Chen q ∧ Chen (q+6*h) ∧ p+q=n

def obstructed (h n : ℕ) : Prop :=
  n%6=2 ∧
  ((h%3≠0 ∧ n%18=(6*h+14)%18) ∨
    (h%5=1 ∧ (n%5=1 ∨ n%5=4)) ∨ (h%5=2 ∧ n%5=2) ∨
    (h%5=3 ∧ n%5=4) ∨ (h%5=4 ∧ (n%5=0 ∨ n%5=2)))

instance (h n : ℕ) : Decidable (obstructed h n) := by unfold obstructed; infer_instance

private theorem saturation {a b x : ℕ} (ha : a.Prime) (hb : b.Prime) (hc : Chen x)
    (hd : a*b ∣ x+2) : x+2=a*b := by
  obtain ⟨v,hv⟩ := hd
  have hv0 : v≠0 := by rintro rfl; simp at hv
  have hp := (Nat.perm_primeFactorsList_mul ha.ne_zero hb.ne_zero).length_eq
  have hq := (Nat.perm_primeFactorsList_mul (Nat.mul_ne_zero ha.ne_zero hb.ne_zero) hv0).length_eq
  rw [← hv] at hq
  rw [Nat.primeFactorsList_prime ha,Nat.primeFactorsList_prime hb] at hp
  simp only [List.length_append,List.length_cons,List.length_nil] at hp hq
  have hl := hc.2
  have hn : v.primeFactorsList=[] := List.length_eq_zero_iff.mp (by omega)
  rcases (Nat.primeFactorsList_eq_nil _).mp hn with h | h
  · contradiction
  · simpa [h] using hv

private theorem small_prime {x a : ℕ} (hp : x.Prime) (h : a≠1) (hd : a∣x) : x=a :=
  ((hp.eq_one_or_self_of_dvd a hd).resolve_left h).symm

set_option maxHeartbeats 2000000 in
theorem bounded_summand {h n p q : ℕ} (hx : obstructed h n)
    (hp : Chen p) (hq : Chen q) (hz : Chen (q+6*h)) (heq : p+q=n) :
    p≤13 ∨ q≤13 := by
  by_contra! hlarge
  obtain ⟨h6,hx⟩ := hx
  have hp2 : ¬2∣p := fun hd => (by omega : p≠2) (small_prime hp.1 (by decide) hd)
  have hq2 : ¬2∣q := fun hd => (by omega : q≠2) (small_prime hq.1 (by decide) hd)
  have hp3 : ¬3∣p := fun hd => (by omega : p≠3) (small_prime hp.1 (by decide) hd)
  have hq3 : ¬3∣q := fun hd => (by omega : q≠3) (small_prime hq.1 (by decide) hd)
  have pm : p%6=1 ∨ p%6=5 := by omega
  have qm : q%6=1 ∨ q%6=5 := by omega
  have hp6 : p%6=1 := by omega
  have hq6 : q%6=1 := by omega
  rcases hx with h9|h5
  · have ha : 9∣p+2 ∨ 9∣q+2 ∨ 9∣(q+6*h)+2 := by
      obtain ⟨hh,hn⟩ := h9
      have qmod : q%9=1 ∨ q%9=4 ∨ q%9=7 := by omega
      have hmod : h%3=1 ∨ h%3=2 := by omega
      rcases qmod with hh'|hh'|hh' <;> rcases hmod with hu|hu <;> omega
    rcases ha with h|h|h
    · have := saturation Nat.prime_three Nat.prime_three hp h; omega
    · have := saturation Nat.prime_three Nat.prime_three hq h; omega
    · have := saturation Nat.prime_three Nat.prime_three hz h; omega
  · have ha : 5∣p ∨ 5∣q ∨ 5∣q+6*h ∨ 5∣p+2 ∨ 5∣q+2 ∨ 5∣q+6*h+2 := by
      have hrem : q%5=0 ∨ q%5=1 ∨ q%5=2 ∨ q%5=3 ∨ q%5=4 := by omega
      clear hp hq hz hlarge pm qm hp6 hq6 hp2 hq2 hp3 hq3 h6
      rcases h5 with ⟨hh,hb|hb⟩|⟨hh,hb⟩|⟨hh,hb⟩|⟨hh,hb|hb⟩ <;>
        rcases hrem with h|h|h|h|h <;> omega
    have threefive (x : ℕ) (hd : 3∣x) (he : 5∣x) : 3*5∣x :=
      (by decide : Nat.Coprime 3 5).mul_dvd_of_dvd_of_dvd hd he
    rcases ha with hd|hd|hd|hd|hd|hd
    · have := small_prime hp.1 (by decide) hd; omega
    · have := small_prime hq.1 (by decide) hd; omega
    · have := small_prime hz.1 (by decide) hd; omega
    · have := saturation Nat.prime_three (by decide : Nat.Prime 5) hp (threefive _ (by omega) hd); omega
    · have := saturation Nat.prime_three (by decide : Nat.Prime 5) hq (threefive _ (by omega) hd); omega
    · have := saturation Nat.prime_three (by decide : Nat.Prime 5) hz (threefive _ (by omega) hd); omega

def residueCount (h : ℕ) := ((Finset.range 90).filter (obstructed h)).card

set_option maxRecDepth 4000 in
private theorem counts : ∀ h : Fin 15, residueCount h.val =
    ![0,9,7,3,9,5,6,7,7,6,5,9,3,7,9] h := by decide

theorem periodic (h n : ℕ) : obstructed (h%15) (n%90) ↔ obstructed h n := by
  unfold obstructed
  have he : (6*(h%15)+14)%18=(6*h+14)%18 := by omega
  simp [he,Nat.mod_mod_of_dvd h (by decide : 3 ∣ 15),Nat.mod_mod_of_dvd h (by decide : 5 ∣ 15),
    Nat.mod_mod_of_dvd n (by decide : 6 ∣ 90),Nat.mod_mod_of_dvd n (by decide : 18 ∣ 90),
    Nat.mod_mod_of_dvd n (by decide : 5 ∣ 90)]

theorem finite_classes (h : ℕ) : residueCount h =
    ![0,9,7,3,9,5,6,7,7,6,5,9,3,7,9] (⟨h%15,Nat.mod_lt _ (by decide)⟩ : Fin 15) := by
  rw [← counts]
  unfold residueCount
  congr 1
  apply Finset.filter_congr
  intro n hn
  have hn' := Finset.mem_range.mp hn
  simpa [Nat.mod_eq_of_lt hn'] using (periodic h n).symm

theorem zero_iff_gap_multiple_of_90 (h : ℕ) : residueCount h=0 ↔ 90∣6*h := by
  rw [finite_classes]
  have ht : ∀ j : Fin 15, ![0,9,7,3,9,5,6,7,7,6,5,9,3,7,9] j = 0 ↔ j.val = 0 := by decide
  rw [ht]
  change h%15=0 ↔ 90∣6*h
  omega

end VariableChenGap

namespace GapNinety
open ChenGapSix

def shared (H n : ℕ) : Prop := ∃ p q, Chen p ∧ Chen q ∧ Chen (q+H) ∧ p+q=n

def target (r t : ℕ) := 1108530+21662641*r+29099070*t

private theorem target_mod (r t : ℕ) : target r t % 90 = r % 90 := by unfold target; omega

private theorem no_small {r t a b : ℕ} (he : Even r) (ha : a.Prime) (hb : b.Prime)
    (hl : a≤13) (hs : a+b=target r t) : False := by
  have hpar := Nat.even_iff.mp he
  unfold target at hs
  have hhit (k : ℕ) (hk : k≠1) (hd : k∣b) : b=k :=
    ((hb.eq_one_or_self_of_dvd k hd).resolve_left hk).symm
  interval_cases a <;> norm_num at ha
  all_goals first
    | have := hhit 2 (by decide) (by omega); omega
    | have := hhit 7 (by decide) (by omega); omega
    | have := hhit 11 (by decide) (by omega); omega
    | have := hhit 13 (by decide) (by omega); omega
    | have := hhit 17 (by decide) (by omega); omega
    | have := hhit 19 (by decide) (by omega); omega

theorem forbidden_progression {H : ℕ} (hH : ¬90∣H) :
    ∃ r<90, Even r ∧ ∀ t, ¬shared H (target r t) := by
  have eliminate (r t : ℕ) (he : Even r) {p q : ℕ} (hp : Chen p) (hq : Chen q)
      (hs : p+q=target r t) : 13<p ∧ 13<q := by
    constructor
    · by_contra! hl
      exact no_small he hp.1 hq.1 hl hs
    · by_contra! hl
      exact no_small (r:=r) (t:=t) he hq.1 hp.1 hl (by omega)
  have prime_avoids (p d : ℕ) (hp : p.Prime) (ha : 13<p) (hd : d≤13) (hd1 : d≠1) : ¬d∣p := by
    intro h
    have := (hp.eq_one_or_self_of_dvd d h).resolve_left hd1
    omega
  by_cases h6 : 6∣H
  · obtain ⟨h,rfl⟩ := h6
    have hc : VariableChenGap.residueCount h ≠ 0 := by
      rwa [Ne, VariableChenGap.zero_iff_gap_multiple_of_90]
    obtain ⟨r, hr⟩ := Finset.card_pos.mp (Nat.pos_of_ne_zero hc)
    obtain ⟨hr0,hrb⟩ := Finset.mem_filter.mp hr
    have hrlt := Finset.mem_range.mp hr0
    have hmod := hrb.1
    have he : Even r := Nat.even_iff.mpr (by omega)
    refine ⟨r,hrlt,he,fun t => ?_⟩
    rintro ⟨p,q,hp,hq,hz,hs⟩
    have hnew : VariableChenGap.obstructed h (target r t) := by
      rw [← VariableChenGap.periodic, target_mod]
      exact (VariableChenGap.periodic _ _).mpr hrb
    have hsmall := VariableChenGap.bounded_summand hnew hp hq hz hs
    have hbig := eliminate r t he hp hq hs
    omega
  · by_cases heH : Even H
    · have hpar := Nat.even_iff.mp heH
      have h3 : H%3 = 1 ∨ H%3=2 := by omega
      have residues : ∃ r<90, Even r ∧ r%3=H%3 := by
        rcases h3 with h|h
        · exact ⟨4,by decide,by decide,by omega⟩
        · exact ⟨2,by decide,by decide,by omega⟩
      obtain ⟨r,hr,he,he3⟩ := residues
      refine ⟨r,hr,he,fun t => ?_⟩
      rintro ⟨p,q,hp,hq,hz,hs⟩
      obtain ⟨hpb,hqb⟩ := eliminate r t he hp hq hs
      have hp3 := prime_avoids p 3 hp.1 hpb (by decide) (by decide)
      have hq3 := prime_avoids q 3 hq.1 hqb (by decide) (by decide)
      have hz3 := prime_avoids (q+H) 3 hz.1 (by omega) (by decide) (by decide)
      dsimp [target] at hs
      have hqr : q%3=1 ∨ q%3=2 := by omega
      rcases h3 with h|h <;> rcases hqr with hh|hh <;> omega
    · refine ⟨2,by decide,by decide,fun t => ?_⟩
      rintro ⟨p,q,hp,hq,hz,hs⟩
      obtain ⟨_,hqb⟩ := eliminate 2 t (by decide) hp hq hs
      have hq2 := prime_avoids q 2 hq.1 hqb (by decide) (by decide)
      have hz2 := prime_avoids (q+H) 2 hz.1 (by omega) (by decide) (by decide)
      rw [Nat.even_iff] at heH
      omega

def localCandidate (H a q : ℕ) : Bool :=
  let p:=a+450-q
  let h:=H%450
  [p,q,q+h,(p+2)/SharedChenClasses.divisor (p+2),
    (q+2)/SharedChenClasses.divisor (q+2),
    (q+h+2)/SharedChenClasses.divisor (q+h+2)].all (fun x => x.gcd 30 == 1)

set_option maxRecDepth 10000 in
set_option maxHeartbeats 4000000 in
private theorem all_even_table : ∀ a : Fin 225, ∀ h : Fin 5,
  SharedChenClasses.existsBelow (localCandidate (90*h.val) (2*a.val)) 450=true := by decide

theorem all_even_small_primes {H n : ℕ} (hH : 90∣H) (hn : Even n) :
    ∃ q<450, localCandidate H (n%450) q=true := by
  obtain ⟨t,rfl⟩ := hH
  have hn2 := Nat.even_iff.mp hn
  obtain ⟨a,ha⟩ : ∃ a : Fin 225, 2*a.val=n%450 :=
    ⟨⟨(n%450)/2,by omega⟩,by simp; omega⟩
  let j : Fin 5 := ⟨t%5,Nat.mod_lt _ (by decide)⟩
  have hm : (90*t)%450=(90*j.val)%450 := by dsimp [j]; omega
  obtain ⟨q,hq,hc⟩ := (SharedChenClasses.existsBelow_iff _ _).mp (all_even_table a j)
  exact ⟨q,hq,by simpa only [localCandidate, hm, ha] using hc⟩

end GapNinety

namespace GapNinety
open SharedChenClasses
open scoped Function

def strip (s : ℕ) := s / divisor s
def entries (p q H : ℕ) : List ℕ := [p,q,q+H,strip (p+2),strip (q+2),strip (q+H+2)]

private theorem divisor_dvd (s : ℕ) : divisor s ∣ s := by
  unfold divisor
  split_ifs <;> simp_all

private theorem raw_to_strip {l x : ℕ} (h : ¬ l∣x) : ¬ l∣strip x := by
  intro hd
  have hmul := Nat.mul_div_cancel' (divisor_dvd x)
  exact h (hmul ▸ dvd_mul_of_dvd_right hd (divisor x))

private theorem strip_gcd {x y : ℕ} (h : x ≡ y [MOD 450]) : (strip x).gcd 30=(strip y).gcd 30 := by
  have h3 := h.dvd_iff (by decide : 3 ∣ 450)
  have h5 := h.dvd_iff (by decide : 5 ∣ 450)
  unfold strip divisor
  by_cases ha : 3 ∣ y
  · simp only [h3,ha,ite_true]
    apply Nat.ModEq.gcd_eq
    change x / 3 % 30 = y / 3 % 30
    rw [← Nat.mod_mul_left_div_self,← Nat.mod_mul_left_div_self]
    rw [show x % (30*3) = y % (30*3) from h.of_dvd (by decide)]
  by_cases hb : 5 ∣ y
  · simp only [h3,h5,ha,hb,ite_false,ite_true]
    apply Nat.ModEq.gcd_eq
    change x / 5 % 30 = y / 5 % 30
    rw [← Nat.mod_mul_left_div_self,← Nat.mod_mul_left_div_self]
    rw [show x % (30*5) = y % (30*5) from h.of_dvd (by decide)]
  · simp only [h3,h5,ha,hb,ite_false,Nat.div_one]
    exact (h.of_dvd (by decide : 30∣450)).gcd_eq

private theorem transfer_small {n H a p q : ℕ} (ha : a<450)
    (hs : localCandidate H (n%450) a=true) (hsum : p+q=n) (hq : q≡a [MOD 450]) :
    ∀ v ∈ entries p q H, Nat.Coprime v 30 := by
  let p0 := n%450+450-a
  have hqp : p ≡ p0 [MOD 450] := by
    change q%450=a%450 at hq
    change p%450=p0%450
    dsimp [p0]; omega
  have hH : H ≡ H%450 [MOD 450] := by simp [Nat.ModEq]
  have htwo : 2 ≡ 2 [MOD 450] := Nat.ModEq.refl _
  change ([p0,a,a+H%450,strip (p0+2),strip (a+2),strip (a+H%450+2)] : List ℕ).all _ = true at hs
  simp only [List.all_cons,List.all_nil,Bool.and_true,Bool.and_eq_true,beq_iff_eq] at hs
  obtain ⟨h1,h2,h3,h4,h5,h6⟩ := hs
  intro v hv
  simp only [entries,List.mem_cons,List.not_mem_nil,or_false] at hv
  rcases hv with rfl|rfl|rfl|rfl|rfl|rfl
  · exact ((hqp.of_dvd (by decide : 30∣450)).gcd_eq).trans h1
  · exact ((hq.of_dvd (by decide : 30∣450)).gcd_eq).trans h2
  · exact (((hq.add hH).of_dvd (by decide : 30∣450)).gcd_eq).trans h3
  · exact (strip_gcd (hqp.add htwo)).trans h4
  · exact (strip_gcd (hq.add htwo)).trans h5
  · exact (strip_gcd ((hq.add hH).add htwo)).trans h6

def fieldValues {R : Type*} [CommRing R] (n H q : R) : Fin 6 → R :=
  ![n-q,q,q+H,n-q+2,q+2,q+H+2]

private theorem large_residue (n H a l : ℕ) (hp : l.Prime) (hl : 7≤l) :
    ∃ t : ZMod l, ∀ i, fieldValues (n:ZMod l) H (a+450*t) i ≠ 0 := by
  have : Fact l.Prime := ⟨hp⟩
  let m := (n:ZMod l)
  let b := (a:ZMod l)
  let h := (H:ZMod l)
  let f : Fin 6 → ZMod l × ZMod l := ![(-450,m-b),(450,b),(450,b+h),(-450,m-b+2),(450,b+2),(450,b+h+2)]
  have hz : (450:ZMod l) ≠ 0 := by
    intro hh
    have hd := (ZMod.natCast_eq_zero_iff 450 l).mp hh
    rw [show 450=2*3*3*5*5 by decide] at hd
    simp only [hp.dvd_mul] at hd
    have h2 : ¬ l ∣ 2 := fun h => (by omega : ¬l≤2) (Nat.le_of_dvd (by decide) h)
    have h3 : ¬ l ∣ 3 := fun h => (by omega : ¬l≤3) (Nat.le_of_dvd (by decide) h)
    have h5 : ¬ l ∣ 5 := fun h => (by omega : ¬l≤5) (Nat.le_of_dvd (by decide) h)
    tauto
  have hf : ∀ i, (f i).1≠0 := by intro i; fin_cases i <;> simp [f,hz]
  obtain ⟨t,ht⟩ := ChenLocalForms.linear_family_avoids (by omega) f hf
  refine ⟨t,fun i => ?_⟩
  specialize ht i
  convert ht using 1
  fin_cases i <;> simp [f,m,b,h,fieldValues,ChenLocalForms.eval] <;> ring

private theorem transfer_large {n H a l t p q : ℕ}
    (hs : p+q=n) (hc : (q:ZMod l)=(a:ZMod l)+450*(t:ZMod l))
    (ht : ∀ i, fieldValues (n:ZMod l) H (a+450*(t:ZMod l)) i ≠ 0) :
    ∀ v ∈ entries p q H, ¬l∣v := by
  have he : (n:ZMod l) - (q:ZMod l) = (p:ZMod l) := by
    rw [← hs,Nat.cast_add]; ring
  rw [← hc] at ht
  have hvec : ∀ i, ¬l ∣ (![p,q,q+H,p+2,q+2,q+H+2] : Fin 6 → ℕ) i := by
    intro i hd
    specialize ht i
    apply ht
    have hz := (ZMod.natCast_eq_zero_iff _ l).mpr hd
    fin_cases i <;> simpa [fieldValues,he] using hz
  intro v hv
  simp only [entries,List.mem_cons,List.not_mem_nil,or_false] at hv
  rcases hv with rfl|rfl|rfl|rfl|rfl|rfl
  · exact hvec 0
  · exact hvec 1
  · exact hvec 2
  · exact raw_to_strip (hvec 3)
  · exact raw_to_strip (hvec 4)
  · exact raw_to_strip (hvec 5)

theorem balanced_local_split {n H : ℕ} (hH : 90∣H) (he : Even n)
    (S : Finset ℕ) (hS : ∀ l ∈ S, Nat.Prime l ∧ 7≤l)
    (hn : 6*(450 * ∏ l ∈ S, l) ≤ n) :
    ∃ p q : ℕ, p+q=n ∧ n≤3*p ∧ 3*p≤2*n ∧ n≤3*q ∧ 3*q≤2*n ∧
      ∀ v ∈ entries p q H, Nat.Coprime v 30 ∧ ∀ l∈S, ¬l∣v := by
  classical
  obtain ⟨a,ha,has⟩ := all_even_small_primes hH he
  let M := ∏ l ∈ S,l
  let W := 450*M
  have hM : 0<M := Finset.prod_pos fun l hl => (hS l hl).1.pos
  have hW : 0<W := by dsimp [W]; omega
  let res : ℕ → ℕ := fun l => if h : l∈S then
    (large_residue n H a l (hS l h).1 (hS l h).2).choose.val else 0
  have hnonzero : ∀ l∈S, id l ≠ 0 := fun l hl => (hS l hl).1.ne_zero
  have hcp : Set.Pairwise (↑S : Set ℕ) (Nat.Coprime on id) := by
    intro l hl k hk h
    exact (Nat.coprime_primes (hS l hl).1 (hS k hk).1).mpr h
  let T := Nat.chineseRemainderOfFinset res id S hnonzero hcp
  let t := T.val
  have ht : t<M := Nat.chineseRemainderOfFinset_lt_prod res id hnonzero hcp
  let b := W*(n/(3*W))
  let c := n/(3*W)+1
  let q := a+450*(t+M*c)
  have hdiv := Nat.mod_add_div n (3*W)
  have hrem := Nat.mod_lt n (by omega : 0<3*W)
  have hbase : n% (3*W) + 3*b = n := by
    dsimp [b]
    convert hdiv using 1
    ring
  have hqeq : q=b+W+(a+450*t) := by dsimp [q,c,b,W]; ring
  have hinit : a+450*t<W := by dsimp [W]; omega
  change 6*W≤n at hn
  have hqlo : n≤3*q := by omega
  have hqhi : 3*q≤2*n := by omega
  let p:=n-q
  have hsum : p+q=n := by dsimp [p]; omega
  have hq450 : q≡a [MOD 450] := by change q%450=a%450; dsimp [q]; omega
  refine ⟨p,q,hsum,by omega,by omega,hqlo,hqhi,fun v hv => ⟨?_,?_⟩⟩
  · exact transfer_small ha has hsum hq450 v hv
  · intro l hl
    have hp := (hS l hl).1
    have : NeZero l := ⟨hp.ne_zero⟩
    have hres := (ZMod.natCast_eq_natCast_iff t (res l) l).mpr (T.property l hl)
    have hcrt : (t:ZMod l) = (large_residue n H a l hp (hS l hl).2).choose := by
      simpa [res,hl,ZMod.natCast_zmod_val] using hres
    have hm0 : (M:ZMod l) = 0 := (ZMod.natCast_eq_zero_iff M l).mpr
      (Finset.dvd_prod_of_mem (fun u : ℕ => u) hl)
    have hqc : (q:ZMod l) = a+450*(t:ZMod l) := by simp [q,hm0]
    apply transfer_large hsum hqc _ v hv
    rw [hcrt]
    exact (large_residue n H a l hp (hS l hl).2).choose_spec

end GapNinety

#print axioms GapNinety.forbidden_progression
#print axioms GapNinety.balanced_local_split
