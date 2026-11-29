"""Exact mixed paired Jacobsthal values for small sieve cutoffs, using only integers."""

from functools import cache
from itertools import combinations
from math import isqrt
from sys import argv


def primes_through(u):
    return [p for p in range(2, u + 1) if all(p % d for d in range(2, isqrt(p) + 1))]


def can_cover(length, quotas):
    """Can these residue classes cover [0,length) in the compressed progression?"""
    full = (1 << length) - 1
    if length == 0:
        return True
    rows = []
    singles = 0
    for p, quota in quotas:
        if p >= length:
            singles += quota
            continue
        masks = [sum(1 << j for j in range(i, length, p)) for i in range(p)]
        options = masks if quota == 1 else [a | b for a, b in combinations(masks, 2)]
        rows.append((quota, options))
    guaranteed = [singles] * (len(rows) + 1)
    for i in reversed(range(len(rows))):
        guaranteed[i] = guaranteed[i+1] + rows[i][0]

    @cache
    def search(i, uncovered):
        count = uncovered.bit_count()
        if count <= guaranteed[i]:
            return True
        if i == len(rows):
            return False
        capacity = singles
        for _, options in rows[i:]:
            capacity += max((uncovered & mask).bit_count() for mask in options)
        if capacity < count:
            return False
        left = {uncovered & ~mask for mask in rows[i][1]}
        return any(search(i+1, rest) for rest in sorted(left, key=int.bit_count))

    return search(0, full)


def jacobsthal(u, v):
    if not 3 <= v <= u:
        raise ValueError("requires u >= v >= 3")
    quotas = [(p, 2 if p <= v else 1) for p in primes_through(u) if p >= 5]
    lo, hi = 0, 1
    while can_cover(hi, quotas):
        lo, hi = hi, hi*2
    while hi-lo > 1:
        mid = (lo+hi)//2
        if can_cover(mid, quotas):
            lo = mid
        else:
            hi = mid
    return 6*hi


if __name__ == "__main__":
    for spec in argv[1:]:
        u, v = map(int, spec.split(","))
        print(f"J({u},{v}) = {jacobsthal(u,v)}", flush=True)
