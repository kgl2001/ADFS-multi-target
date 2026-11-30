#!/usr/bin/env python3
"""
ovlcheck.py - check the overlay rules of a split ADFS build (SWRAM_SPLIT).

Usage: ovlcheck.py build/<rom>.dbg

Reads ld65's debug file and reports every reference to a label in an overlay
segment (OVL_*) from anywhere other than the same overlay, except:
  - the stubs and tables in OVL.asm (that's how the lower bank gets in), and
  - the *command table (the dispatcher loads the command's overlay first).
Exits 1 if anything is wrong.  (ld65 itself catches a branch between an
overlay and the lower bank, as a range error.  What neither catches is code
that falls through an OVL or OVLEND marker: the instruction before each one
must be a JMP, RTS or error call.)
"""
import sys, re, collections

def parse(path):
    recs = collections.defaultdict(dict)
    for l in open(path):
        t, _, rest = l.rstrip('\n').partition('\t')
        d = {}
        for kv in re.findall(r'(\w+)=("[^"]*"|[^,]*)', rest):
            d[kv[0]] = kv[1].strip('"')
        if 'id' in d:
            recs[t][d['id']] = d
    return recs

def main():
    r = parse(sys.argv[1])
    segname = {i: d['name'] for i, d in r['seg'].items()}
    files = {i: d['name'] for i, d in r['file'].items()}
    spanseg = {i: d['seg'] for i, d in r['span'].items()}
    line_info = {}
    for i, d in r['line'].items():
        segs = set(spanseg[s] for s in d.get('span', '').split('+') if s)
        line_info[i] = (files[d['file']], int(d['line']), set(segname[s] for s in segs))
    srcs = {}
    import os
    srcdir = os.path.join(os.path.dirname(os.path.abspath(sys.argv[1])), '..', 'src')
    def src(f, n):
        if f not in srcs:
            srcs[f] = []
            for p in (f, os.path.join(srcdir, f)):
                try: srcs[f] = open(p).read().split('\n'); break
                except OSError: pass
        return srcs[f][n-1] if 0 < n <= len(srcs[f]) else ''
    bad = 0
    for i, d in r['sym'].items():
        if d.get('type') != 'lab' or 'seg' not in d:
            continue
        sseg = segname[d['seg']]
        if not sseg.startswith('OVL_'):
            continue
        for ref in d.get('ref', '').split('+'):
            if not ref or ref not in line_info:
                continue
            f, n, segs = line_info[ref]
            if not segs or segs == {sseg}:
                continue
            text = src(f, n)
            if f.endswith('OVL.asm') and ('OVLSTUB' in text or 'OVLINFO' in text or '__OVL' in text):
                continue
            if 'tbl_commands' in text or re.match(r'\s*\.byte\s+"\w*",', text):
                continue      # *command table entry: OvlLoad loads it first
            print('%s:%d: %s (in %s) used from %s: %s' % (f, n, d['name'], sseg, '/'.join(sorted(segs)), text.strip()))
            bad += 1
    print('ovlcheck: %d problem(s)' % bad)
    sys.exit(1 if bad else 0)

main()
