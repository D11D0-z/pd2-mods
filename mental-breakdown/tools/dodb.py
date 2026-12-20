"""Minimal reader for Diesel DODB shader databases (*.shaders).
Layout (reverse-engineered 2026-12-04):
  header: 'DODB', u32 version(1), u32 total_file_size, u32 object_count
  objects, back to back: u32 type_id, u32 object_id, u32 payload_size, payload
  type 0x12812c1a: library  = u32 n, n * (u64 idstring(method name), u32 object_id)
  type 0x7f3552d1: method   = u32 n, n * (u64 idstring(technique?), u32 ?, u32 pass_object_id)  [partly guessed]
  type 0x214b1aaf: pass     = render state data + length-prefixed DXBC blobs (u32 size, bytes)
"""
import struct
LIB, METHOD, PASS = 0x12812c1a, 0x7f3552d1, 0x214b1aaf

def read(path):
    d = open(path, 'rb').read()
    magic, ver, total, count = struct.unpack_from('<4sIII', d, 0)
    assert magic == b'DODB' and total == len(d), (magic, total, len(d))
    objs, off = {}, 16
    for _ in range(count):
        t, oid, size = struct.unpack_from('<III', d, off)
        objs[oid] = (t, off, d[off + 12: off + 12 + size])
        off += 12 + size
    assert off == len(d), (off, len(d))
    return d, objs

def library(objs):
    out = {}
    for t, _, p in objs.values():
        if t == LIB:
            n = struct.unpack_from('<I', p, 0)[0]
            for i in range(n):
                h, oid = struct.unpack_from('<QI', p, 4 + i * 12)
                out[h] = oid
    return out

def dxbc_blobs(payload):
    blobs, i = [], 0
    while True:
        i = payload.find(b'DXBC', i)
        if i < 0: return blobs
        size = struct.unpack_from('<I', payload, i + 24)[0]
        blobs.append((i, payload[i:i + size]))
        i += size
