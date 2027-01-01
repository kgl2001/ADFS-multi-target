#!/usr/bin/env python3
"""lzpack.py - pack a 16K sideways ROM image for the 6502 unpacker (unpack.inc)

The packed data is one stream: control bits, taken 8 at a time from a byte of
the stream (most significant first), mixed with whole bytes (literals and
offset low bytes), taken in the order the unpacker needs them.

    0                         a literal: the next stream byte
    1 G(L-1) G(H+1) lo        a copy of L bytes (2-255) from D+1 bytes back,
                              where D = H*256 + lo (D+1 = 1-16384)

G(v) is Elias gamma (v >= 1): k zero bits, then v's k+1 significant bits from
the top (so a 1 first).  Copies may overlap.  The unpacker stops when it has
written 16K (at &C000).  The parse is optimal for this format.

    lzpack.py pack <in> <out>                 pack a 16K image, and check it
    lzpack.py embed <image> <rom> <dbg> <sym> [<end>]
                                              pack <image> into <rom> at
                                              symbol <sym> (from ld65 --dbgfile),
                                              ending before symbol <end> if given
    lzpack.py copy <image> <rom> <dbg> <from> <to> <n>
                                              copy n bytes of <image> at symbol
                                              <from> into <rom> at <to>
"""
import sys

MAXLEN = 255


def gam(v):
    return 2 * v.bit_length() - 1


def offcost(d):
    return gam(((d - 1) >> 8) + 1) + 8


def pack(data):
    n = len(data)
    heads = {}
    INF = 1 << 40
    # for each position: list of (maxlen, dist), cheapest offsets first, each
    # longer than the one before (a dearer offset is only worth it if longer)
    cands = []
    for i in range(n):
        key = data[i:i + 2]
        lst = heads.setdefault(key, [])
        c = []
        if len(key) == 2:
            lim = min(MAXLEN, n - i)
            bestl = 1
            besth = -1
            for j in reversed(lst[-3000:]):
                d = i - j
                if d > 16384:
                    break
                if data[j + bestl] != data[i + bestl] if i + bestl < n else True:
                    continue
                l = 0
                while l < lim and data[j + l] == data[i + l]:
                    l += 1
                if l > bestl:
                    h = (d - 1) >> 8
                    if c and h == besth:
                        c[-1] = (l, d)
                    else:
                        c.append((l, d))
                    besth = h
                    bestl = l
                    if l == lim:
                        break
        cands.append(c)
        lst.append(i)
    best = [INF] * (n + 1)
    choice = [None] * (n + 1)
    best[n] = 0
    for i in range(n - 1, -1, -1):
        b = 9 + best[i + 1]
        ch = None
        lo = 2
        for (ml, d) in cands[i]:
            oc = 1 + offcost(d)
            for l in range(lo, ml + 1):
                v = oc + gam(l - 1) + best[i + l]
                if v < b:
                    b = v
                    ch = (l, d)
            lo = ml + 1
        best[i] = b
        choice[i] = ch
    # write it out
    out = bytearray()
    bitpos = [None, 0]          # index of current control byte, bits used

    def bit(v):
        if bitpos[0] is None or bitpos[1] == 8:
            bitpos[0] = len(out)
            bitpos[1] = 0
            out.append(0)
        if v:
            out[bitpos[0]] |= 0x80 >> bitpos[1]
        bitpos[1] += 1

    def gamma(v):
        k = v.bit_length() - 1
        for _ in range(k):
            bit(0)
        for s in range(k, -1, -1):
            bit((v >> s) & 1)

    i = 0
    while i < n:
        ch = choice[i]
        if ch is None:
            bit(0)
            out.append(data[i])
            i += 1
        else:
            l, d = ch
            bit(1)
            gamma(l - 1)
            gamma(((d - 1) >> 8) + 1)
            out.append((d - 1) & 0xFF)
            i += l
    return bytes(out)


def unpack(p, n):
    out = bytearray()
    pos = [0]
    bits = [0, 0]               # value, bits left

    def byte():
        v = p[pos[0]]
        pos[0] += 1
        return v

    def bit():
        if bits[1] == 0:
            bits[0] = byte()
            bits[1] = 8
        bits[1] -= 1
        return (bits[0] >> bits[1]) & 1

    def gamma():
        k = 0
        while not bit():
            k += 1
        v = 1
        for _ in range(k):
            v = v * 2 + bit()
        return v

    while len(out) < n:
        if not bit():
            out.append(byte())
        else:
            l = gamma() + 1
            h = gamma() - 1
            d = h * 256 + byte() + 1
            for _ in range(l):
                out.append(out[-d])
    return bytes(out)


def symbol(dbg, name):
    for line in open(dbg):
        if line.startswith('sym') and ('name="%s"' % name) in line:
            for f in line.strip().split(','):
                if f.startswith('val='):
                    return int(f[4:], 16)
    sys.exit("lzpack: symbol %s not found in %s" % (name, dbg))


def packed(path):
    d = open(path, 'rb').read()
    if len(d) != 0x4000:
        sys.exit("lzpack: %s isn't 16K" % path)
    p = pack(d)
    if unpack(p, len(d)) != d:
        sys.exit("lzpack: internal error, %s doesn't unpack" % path)
    return p


def main():
    a = sys.argv[1:]
    if a[0] == 'pack':
        p = packed(a[1])
        open(a[2], 'wb').write(p)
        print("lzpack: %s packed to %d bytes" % (a[1], len(p)))
    elif a[0] == 'copy':
        img = open(a[1], 'rb').read()
        rom = bytearray(open(a[2], 'rb').read())
        f = symbol(a[3], a[4]) - 0x8000
        t = symbol(a[3], a[5]) - 0x8000
        n = int(a[6], 0)
        if any(rom[t:t + n]):
            sys.exit("lzpack: %s isn't empty at %s" % (a[2], a[5]))
        rom[t:t + n] = img[f:f + n]
        open(a[2], 'wb').write(rom)
    elif a[0] == 'embed':
        img = open(a[1], 'rb').read()
        if img[7] + 4 > 64:         # SWRLoad.asm compares the first 64 bytes
            sys.exit("lzpack: %s's header is too long" % a[1])
        p = packed(a[1])
        rom = bytearray(open(a[2], 'rb').read())
        at = symbol(a[3], a[4]) - 0x8000
        end = symbol(a[3], a[5]) - 0x8000 if len(a) > 5 else len(rom)
        if at + len(p) > end:
            sys.exit("lzpack: %s packed is %d bytes, but only %d free in %s"
                     % (a[1], len(p), end - at, a[2]))
        if any(rom[at:end]):
            sys.exit("lzpack: %s isn't empty from %s" % (a[2], a[4]))
        rom[at:at + len(p)] = p
        open(a[2], 'wb').write(rom)
        print("lzpack: %s packed to %d bytes at &%04X in %s, %d bytes spare"
              % (a[1], len(p), at + 0x8000, a[2], end - at - len(p)))


if __name__ == '__main__':
    main()
