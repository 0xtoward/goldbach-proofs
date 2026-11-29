import Mathlib

namespace ChenFinite

set_option maxRecDepth 20000
set_option maxHeartbeats 1200000

def allDivide (d : ℕ) : ℕ → Bool
  | 0 => true
  | k+1 => d % (k+1) == 0 && allDivide d k

theorem allDivide_spec {d b : ℕ} (h : allDivide d b = true) :
    ∀ k, 0 < k → k ≤ b → k ∣ d := by
  induction b with
  | zero => omega
  | succ b ih =>
    simp only [allDivide, Bool.and_eq_true, beq_iff_eq] at h
    intro k hk hkb
    rcases Nat.eq_or_lt_of_le hkb with rfl | hl
    · exact Nat.dvd_of_mod_eq_zero h.1
    · exact ih h.2 k hk (by omega)

theorem prime_of_gcd {d b n : ℕ} (hd : allDivide d b = true)
    (hn : 2 ≤ n) (hn2 : n ≤ b^2) (hg : n.gcd d = 1) : n.Prime := by
  by_contra h
  have hmp := Nat.minFac_prime (show n ≠ 1 by omega)
  have hsq := Nat.minFac_sq_le_self (by omega : 0 < n) h
  have hmb : n.minFac ≤ b := by nlinarith only [hsq,hn2]
  have hdiv := Nat.dvd_gcd (Nat.minFac_dvd n) (allDivide_spec hd _ hmp.pos hmb)
  rw [hg, Nat.dvd_one] at hdiv
  exact hmp.ne_one hdiv

def d8 : ℕ := 0x348
theorem d8_checked : allDivide d8 8 = true := by decide

def d64 : ℕ := 0x3d1f2c035c8f1736f93d040
theorem d64_checked : allDivide d64 64 = true := by decide

def d4096 : ℕ := 0x189519ba3a3d2b189e0fd0b76d64af2d82140c50ec5cec70e8aafaa4472571d18850c5e93f1639efff0e8aaab7bafe54ed85a04ceed7cdd164d1c96f3359986786f68dc17f49e7513a5b1210540706e0b98cb204d57245470705cd5e2c4cd2731da544d9d2ced20dbfac45f066dba95185f02e0c395428e0ff07ab633eb7260e671dbd428b1af6aba32e61d8f6e72ea56bb267201dd1383ccf1503d5a84a408d2bd6876ebca88e0ccf8927d8c533a253e416df987fd2447b8761fb8c1d5a54575502956c6b04b47472a2af7891cb92f7b304b35f067add04ba73d0662b77ddbfecd645f647dd739194bcee67c356e7054871bf3fe4bdea1a46890510373df5f5f3c58d7f06983dba571364ab213e04af6c27f4f348ded926d61922bf38183c7bdb13bd34f5a5220a431a04aa9fbcb2f1f23cf519d803317e0272d8526c0914f6924acffd7db19d3c641ae57d96558d063ee4544190af9bc4c306a39255b2af6a40d7319079f1b32aef8e9a6f1b395cedbb2712b1e1656bec685085d2060f4cd157223febf961d5022d1da9359519224fd40f1c898e5cd6ad67058a6407ea96a9ad837a4e3f002220a852dca78c75df803b0dbd4d59c4439c7f2d6190ade51f3492d9655b546f3e856bc6e3740db522c0c158377b7661ca4472afc633b6963bcbc97cac03eb5d61fb1e03f80b4b9f9880fa00b23599cc083fcce2fb74f13141d0649cf114bff5660c854359c8c6385eec39c0f105c3527c7065c29d5aa362c33e9e35289cc7a77fb17885df0201609789b7ba7251efdc131b9f4c36897d9a375201b126d7326717c5a86e20bacc55b0354a13cbe361ae65cb6a88f46ca5d6455a40a687ebd12732f9ecb0c8ca6a7dd3e12d4377c7f9da93e5036e6d3f4992288c2db97bf024da75b07d87152155d101fbd2e235b8f7ce6f1c422bec693786f86ddda2eee1116b05e2d6bc9b12ce167ce6950075a170dfbcc855b154ec2e1a26a97a3267c0bfed32a0a267708d5714885ec9982080144d88b5973117bd9a016f3a5891639000
theorem d4096_checked : allDivide d4096 4096 = true := by decide

def primeCheck (n : ℕ) : Bool :=
  if n ≤ 8 then n == 2 || n == 3 || n == 5 || n == 7
  else if n ≤ 64 then n.gcd d8 == 1
  else if n ≤ 4096 then n.gcd d64 == 1
  else decide (n ≤ 4096^2) && n.gcd d4096 == 1

theorem primeCheck_sound {n : ℕ} (hc : primeCheck n = true) : n.Prime := by
  unfold primeCheck at hc
  split at hc
  · simp only [Bool.or_eq_true, beq_iff_eq] at hc
    rcases hc with ((rfl | rfl) | rfl) | rfl <;> decide
  split at hc
  · exact prime_of_gcd d8_checked (by omega) (by norm_num at *; omega) (beq_iff_eq.mp hc)
  split at hc
  · exact prime_of_gcd d64_checked (by omega) (by norm_num at *; omega) (beq_iff_eq.mp hc)
  · simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at hc
    exact prime_of_gcd d4096_checked (by omega) hc.1 hc.2

def almostCheck (s : ℕ) : Bool :=
  primeCheck s || [5,7,11].any (fun r => s%r == 0 && primeCheck (s/r))

theorem almostCheck_sound {s : ℕ} (hs : almostCheck s = true) :
    s.primeFactorsList.length ≤ 2 := by
  simp only [almostCheck, Bool.or_eq_true, List.any_eq_true, Bool.and_eq_true, beq_iff_eq] at hs
  rcases hs with hp | ⟨r,hr,hd,hq⟩
  · rw [Nat.primeFactorsList_prime (primeCheck_sound hp)]
    simp
  · have hp : r.Prime := by
      simp at hr
      rcases hr with rfl|rfl|rfl <;> decide
    have hquot := primeCheck_sound hq
    have heq := Nat.mul_div_cancel' (Nat.dvd_of_mod_eq_zero hd)
    have hperm := (Nat.perm_primeFactorsList_mul hp.ne_zero hquot.ne_zero).length_eq
    rw [Nat.primeFactorsList_prime hp, Nat.primeFactorsList_prime hquot, heq] at hperm
    simpa using hperm.le

def leftCheck (i : ℕ) := primeCheck (6*i+5) && almostCheck (6*i+7)
def rightCheck (j : ℕ) := leftCheck j && primeCheck (6*j+11) && almostCheck (6*j+13)

end ChenFinite

namespace ChenFinite

def GoodMask (F : ℕ → Bool) (offset w : ℕ) : Prop :=
  ∀ k, w.testBit k = true → F (offset+k) = true

def checkWord (F : ℕ → Bool) : ℕ → ℕ → ℕ → Bool
  | 0, _, w => w == 0
  | b+1, off, w =>
    (!w.testBit 0 || F off) && checkWord F b (off+1) (w >>> 1)

theorem checkWord_sound (F : ℕ → Bool) (b off w : ℕ)
    (h : checkWord F b off w = true) : GoodMask F off w := by
  induction b generalizing off w with
  | zero =>
    simp only [checkWord, beq_iff_eq] at h
    subst w
    simp [GoodMask]
  | succ b ih =>
    simp only [checkWord, Bool.and_eq_true] at h
    intro k hk
    cases k with
    | zero => simpa [hk] using h.1
    | succ k =>
      have hk' : (w >>> 1).testBit k = true := by
        simpa [Nat.testBit_shiftRight, Nat.add_comm] using hk
      simpa [Nat.add_assoc, Nat.add_comm 1 k] using ih (off+1) (w >>> 1) h.2 k hk'

theorem combineMask {F : ℕ → Bool} {off len a b : ℕ}
    (ha : GoodMask F off a) (hb : GoodMask F (off+len) b) :
    GoodMask F off (a ||| (b <<< len)) := by
  intro k hk
  simp only [Nat.testBit_or, Bool.or_eq_true, Nat.testBit_shiftLeft, Bool.and_eq_true,
    decide_eq_true_eq] at hk
  rcases hk with h|⟨h,hb'⟩
  · exact ha k h
  · have := hb (k-len) hb'
    rwa [show off+len+(k-len)=off+k by omega] at this

def translateMask (p : ℕ) : List ℕ → ℕ
  | [] => 0
  | j :: js => (p <<< j) ||| translateMask p js

theorem translateMask_sound {p k : ℕ} {js : List ℕ}
    (h : (translateMask p js).testBit k = true) :
    ∃ j ∈ js, ∃ i, p.testBit i = true ∧ i+j=k := by
  induction js with
  | nil => simp [translateMask] at h
  | cons j js ih =>
    simp only [translateMask, Nat.testBit_or, Bool.or_eq_true, Nat.testBit_shiftLeft,
      Bool.and_eq_true, decide_eq_true_eq] at h
    rcases h with ⟨hle,hi⟩ | h
    · exact ⟨j,List.mem_cons_self,k-j,hi,by omega⟩
    · obtain ⟨r,hr,i,hi,heq⟩ := ih h
      exact ⟨r,List.mem_cons_of_mem _ hr,i,hi,heq⟩

def Representation (m : ℕ) : Prop :=
  ∃ p q : ℕ, p.Prime ∧ q.Prime ∧ (q+6).Prime ∧ p+q=6*m+4 ∧
    (p+2).primeFactorsList.length ≤ 2 ∧ (q+2).primeFactorsList.length ≤ 2 ∧
    (q+8).primeFactorsList.length ≤ 2

theorem witness_sound {i j m : ℕ} (hl : leftCheck i = true)
    (hr : rightCheck j = true) (hm : i+j+1=m) : Representation m := by
  simp only [leftCheck,rightCheck,Bool.and_eq_true] at hl hr
  exact ⟨6*i+5,6*j+5,primeCheck_sound hl.1,primeCheck_sound hr.1.1.1,
    primeCheck_sound hr.1.2,by omega,almostCheck_sound hl.2,almostCheck_sound hr.1.1.2,
    almostCheck_sound hr.2⟩

theorem coverage {p bound : ℕ} {js : List ℕ}
    (hl : GoodMask leftCheck 0 p) (hr : js.all rightCheck = true)
    (hc : translateMask p js % (1 <<< bound) = (1 <<< bound)-1) :
    ∀ m, 1 ≤ m → m ≤ bound → Representation m := by
  intro m hm hmb
  simp only [Nat.shiftLeft_eq, one_mul] at hc
  have hbit := congrArg (fun n : ℕ => n.testBit (m-1)) hc
  simp only [Nat.testBit_mod_two_pow, Nat.testBit_two_pow_sub_one] at hbit
  have hk : m-1 < bound := by omega
  simp only [decide_eq_true hk, Bool.true_and] at hbit
  obtain ⟨j,hj,i,hi,h⟩ := translateMask_sound hbit
  exact witness_sound (by simpa using hl i hi) ((List.all_eq_true.mp hr) j hj) (by omega)

end ChenFinite

namespace ChenFinite

inductive Shifts where
  | leaf (indices : List ℕ)
  | join (gap : ℕ) (left right : Shifts)

def Shifts.valid (offset : ℕ) : Shifts → Bool
  | .leaf js => js.all (fun j => rightCheck (offset+j))
  | .join g l r => l.valid offset && r.valid (offset+g)

def Shifts.mask (p : ℕ) : Shifts → ℕ
  | .leaf js => translateMask p js
  | .join g l r => l.mask p ||| (r.mask p <<< g)

theorem Shifts.sound (s : Shifts) {offset p k : ℕ} (hv : s.valid offset = true)
    (hk : (s.mask p).testBit k = true) :
    ∃ i j, p.testBit i = true ∧ rightCheck (offset+j) = true ∧ i+j=k := by
  induction s generalizing offset k with
  | leaf js =>
    obtain ⟨j,hj,i,hi,h⟩ := translateMask_sound hk
    exact ⟨i,j,hi,List.all_eq_true.mp hv j hj,h⟩
  | join g l r il ir =>
    simp only [Shifts.valid,Bool.and_eq_true] at hv
    simp only [Shifts.mask,Nat.testBit_or,Bool.or_eq_true,Nat.testBit_shiftLeft,
      Bool.and_eq_true,decide_eq_true_eq] at hk
    rcases hk with h | ⟨hg,h⟩
    · exact il hv.1 h
    · obtain ⟨i,j,hi,hj,he⟩ := ir hv.2 h
      exact ⟨i,g+j,hi,by simpa [Nat.add_assoc] using hj,by omega⟩

def SmallFactor (s : ℕ) : Prop :=
  s.Prime ∨ ∃ r ∈ ({5,7,11}:Finset ℕ), ∃ t, t.Prime ∧ s=r*t

theorem smallFactor_of_check {s : ℕ} (h : almostCheck s = true) : SmallFactor s := by
  simp only [almostCheck,Bool.or_eq_true,List.any_eq_true,Bool.and_eq_true,beq_iff_eq] at h
  rcases h with h | ⟨r,hr,hd,hp⟩
  · exact Or.inl (primeCheck_sound h)
  · exact Or.inr ⟨r,by simpa using hr,s/r,primeCheck_sound hp,
      (Nat.mul_div_cancel' (Nat.dvd_of_mod_eq_zero hd)).symm⟩

def StrongRepresentation (m : ℕ) : Prop :=
  ∃ p q : ℕ, p.Prime ∧ q.Prime ∧ (q+6).Prime ∧ p+q=6*m+4 ∧
    SmallFactor (p+2) ∧ SmallFactor (q+2) ∧ SmallFactor (q+8)

theorem tree_coverage {p bound : ℕ} {s : Shifts}
    (hl : GoodMask leftCheck 0 p) (hr : s.valid 0 = true)
    (hc : s.mask p % (1 <<< bound) = (1 <<< bound)-1) :
    ∀ m, 1 ≤ m → m ≤ bound → StrongRepresentation m ∧ Representation m := by
  intro m hm hmb
  simp only [Nat.one_shiftLeft] at hc
  have hbit := congrArg (fun n : ℕ => n.testBit (m-1)) hc
  have hk : m-1 < bound := by omega
  simp only [Nat.testBit_mod_two_pow, Nat.testBit_two_pow_sub_one, decide_eq_true hk,
    Bool.true_and] at hbit
  obtain ⟨i,j,hi,hj,heq⟩ := s.sound hr hbit
  have hleft : leftCheck i = true := by simpa using hl i hi
  have hright : rightCheck j = true := by simpa using hj
  refine ⟨?_,witness_sound hleft hright (by omega)⟩
  simp only [leftCheck,rightCheck,Bool.and_eq_true] at hleft hright
  exact ⟨6*i+5,6*j+5,primeCheck_sound hleft.1,primeCheck_sound hright.1.1.1,
    primeCheck_sound hright.1.2,by omega,smallFactor_of_check hleft.2,
    smallFactor_of_check hright.1.1.2,smallFactor_of_check hright.2⟩

end ChenFinite

namespace ChenFinite
set_option maxRecDepth 25000
set_option maxHeartbeats 1500000

private theorem dvd_fact8 : d8 ∣ Nat.factorial 8 :=
  Nat.dvd_of_mod_eq_zero (by decide)
private theorem dvd_fact64 : d64 ∣ Nat.factorial 64 :=
  Nat.dvd_of_mod_eq_zero (by decide)
private theorem dvd_fact4096 : d4096 ∣ Nat.factorial 4096 :=
  Nat.dvd_of_mod_eq_zero (by decide)

private theorem gcd_small {n b d : ℕ} (hn : n.Prime) (h : b < n) (hd : d ∣ b.factorial) :
    n.gcd d = 1 :=
  hn.coprime_iff_not_dvd.mpr (fun hnD => h.not_ge (hn.dvd_factorial.mp (dvd_trans hnD hd)))

theorem primeCheck_complete {n : ℕ} (hn : n.Prime) (bound : n ≤ 4096^2) : primeCheck n = true := by
  unfold primeCheck
  split
  · have ht := hn.two_le
    interval_cases n <;> norm_num at *
  split
  · apply beq_iff_eq.mpr
    exact gcd_small hn (by omega) dvd_fact8
  split
  · apply beq_iff_eq.mpr
    exact gcd_small hn (by omega) dvd_fact64
  · simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq]
    exact ⟨bound,gcd_small hn (by omega) dvd_fact4096⟩

def small57 (s : ℕ) : Prop :=
  s.Prime ∨ ∃ r ∈ ({5,7}:Finset ℕ), ∃ t, t.Prime ∧ s=r*t

def check57 (s : ℕ) : Bool :=
  primeCheck s || (s%5==0 && primeCheck (s/5)) || (s%7==0 && primeCheck (s/7))

theorem check57_complete {s : ℕ} (hs : small57 s) (bound : s ≤ 4096^2) :
    check57 s = true := by
  rcases hs with h | ⟨r,hr,t,ht,rfl⟩
  · simp [check57,primeCheck_complete h bound]
  · simp only [Finset.mem_insert,Finset.mem_singleton] at hr
    rcases hr with rfl|rfl
    all_goals
      have ht' := primeCheck_complete ht (by omega)
      simp [check57,ht']

def test57 (n p : ℕ) : Bool :=
  let q:=n-p
  primeCheck p && primeCheck q && primeCheck (q+6) &&
  check57 (p+2) && check57 (q+2) && check57 (q+8)

def search (f : ℕ → Bool) : ℕ → ℕ → Bool
  | 0, lo => f lo
  | h+1, lo => search f h lo || search f h (lo + 2^h)

theorem search_complete (f : ℕ → Bool) (h lo k : ℕ)
    (hlo : lo ≤ k) (hhi : k < lo+2^h) (hf : f k = true) : search f h lo = true := by
  induction h generalizing lo with
  | zero =>
    simp only [pow_zero] at hhi
    have he : k = lo := by omega
    simpa [search,he] using hf
  | succ h ih =>
    rw [search,Bool.or_eq_true]
    rw [pow_succ] at hhi
    by_cases hk : k < lo+2^h
    · exact Or.inl (ih lo hlo hk)
    · exact Or.inr (ih (lo+2^h) (by omega) (by omega))

def phase57 (n : ℕ) : Prop :=
  ∃ p q : ℕ, p.Prime ∧ q.Prime ∧ (q+6).Prime ∧ p+q=n ∧
    small57 (p+2) ∧ small57 (q+2) ∧ small57 (q+8)

private theorem no_phase_of_search {n : ℕ} (hn : n < 2^15)
    (h : search (test57 n) 15 0 = false) : ¬ phase57 n := by
  rintro ⟨p,q,hp,hq,hq6,hs,hp2,hq2,hq8⟩
  have ht : test57 n p = true := by
    have heq : n-p=q := by omega
    simp only [test57,heq,Bool.and_eq_true]
    exact ⟨⟨⟨⟨⟨primeCheck_complete hp (by omega),primeCheck_complete hq (by omega)⟩,
      primeCheck_complete hq6 (by omega)⟩,check57_complete hp2 (by omega)⟩,
      check57_complete hq2 (by omega)⟩,check57_complete hq8 (by omega)⟩
  have := search_complete _ 15 0 p (by omega) (by omega) ht
  simp_all

theorem two_misses : ¬phase57 17476 ∧ ¬phase57 22006 :=
  ⟨no_phase_of_search (by decide) (by decide),no_phase_of_search (by decide) (by decide)⟩

end ChenFinite

#print axioms ChenFinite.two_misses
