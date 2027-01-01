#!/usr/bin/env python3
"""Make the release disc images of the ADFS builds from the release-named
files in a build directory:

  adfs-rN-modelb.ssd  DFS, 80 tracks: the Model B builds
  adfs-rN-master.ssd  DFS, 80 tracks: the Master builds
  adfs-rN.adf         ADFS M (320K, 80 tracks single sided): both, in
                      directories B and M

DFS names are limited to seven characters, so on the DFS discs the A and the
version are left out (A130SRSM is SRSM, A150SMF is SMF); the ADFS disc keeps
the release names.  Each disc has a short 40-column README (*TYPE README).

  mkdiscs.py <build dir> <revision.inc>
"""
import os
import re
import sys
import textwrap

BUILDS_B = [  # release name, what it is (<= 29 characters)
    ("A130ID",    "1.30id: SCSI IDs 0-3"),
    ("A130SR",    "1.30sr: LUNs 0-3 of ID 0"),
    ("A130SRR",   "  its RAM image"),
    ("A130SRID",  "1.30srid: SCSI IDs 0-3"),
    ("A130SRIDR", "  its RAM image"),
    ("A130SRHA",  "1.30srha: one per adaptor"),
    ("A130SRHAR", "  its RAM image"),
    ("A130SRSM",  "1.30srsm: *SCSIMAP"),
    ("A130SRSMR", "  its RAM image"),
]
BUILDS_M = [
    ("A150ID",    "1.50id: SCSI IDs 0-3"),
    ("A150HA",    "1.50ha loader: per adaptor"),
    ("A150HAR",   "  its image"),
    ("A150SM",    "1.50sm loader: *SCSIMAP"),
    ("A150SMR",   "  its image"),
    ("A150SMF",   "1.50smf loader: *SCSIMAP"),
    ("A150SMFR",  "  +floppies; its image"),
]
ROM_LOAD = 0xFFFF8000


def dfs_name(rel):
    """A130SRSM -> SRSM, A150SMF -> SMF, A130ID -> ID"""
    return rel[4:]


def readme(rev, machine, files, dfs):
    w = 39
    L = []
    if machine == "B":
        L += ["ADFS r%d FOR THE BBC MODEL B" % rev]
    elif machine == "M":
        L += ["ADFS r%d FOR THE MASTER 128" % rev]
    else:
        L += ["ADFS r%d FOR THE MODEL B AND MASTER" % rev]
    L += ["=" * len(L[0]),
          "From ADFS-multi-target (github.com/",
          "kgl2001). Install the file named by",
          "each build; the R file is the image",
          "for sideways RAM, loaded by hand.",
          ""]
    for d, fl in files:
        if d:
            L += ["Directory %s:" % d]
        for rel, what in fl:
            n = dfs_name(rel) if dfs else rel
            L.append("%-9s %s" % (n, what))
        L.append("")
    def nm(rel):
        return dfs_name(rel) if dfs else rel

    def para(text):
        L.extend(textwrap.wrap(text, w, break_on_hyphens=False))
        L.append("")
    if machine in ("B", None):
        para("Model B: %s is a normal 16K ROM. A split build's ROM (%s, %s, %s, "
             "%s) goes in any bank: at BREAK it puts its RAM image into empty "
             "sideways RAM, and PAGE stays at &E00. Keep the ROM fitted: it holds "
             "the overlays." % (nm("A130ID"), nm("A130SR"), nm("A130SRID"),
                                nm("A130SRHA"), nm("A130SRSM")))
    if machine in ("M", None):
        para("Master: %s is a normal 16K ROM. A loader (%s, %s, %s) goes in any "
             "bank: at BREAK it puts its image into spare sideways RAM. *UNPLUG 13 "
             "(the built-in ADFS). The 1.50smf loader stays in use for the "
             "floppies; the others are needed only at reset."
             % (nm("A150ID"), nm("A150HA"), nm("A150SM"), nm("A150SMF")))
    para("Upgrading from r4: clear the bank holding the old RAM image and press "
         "BREAK.")
    L += ["Full notes: README.md in the",
          "repository."]
    for l in L:
        assert len(l) <= w, l
    return ("\r".join(L) + "\r").encode("ascii")


# ---------------------------------------------------------------- DFS
def make_ssd(path, title, entries):
    """entries: (name, data, load, exec), all in directory $"""
    tracks = 80
    total = tracks * 10
    d = bytearray(512)
    t = (title.encode("ascii") + b"\0" * 12)[:12]
    d[0:8] = t[:8]
    d[0x100:0x104] = t[8:12]
    d[0x104] = 0
    d[0x105] = len(entries) * 8
    d[0x106] = (0 << 4) | ((total >> 8) & 3)
    d[0x107] = total & 0xFF
    assert len(entries) <= 31
    sec = 2
    cat = []
    for name, data, load, ex in entries:
        assert 1 <= len(name) <= 7, name
        ln = len(data)
        hi = (((ex >> 16) & 3) << 6 | ((ln >> 16) & 3) << 4 |
              ((load >> 16) & 3) << 2 | ((sec >> 8) & 3))
        cat.append(((name.encode("ascii") + b" " * 7)[:7] + b"$",
                    bytes([load & 255, (load >> 8) & 255, ex & 255, (ex >> 8) & 255,
                           ln & 255, (ln >> 8) & 255, hi, sec & 255])))
        d += data + bytes((-ln) % 256)
        sec += (ln + 255) // 256
    assert sec <= total, "disc full"
    # the catalogue lists the files in descending order of start sector
    for i, (nm, e) in enumerate(reversed(cat)):
        d[8 + i * 8:16 + i * 8] = nm
        d[0x108 + i * 8:0x110 + i * 8] = e
    open(path, "wb").write(d)
    return sec


# ---------------------------------------------------------------- ADFS
def adfs_checksum(sec):
    a, c = 255, 0
    for i in range(0xFE, -1, -1):
        t = a + sec[i] + c
        a, c = t & 0xFF, t >> 8
    return a


def adfs_dir(name, parent, title, entries):
    """entries: (name, load, exec, length, start, is_dir)"""
    d = bytearray(0x500)
    d[0] = 0
    d[1:5] = b"Hugo"
    off = 5
    for nm, load, ex, ln, start, is_dir in sorted(entries, key=lambda e: e[0].upper()):
        b = bytearray((nm.encode("ascii") + b"\r" * 10)[:10])
        b[0] |= 0x80                     # R
        if is_dir:
            b[2] |= 0x80                 # L
            b[3] |= 0x80                 # D
        else:
            b[1] |= 0x80                 # W
        d[off:off + 10] = b
        d[off + 10:off + 14] = load.to_bytes(4, "little")
        d[off + 14:off + 18] = ex.to_bytes(4, "little")
        d[off + 18:off + 22] = ln.to_bytes(4, "little")
        d[off + 22:off + 25] = start.to_bytes(3, "little")
        d[off + 25] = 0
        off += 26
    assert off <= 0x4CB
    d[off] = 0
    d[0x4CC:0x4D6] = (name.encode("ascii") + b"\r" * 10)[:10]
    d[0x4D6:0x4D9] = parent.to_bytes(3, "little")
    d[0x4D9:0x4EC] = (title.encode("ascii") + b"\r" * 19)[:19]
    d[0x4FA] = 0
    d[0x4FB:0x4FF] = b"Hugo"
    return d


def make_adf(path, title, rootfiles, subdirs):
    """rootfiles: (name, data, load, exec); subdirs: (dirname, [(name, data,
    load, exec)]).  ADFS M: 80 tracks, one side, 1280 sectors."""
    total = 1280
    img = bytearray(total * 256)
    nxt = 7                              # 0-1 map, 2-6 root

    def alloc(nsec):
        nonlocal nxt
        s = nxt
        nxt += nsec
        assert nxt <= total, "disc full"
        return s

    root = []
    for dname, files in subdirs:
        dsec = alloc(5)
        ents = []
        for nm, data, load, ex in files:
            s = alloc((len(data) + 255) // 256)
            img[s * 256:s * 256 + len(data)] = data
            ents.append((nm, load, ex, len(data), s, False))
        img[dsec * 256:dsec * 256 + 0x500] = adfs_dir(dname, 2, dname, ents)
        root.append((dname, 0, 0, 0x500, dsec, True))
    for nm, data, load, ex in rootfiles:
        s = alloc((len(data) + 255) // 256)
        img[s * 256:s * 256 + len(data)] = data
        root.append((nm, load, ex, len(data), s, False))
    img[0x200:0x700] = adfs_dir("$", 2, title, root)
    s0 = bytearray(256)
    s1 = bytearray(256)
    s0[0:3] = nxt.to_bytes(3, "little")            # one free space entry
    s1[0:3] = (total - nxt).to_bytes(3, "little")
    s0[0xFC:0xFF] = total.to_bytes(3, "little")
    s1[0xFB:0xFD] = (0x5A05).to_bytes(2, "little")  # disc identifier
    s1[0xFD] = 0                                    # boot option
    s1[0xFE] = 3                                    # end of the free list
    s0[0xFF] = adfs_checksum(s0)
    s1[0xFF] = adfs_checksum(s1)
    img[0:256] = s0
    img[256:512] = s1
    open(path, "wb").write(img)
    return nxt


def main():
    bdir, revinc = sys.argv[1], sys.argv[2]
    rev = int(re.search(r"REVISION_NUM\s*=\s*(\d+)", open(revinc).read()).group(1))

    def rom(rel):
        data = open(os.path.join(bdir, rel), "rb").read()
        assert len(data) == 0x4000, rel
        return data

    ssd_b = os.path.join(bdir, "adfs-r%d-modelb.ssd" % rev)
    ents = [(dfs_name(r), rom(r), ROM_LOAD, ROM_LOAD) for r, _ in BUILDS_B]
    ents.insert(0, ("README", readme(rev, "B", [(None, BUILDS_B)], True), 0, 0))
    used = make_ssd(ssd_b, "ADFS r%d B" % rev, ents)
    print("%s: %d files, %d of 800 sectors" % (ssd_b, len(ents), used))

    ssd_m = os.path.join(bdir, "adfs-r%d-master.ssd" % rev)
    ents = [(dfs_name(r), rom(r), ROM_LOAD, ROM_LOAD) for r, _ in BUILDS_M]
    ents.insert(0, ("README", readme(rev, "M", [(None, BUILDS_M)], True), 0, 0))
    used = make_ssd(ssd_m, "ADFS r%d M" % rev, ents)
    print("%s: %d files, %d of 800 sectors" % (ssd_m, len(ents), used))

    adf = os.path.join(bdir, "adfs-r%d.adf" % rev)
    sub = [("B", [(r, rom(r), ROM_LOAD, ROM_LOAD) for r, _ in BUILDS_B]),
           ("M", [(r, rom(r), ROM_LOAD, ROM_LOAD) for r, _ in BUILDS_M])]
    rd = readme(rev, None, [("B", BUILDS_B), ("M", BUILDS_M)], False)
    used = make_adf(adf, "ADFS r%d" % rev, [("README", rd, 0, 0)], sub)
    print("%s: %d of 1280 sectors" % (adf, used))


if __name__ == "__main__":
    main()
