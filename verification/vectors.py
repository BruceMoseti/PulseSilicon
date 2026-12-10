"""A book reference that recomputes exposure instead of maintaining a delta."""

import random


def probes(seed=42, count=70_000):
    rng = random.Random(seed)
    sizes = [0] * 8
    expected = accepted = 0
    for index in range(count):
        slot, size = rng.randrange(8), rng.randrange(256)
        case = index % 113
        seq, status = expected, 0
        if case == 0:
            seq, status = (expected + 4) & 0xffff, 1
        elif case == 1:
            slot, status = 8, 2
        elif case == 2 and accepted:
            seq, status = (expected - 1) & 0xffff, 3
        else:
            sizes[slot] = size
            expected = (expected + 1) & 0xffff
            accepted += 1
        net = sum((100 + i) * q * (1 if i < 4 else -1) for i, q in enumerate(sizes))
        request = (size << 24) | (slot << 16) | seq
        reply = ((net & 0xffffff) << 24) | (status << 16) | seq
        yield request, reply


if __name__ == "__main__":
    for request, reply in probes():
        print(f"{request:08x} {reply:012x}")
