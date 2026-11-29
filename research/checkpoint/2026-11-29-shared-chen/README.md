# Fixed shifts with a shared Chen prime

For a natural number x, write C(x) when x is prime and x+2 has at most two prime factors counted with multiplicity. A representation at gap H consists of n=p+q with C(p), C(q) and C(q+H). Then n and n+H share the summand p. The existing Goldbach task asks for a power saving in the number of exceptions at H=6 and n≡4 modulo 6. [Task and frozen statement](https://www.goldbach.tech/api/task?lemma=L-goldbach-chen-common-prime-two-targets)

## Where the target restriction matters

Every n=90t+2 fails at gap 6. In the nine residue classes 2, 14, 20, 26, 38, 44, 56, 74 and 86 modulo 90, every representation uses 3, 7 or 13 as one of the two summands. For example, if 9 or 15 divides x+2 for a Chen prime x, the bound on the number of factors forces x=7 or x=13. In these classes there are at most 3π(90Y) represented targets up to 90Y. Among all even targets the lower asymptotic density of exceptions is at least 1/5. [GapSix.lean](GapSix.lean)

The shift itself has a local threshold. For every H with 90∤H there is an infinite progression of even targets with no representation. For 90|H, let S be any finite set of primes ≥7. For every even n≥2700∏S one can choose n=p+q with both summands in [n/3,2n/3]. Form six integers from p, q, q+H and the three numbers p+2, q+2, q+H+2. For each of the last three divide by 3 if possible, otherwise by 5 if possible, otherwise by 1. All six resulting integers are coprime to 30 and avoid every prime in S. Thus 90 is the least positive gap that passes all these finite local tests for every sufficiently large even target. Primality of the surviving integers remains open. [AdmissibleGaps.lean](AdmissibleGaps.lean)

## Finite proof at the original gap

Every n=6m+4 with 1≤m≤2,097,152 has a gap-6 representation. In each witness p+2, q+2 and q+8 is prime or equals a prime times one of 5, 7, 11. If the allowed multipliers are only 5 and 7, the targets 17,476 and 22,006 have no representation of this form. Allowing 11 gives 17,476=17,033+443 and 22,006=5,519+16,487. The largest certified target is 12,582,916. [Finite proof and exclusions](FiniteWitnesses.lean) · [Certificate](Certificate.lean)

The certificate records indices i and j for p=6i+5 and q=6j+5. Lean checks primality and the factor conditions at each selected index. It then checks that their sums cover every m−1 in the claimed interval. There are 6,552 left indices and 4,832 right indices. The proof uses exact natural-number arithmetic.

## Next estimate on the exceptions route

First study the count of q in [X,2X] with q≡5 modulo 6 and C(q), C(q+6). A concrete open lower bound to test is cX/(log X)⁴ for an absolute c>0 and all sufficiently large X. This estimate would supply candidate pairs. To reach the existing task, one must also control which targets n admit the third Chen prime n−q.

For example, let R(n) count q≤n satisfying all three Chen conditions at gap 6. Set M=cX/(log X)⁶. One sufficient estimate is a bound of K X^(1−δ) M² for the sum of max(0,M−R(n))² over X≤n≤2X, n≡4 modulo 6, with fixed c,K,δ>0 and δ<1. Each missing target contributes M², so this estimate implies the frozen exception bound. Individual representations at n and n+6 give no bound for their intersection.

Grimmelt and Teräväinen prove a power saving for sums of two Chen primes. Their Theorem 1.1 allows the two targets to use independent summands. PR 4594 studies two prime summands and two shifted almost-primes. The shared-summand task also requires q+6 to be prime and q+8 to have at most two factors. The finite proof and the local tests here are inputs for reviewing this direction. [Grimmelt–Teräväinen, Theorem 1.1](https://arxiv.org/html/2508.16400v2#S1) · [Related four-form calculation](https://github.com/CGandGameEngineLearner/goldbach-proofs/pull/4594)

## 中文摘要

在 n=p+q 的表示中，同时要求 p、q、q+H 是陈氏素数。H=6 时，每个 90t+2 都失败，全部偶数上的例外下密度至少为 1/5。若要求所有充分大偶数都通过任一给定的有限素数筛，最小正间距是 90。原题限定 n≡4 (mod 6)。这个类的前 2,097,152 个目标各有间距 6 的证书，三个移位数都允许至多一个额外小素因子。下一步先估计 q 和 q+6 这对陈氏素数的数量，再估计哪些目标同时满足 n−q 也是陈氏素数。原题的渐近例外界仍待证明。[中文研究路线](https://www.goldbach.tech/?lang=zh#route=exceptions) · [English research route](https://www.goldbach.tech/?lang=en#route=exceptions)

## Reproduce

From the repository root, use the project's pinned Lean and mathlib dependencies. The following command checks all four source files and prints the axioms of each main result.

```sh
sh research/checkpoint/2026-11-29-shared-chen/check.sh
```

To regenerate the finite certificate and compare it byte for byte, run these commands from this checkpoint directory. Python is optional for proof checking.

```sh
python3 generate.py > /tmp/shared-chen-certificate.lean
cmp Certificate.lean /tmp/shared-chen-certificate.lean
```
