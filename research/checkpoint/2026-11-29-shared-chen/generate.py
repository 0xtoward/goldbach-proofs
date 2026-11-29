"""Write the Lean certificate for the first 2,097,152 targets to standard output."""

from collections.abc import Sequence
from itertools import count
from math import isqrt

TARGETS = 1 << 21
WORD_BITS = 256


def bit_mask(flags: Sequence[int]) -> int:
    words = bytearray((len(flags) + 7) // 8)
    for index, flag in enumerate(flags):
        if flag:
            words[index // 8] |= 1 << (index % 8)
    return int.from_bytes(words, "little")


def choose_supports() -> tuple[int, list[int]]:
    limit = 6 * TARGETS + 13
    prime = bytearray([1]) * (limit + 1)
    prime[:2] = bytes(2)
    for divisor in range(2, isqrt(limit) + 1):
        if prime[divisor]:
            start = divisor * divisor
            prime[start::divisor] = bytes((limit - start) // divisor + 1)

    def allowed(value: int) -> bool:
        return bool(prime[value]) or any(
            value % factor == 0 and prime[value // factor] for factor in (5, 7, 11)
        )

    left = bytearray(prime[6*i+5] and allowed(6*i+7) for i in range(TARGETS))
    right = [j for j in range(TARGETS) if left[j] and prime[6*j+11] and allowed(6*j+13)]
    right_flags = bytearray(TARGETS)
    for index in right:
        right_flags[index] = 1
    right_mask = bit_mask(right_flags)
    left_mask = bit_mask(left[:65536])
    target = (1 << TARGETS) - 1
    missing = target
    for index in right:
        missing &= ~(left_mask << index)
    while missing:
        pos = (missing & -missing).bit_length() - 1
        index = next(pos-j for j in reversed(right) if j <= pos and left[pos-j])
        left_mask |= 1 << index
        missing &= ~(right_mask << index)

    selected = []
    missing = target
    for index in right:
        covered = (left_mask << index) & missing
        if covered:
            selected.append(index)
            missing ^= covered
        if not missing:
            break
    if missing:
        raise ValueError("The selected supports do not cover every target")
    return left_mask, selected


def emit_certificate(left: int, right: list[int]) -> None:
    print("import FiniteWitnesses\n\nnamespace ChenFinite")
    print("set_option maxRecDepth 16000\nset_option maxHeartbeats 3000000")
    chunks = (left.bit_length() + WORD_BITS - 1) // WORD_BITS
    chunks = 1 << (chunks - 1).bit_length()
    for index in range(chunks):
        bits = (left >> (index * WORD_BITS)) & ((1 << WORD_BITS) - 1)
        name = f"w0_{index}"
        print(f"private def {name} : ℕ := {hex(bits)}")
        proof = (f"checkWord_sound _ {WORD_BITS} _ _ (by decide)" if bits
                 else f"by simp [{name}, GoodMask]")
        print(f"private theorem h0_{index} : GoodMask leftCheck {index*WORD_BITS} {name} := {proof}")
    level = 0
    while chunks > 1:
        width = WORD_BITS << level
        for index in range(chunks // 2):
            parent = f"{level+1}_{index}"
            low, high = f"{level}_{2*index}", f"{level}_{2*index+1}"
            print(f"private def w{parent} : ℕ := w{low} ||| (w{high} <<< {width})")
            print(f"private theorem h{parent} : GoodMask leftCheck {index*2*width} w{parent} :="
                  f" combineMask (len := {width}) h{low} h{high}")
        chunks //= 2
        level += 1
    print(f"private def maskLiteral : ℕ := {hex(left)}")
    print(f"private theorem literalGood : GoodMask leftCheck 0 maskLiteral := h{level}_0")

    nodes = count()

    def emit_shifts(offsets: list[int]) -> int:
        node = next(nodes)
        start = offsets[0]
        if len(offsets) <= 24:
            deltas = [index - start for index in offsets]
            print(f"private def s{node} : Shifts := .leaf {deltas}")
            print(f"private theorem g{node} : s{node}.valid {start} = true := by decide")
        else:
            mid = len(offsets) // 2
            low = emit_shifts(offsets[:mid])
            high = emit_shifts(offsets[mid:])
            print(f"private def s{node} : Shifts := .join {offsets[mid]-start} s{low} s{high}")
            print(f"private theorem g{node} : s{node}.valid {start} = true := by "
                  f"change (s{low}.valid {start} && s{high}.valid {offsets[mid]}) = true; "
                  f"simp only [g{low},g{high}, Bool.true_and]")
        return node

    root = emit_shifts(right)
    print(f"theorem through_{TARGETS} : ∀ m, 1 ≤ m → m ≤ {TARGETS} → "
          f"StrongRepresentation m ∧ Representation m := tree_coverage literalGood g{root} (by decide)")
    print(f"end ChenFinite\n\n#print axioms ChenFinite.through_{TARGETS}")


if __name__ == "__main__":
    emit_certificate(*choose_supports())
