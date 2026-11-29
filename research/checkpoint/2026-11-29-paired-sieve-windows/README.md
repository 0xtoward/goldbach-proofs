# 同时筛两侧时，1+3、1+2、1+1 分别需要什么界

贡献者 0xtoward。主站方向提案，供独立数学审查。[English summary and reproduction](#english-summary-and-reproduction)

对 $u\ge v\ge 2$，记 $J(u,v)$ 为下述性质成立的最小正整数 $J$。给定任何同奇偶的整数 $a,b$，在 $0\le i<J$ 中，至少有一个 $i$ 使 $a+i$ 没有 $\le u$ 的素因子，同时 $b+i$ 没有 $\le v$ 的素因子。取 $u=v=p_k$（第 $k$ 个素数），这就是 Ziller–Morack 的配对 Jacobsthal 函数 $h_2(k)$。最小值存在，可以对每个素数选择一个未被两侧禁用的剩余类，然后用中国剩余定理。模 2 时同奇偶条件保证只有一类被禁用。[Ziller–Morack 的定义、命题 3.2 与 3.5](https://arxiv.org/pdf/1706.00317)

## 一个同时适用于三个目标的判据

令 $P$ 是大于 $u$ 的第一个素数，$Q$ 是大于 $v$ 的第一个素数，$r\ge1$。若已知 $J(u,v)\le H$，并且

$$
H\le\min(P^2-2,Q^{r+1}-2),
$$

则**每个**满足下式的偶数 $N$ 都可表示为 $p+m$，其中 $p$ 是素数，$m\ge2$ 且 $\Omega(m)\le r$。

$$
H+3\le N\le P^2+Q^{r+1}-H-1 .
$$

**证明。** 令 $a=\max(2,N+1-Q^{r+1})$。这两个端点不等式恰好保证 $a,\ldots,a+H-1$ 都落在 $2\le t<P^2$ 且 $2\le N-t<Q^{r+1}$ 的交集中。用配对定义筛 $a+i$ 和 $a-N+i$，两者的差是偶数，且 $a-N+i=-(N-(a+i))$。留下的 $t$ 若为合数，至少是两个 $\ge P$ 的素数之积，与 $t<P^2$ 矛盾。若 $N-t$ 有 $r+1$ 个或更多素因子（按重数计），则 $N-t\ge Q^{r+1}$，也矛盾。

Lean 文件以严格小于下一素数的因子下界表述，包含配对到反射的转换和整个偶数区间结论。

## 只要求 1+1 时可放宽原猜想的一处界

Ziller–Morack 提出对每个 $k\ge3$ 有 $h_2(k)<p_k^2-p_k$，并推出强化版哥德巴赫和固定偶差的无穷素数对。对普通二元哥德巴赫，上一判据给出如下充分条件。对每个素数 $p\ge5$，假设

$$
J(p,p)\le (p+1)^2-3 .
$$

取 $q$ 为 $p$ 后的下一个素数，并令 $H(p)=(p+1)^2-3$。$q\ge p+2$ 给出 $H(p)+2\le q^2$，所以该层覆盖从 $(p+1)^2$ 起的偶数，直到 $2q^2-H(p)-1$。因为

$$
H(p)+H(q)+4\le 2q^2 ,
$$

右端至少为下一层的起点 $(q+1)^2$。这些区间从 36 连续覆盖至无穷。$4$ 到 $34$ 的偶数可逐个检查，故该条件推出全部 1+1。这里放宽的是一个已有的充分条件。**配对函数的这个新上界仍是假设**。这项推导只追求普通二元哥德巴赫。[原始充分条件见原文第 3 节](https://arxiv.org/pdf/1706.00317)

更一般地，只要选定的若干筛层给出的目标区间首尾相接，便可跳过中间的筛层。例如在一个趋于无穷的素数子序列上，若 $J(p,p)\le c\,p^2$，其中固定 $0<c<1$，并且相邻所选素数之比最终一致小于 $\sqrt{(2-c)/c}$（留固定余量），就能覆盖一切充分大的偶数。此时下端至多 $cp^2+O(1)$，上端至少 $(2-c)p^2-O(1)$。要从 4 开始则需将首段接到有限验证。这说明最坏情况估计可以只在部分筛层取得。

## 三种目标的假设强度

若大小两侧都取与 $N$ 成固定比例的范围，第一侧筛深约为 $N^{1/2}$，第二侧约为 $N^{1/(r+1)}$。例如选 $u=\lceil\sqrt N\rceil$，$v=\lceil N^{1/(r+1)}\rceil$，即可使用 $2,\ldots,N-2$ 的全部候选位置。因而一个形式为 $J(u,v)\ll u^a v^b$ 的假设，只要在相应筛深成立且 $a/2+b/(r+1)<1$，就足以给出每个充分大偶数的 $1+r$。这里 $a,b\ge0$。

作为一个**示例假设**，若在这些筛深有 $J(u,v)\ll_\varepsilon (uv)^{1+\varepsilon}$ 对每个 $\varepsilon>0$ 成立，则 1+3 用到 $1/2+1/4=3/4$，1+2 用到 $1/2+1/3=5/6$。两者都有幂次余量。对 1+1，两项之和等于 1，上述指数界无法判断。固定常数、相邻筛层的间距或更强的分布信息会起作用。这是同一个组合假设在三个目标之间的差别。

## 混合筛深的有限值

整数程序在 $u,v\ge3$ 时先处理 2 和 3。模 2 可排除一类，模 3 的最坏配置可排除两类。因此每 6 个位置只剩一个待处理的剩余类。其余素数与 6 互素，在这条等差数列上仍可任意选择禁用的剩余类。每个 $5\le\ell\le v$ 的素数有两个名额，每个 $v<\ell\le u$ 的素数有一个。任意这些选择都能同时用 CRT 指定 $a,b$。相同的两个禁用类只会减弱覆盖。若压缩后长度 $s$ 的区间能完全覆盖，而 $s+1$ 不能，则原函数恰为 $6(s+1)$。长度 $6s+5$ 的区间可以只有 $s$ 个待处理位置，而长度 $6(s+1)$ 的任一区间恰有 $s+1$ 个。[整数枚举程序](mixed_jacobsthal.py)

在 $u=23$ 的同一层做精确枚举，得到以下覆盖区间。所有的较小目标都早有更强的 1+1 计算验证。表中测试的是不同筛深所需的最坏连续覆盖长度。

| 目标 | 第二侧筛到 $v$ | $J(23,v)$ | 该层覆盖的整数区间（取偶数） |
|---|---:|---:|---:|
| 1+3 | 5 | 90 | $[93,3151]$ |
| 1+2 | 7 | 138 | $[141,2033]$ |
| 1+1 | 23 | 366 | $[369,1315]$ |

这里 $P=29$，三行的 $Q$ 分别为 7、11、29。对角线的已有计算见作者的后续说明。[Ziller–Morack 的计算](https://arxiv.org/abs/1706.03668)

## 下一条可独立复核的引理

给定一个长度为 $L$ 的整数区间，小素数每个允许禁用一类或两类。为“所有选择都至少留下一个位置”构造可在 Lean 重放的有限覆盖证书。首个目标取对角线素数 $p=79$，即验证 $J(79,79)\le6397$。经模 6 压缩，只需证明 $5,\dots,79$ 之间的素数各禁用两类时，不能盖满长度 1066 的区间。这一步以中国剩余定理及上面的模 6 换元为依据。证书要覆盖剩余类的所有选择。它将检验书面定理的一个筛层，统一估计仍须对无限多个筛层成立。

## English summary and reproduction

Ziller and Morack deduce binary Goldbach and a fixed-gap prime-pair theorem from their paired Jacobsthal conjecture. This proposal studies binary Goldbach alone. It allows $J(p,p)\le(p+1)^2-3$ for every prime $p\ge5$. The interval for each sieve depth overlaps the interval for the next prime. Lean checks that this hypothesis implies the repository's statement for every even $N\ge4$. The uniform bound on $J$ is open. The theorem also allows different sieve cutoffs on the two summands and counts prime factors with multiplicity.

The table reports a separate finite search over residue classes. The next target is a replayable certificate that no choice of two classes for each prime from 5 through 79 covers 1,066 consecutive positions. Such a certificate would establish one more finite instance of the sufficient bound. The published 2017 table ends at 73. [Ziller–Morack, Table 1](https://arxiv.org/pdf/1706.03668)

Run these commands from the repository root with its pinned Lean and Mathlib dependencies. The Lean file prints the axioms of the conditional theorem. The Python command uses only the standard library and should give 90, 138 and 366.

~~~sh
route=research/checkpoint/2026-11-29-paired-sieve-windows
python3 "$route/mixed_jacobsthal.py" 23,5 23,7 23,23
(cd lean && lake env lean "../$route/PairedWindows.lean")
~~~
