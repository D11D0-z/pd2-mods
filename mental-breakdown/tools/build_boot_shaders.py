"""Build merged copies of the game's main shader and render template files with
the Mental Breakdown skin + glow shaders added, for loading at game start.

Usage: python build_boot_shaders.py <base.d3d11.shaders> <base.render_template_database XML> <out dir>

Writes:
  base_skin_glow.shaders                  shaders/base.d3d11.shaders + our methods
  base_skin_glow.render_template_database shaders/base.render_template_database (XML) + our templates

Why: templates added while the game runs crashed the render thread every time
(2026-12-04, builds v5 to v7, whatever the load order). The game's own
templates are loaded at startup, so wren/boot_shaders.wren hands the game
these merged files in place of its own when it starts.

Our part, two templates with the skin inputs plus self_illumination_texture,
uv_speed, il_bloom and il_multiplier:
  ...:SELF_ILLUMINATION:...(sorted) skin passes + the glow shader's
                                   "self_illumination" pass (the real feature)
  ...:MB_TEST_SKIN_COPY            skin passes only (test variant)
Each has a "default" and a "shadow_caster" method, with every pass copied
byte for byte from the game's own skin and glow methods.

The merged shader file is laid out exactly like the game's: one library
sorted by method hash, then each method followed by its passes, ids counting
up from 1 in that order. A self check rebuilds the untouched base file with
the same writer and compares it byte for byte with the original.
"""
import os
import re
import struct
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dodb import read, library, LIB, METHOD, PASS
from idstring import idstring

SRC, TEMPLATES, OUT_DIR = sys.argv[1:4]

SKIN = 'generic_customizable:default:CUBE_ENVIRONMENT_MAPPING:DECAL_STICKER_UV2:DEPTH_SCALING:DIFFUSE_TEXTURE:GRADIENTMAP:NORMALMAP:PATTERN_GRADIENTMAP:PATTERN_GRADIENTMAP_ANGLE_OFFSET:PATTERN_UV2:WEAR_TEAR_MASKING'
SKIN_SHADOW = SKIN.replace(':default:', ':shadow_caster:', 1)
GLOW = 'generic:default:DEPTH_SCALING:DIFFUSE_TEXTURE:DIFFUSE_UVANIM:SELF_ILLUMINATION:SELF_ILLUMINATION_BLOOM:SELF_ILLUMINATION_UVANIM'
SKIN_T = SKIN.replace(':default', '', 1)
GLOW_T = GLOW.replace(':default', '', 1)
SELF_ILLUM = idstring('self_illumination')

# (template suffix, include the glow pass)
VARIANTS = [
    ('SELF_ILLUMINATION', True),
    ('MB_TEST_SKIN_COPY', False),
]

# The real feature's name carries the game's own glow defines, sorted like
# every game template name. The first name (...:MB_SELF_ILLUMINATION_UVANIM)
# rendered the skin, but its glow pass never drew (2026-12-04), which fits
# the renderer choosing the glow stage from the defines in a template's name.
GLOW_DEFINES = ['SELF_ILLUMINATION', 'SELF_ILLUMINATION_BLOOM', 'SELF_ILLUMINATION_UVANIM']


def template_name(suffix):
    if suffix == 'SELF_ILLUMINATION':
        shader, *defines = SKIN_T.split(':')
        return ':'.join([shader] + sorted(defines + GLOW_DEFINES))
    return f'{SKIN_T}:{suffix}'


def method_name(technique, suffix):
    shader, rest = template_name(suffix).split(':', 1)
    return f'{shader}:{technique}:{rest}'


def method_entries(objects, oid):
    """A method object: u32 n, then n * (u64 idstring(pass name), u32 count, count * u32 pass id)."""
    t, _, p = objects[oid]
    assert t == METHOD
    n = struct.unpack_from('<I', p, 0)[0]
    out, off = [], 4
    for _ in range(n):
        h, cnt = struct.unpack_from('<QI', p, off)
        off += 12
        ids = list(struct.unpack_from(f'<{cnt}I', p, off))
        off += 4 * cnt
        out.append((h, ids))
    assert off == len(p)
    return out


def write_db(methods):
    """methods: list of (method hash, [(pass name hash, [pass payload, ...]), ...]).
    Returns the DODB bytes laid out like the game's own files."""
    methods = sorted(methods, key=lambda m: m[0])
    assert len({h for h, _ in methods}) == len(methods), 'duplicate method hash'
    lib_entries, body, next_id = [], [], 2
    for h, entries in methods:
        method_id = next_id
        next_id += 1
        new_entries, passes = [], []
        for pass_hash, payloads in entries:
            ids = []
            for payload in payloads:
                passes.append((PASS, next_id, payload))
                ids.append(next_id)
                next_id += 1
            new_entries.append((pass_hash, ids))
        payload = struct.pack('<I', len(new_entries)) + b''.join(
            struct.pack('<QI', ph, len(ids)) + struct.pack(f'<{len(ids)}I', *ids) for ph, ids in new_entries)
        body.append((METHOD, method_id, payload))
        body += passes
        lib_entries.append((h, method_id))
    lib = struct.pack('<I', len(lib_entries)) + b''.join(struct.pack('<QI', h, i) for h, i in lib_entries)
    objects = [(LIB, 1, lib)] + body
    data = b''.join(struct.pack('<III', t, i, len(p)) + p for t, i, p in objects)
    return struct.pack('<4sIII', b'DODB', 1, 16 + len(data), len(objects)) + data


# --- shaders -----------------------------------------------------------------

d, objs = read(SRC)
lib = library(objs)
assert sum(1 for t, _, _ in objs.values() if t == LIB) == 1

# Every pass must belong to exactly one method, or a re-layout would change it.
refs = {}
for h, mid in lib.items():
    for _, ids in method_entries(objs, mid):
        for pid in ids:
            refs[pid] = refs.get(pid, 0) + 1
assert all(c == 1 for c in refs.values()), 'a pass is shared between methods'
assert len(refs) == sum(1 for t, _, _ in objs.values() if t == PASS), 'a pass belongs to no method'


def as_payloads(entries):
    return [(ph, [objs[pid][2] for pid in ids]) for ph, ids in entries]


base_methods = [(h, as_payloads(method_entries(objs, mid))) for h, mid in lib.items()]

# Self check of the writer: the untouched base file must come out byte for byte.
assert write_db(base_methods) == d, 'writer does not reproduce the base file'

skin = method_entries(objs, lib[idstring(SKIN)])
skin_shadow = method_entries(objs, lib[idstring(SKIN_SHADOW)])
glow = method_entries(objs, lib[idstring(GLOW)])
assert SELF_ILLUM not in [h for h, _ in skin]
glow_si = [e for e in glow if e[0] == SELF_ILLUM]
assert len(glow_si) == 1

ours = []
for suffix, with_glow in VARIANTS:
    ours.append((idstring(method_name('default', suffix)), as_payloads(skin + glow_si if with_glow else skin)))
    ours.append((idstring(method_name('shadow_caster', suffix)), as_payloads(skin_shadow)))
assert not any(h in lib for h, _ in ours), 'method name clashes with the game'

merged = write_db(base_methods + ours)
with open(f'{OUT_DIR}/base_skin_glow.shaders', 'wb') as f:
    f.write(merged)

# --- templates ----------------------------------------------------------------

x = open(TEMPLATES, encoding='utf-8').read()


def block(name):
    m = re.search(r'(\s*)<template name="' + re.escape(name) + r'".*?</template>', x, re.S)
    return m.group(0)


skin_xml = block(SKIN_T)
glow_xml = block(GLOW_T)
extra = [l for l in re.findall(r'\s*<variable [^>]*/>', glow_xml)
         if re.search(r'name="(self_illumination_texture|uv_speed|il_bloom|il_multiplier)"', l)]
assert len(extra) == 4

techniques = re.findall(r'\s*<technique name="[^"]+">.*?</technique>', skin_xml, re.S)
assert [re.search(r'name="([^"]+)"', t).group(1) for t in techniques] == ['default', 'shadow_caster']
indent = re.match(r'\s*', techniques[0]).group(0)

our_templates = []
for suffix, _ in VARIANTS:
    assert f'<template name="{template_name(suffix)}"' not in x
    t = skin_xml.replace(f'<template name="{SKIN_T}"', f'<template name="{template_name(suffix)}"', 1)
    t = re.sub(r'(\s*</shader_input_declaration>)', lambda m: ''.join(extra) + m.group(1), t, count=1)
    new_techniques = ''.join(
        f'{indent}<technique name="{technique}">'
        f'{indent}    <method name="{method_name(technique, suffix)}"/>'
        f'{indent}</technique>'
        for technique in ('default', 'shadow_caster'))
    t = t.replace(''.join(techniques), new_techniques, 1)
    assert t.count('<method ') == 2 and 'self_illumination_texture' in t
    our_templates.append(t)

close = x.rindex('</render_templates>')
head = x[:close].rstrip()
merged_xml = head + ''.join(our_templates) + '\n    ' + x[close:]
with open(f'{OUT_DIR}/base_skin_glow.render_template_database', 'w', encoding='utf-8', newline='\n') as f:
    f.write(merged_xml)

# --- checks ---------------------------------------------------------------------

d2, o2 = read(f'{OUT_DIR}/base_skin_glow.shaders')
lib2 = library(o2)
assert len(lib2) == len(lib) + len(ours)
lib_raw = o2[1][2]
pairs = [struct.unpack_from('<QI', lib_raw, 4 + i * 12) for i in range(len(lib2))]
assert [h for h, _ in pairs] == sorted(h for h, _ in pairs), 'library not sorted'
assert [i for _, i in pairs] == sorted(i for _, i in pairs), 'ids not rising with hash'

# Every base method keeps its passes byte for byte.
for h, mid in lib.items():
    old = method_entries(objs, mid)
    new = method_entries(o2, lib2[h])
    assert [e[0] for e in old] == [e[0] for e in new]
    for (_, a), (_, b) in zip(old, new):
        assert [objs[i][2] for i in a] == [o2[i][2] for i in b]

# Our methods have the right passes.
for suffix, with_glow in VARIANTS:
    for technique, source in (('default', skin + glow_si if with_glow else skin), ('shadow_caster', skin_shadow)):
        new = method_entries(o2, lib2[idstring(method_name(technique, suffix))])
        assert [e[0] for e in new] == [e[0] for e in source]
        for (_, a), (_, b) in zip(source, new):
            assert [objs[i][2] for i in a] == [o2[i][2] for i in b]

root = ET.fromstring(merged_xml)
base_root = ET.fromstring(x)
names = [t.get('name') for t in root.iter('template')]
assert len(names) == len(list(base_root.iter('template'))) + len(VARIANTS)
assert len(set(names)) == len(names), 'duplicate template name'
for t in root.iter('template'):
    if t.get('name') in {template_name(s) for s, _ in VARIANTS}:
        assert len(list(t.find('shader_input_declaration'))) == 17
        for m in t.iter('method'):
            assert idstring(m.get('name')) in lib2, m.get('name')

print('shaders', len(d), '->', len(d2), 'bytes,', len(objs), '->', len(o2), 'objects')
print('templates', len(list(base_root.iter('template'))), '->', len(names))
