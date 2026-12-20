"""Build mb_skin_glow.shaders and mb_skin_glow.render_template_database.

Usage: python build_skin_glow.py <base.d3d11.shaders> <base render_template_database XML> <out dir>

Two render templates, each with the skin inputs plus self_illumination_texture,
uv_speed, il_bloom and il_multiplier:
  ...:SELF_ILLUMINATION:...(sorted) skin passes + the glow shader's
                                   "self_illumination" pass (the real feature)
  ...:MB_TEST_SKIN_COPY            skin passes only (test variant)

Every method these templates use lives in the mod's own shader database: a
"default" method and a copy of the skin's "shadow_caster" method, with all
passes copied byte for byte from the game's base shader database.

Why: the game's material editor reloads render templates first and shader
databases second. A template that was registered after its shader database
had loaded crashed the renderer (2026-12-04, null read on the render thread),
which fits templates being linked to their methods when a shader database
loads. So the mod loads its templates first and its shader database second,
and its templates never point at methods in the game's own databases.

The library must be sorted by method hash. The game's own databases are laid
out that way (library sorted, method ids rising with the hash), which points
at a binary search on load. An unsorted library (build v6) leaves methods
that a binary search cannot find, so their templates stay unlinked.
"""
import os
import re
import struct
import sys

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


d, objs = read(SRC)
lib = library(objs)

skin = method_entries(objs, lib[idstring(SKIN)])
skin_shadow = method_entries(objs, lib[idstring(SKIN_SHADOW)])
glow = method_entries(objs, lib[idstring(GLOW)])
assert SELF_ILLUM not in [h for h, _ in skin]
glow_si = [e for e in glow if e[0] == SELF_ILLUM]
assert len(glow_si) == 1


def methods_for(with_glow):
    """(technique, source entries) for one variant."""
    return [
        ('default', skin + glow_si if with_glow else skin),
        ('shadow_caster', skin_shadow),
    ]


# Same layout as the game's databases: library first, then each method
# followed by its passes, ids counting up from 1, methods in hash order.
all_methods = sorted(
    ((idstring(method_name(technique, suffix)), technique, suffix, source)
     for suffix, with_glow in VARIANTS
     for technique, source in methods_for(with_glow)),
    key=lambda m: m[0])

lib_entries = []
body_objects = []
next_id = 2
for name_hash, technique, suffix, source in all_methods:
    method_id = next_id
    next_id += 1
    entries, passes = [], []
    for h, ids in source:
        new_ids = []
        for pid in ids:
            t, _, p = objs[pid]
            assert t == PASS
            passes.append((PASS, next_id, p))
            new_ids.append(next_id)
            next_id += 1
        entries.append((h, new_ids))
    method = struct.pack('<I', len(entries)) + b''.join(
        struct.pack('<QI', h, len(ids)) + struct.pack(f'<{len(ids)}I', *ids) for h, ids in entries)
    body_objects.append((METHOD, method_id, method))
    body_objects += passes
    lib_entries.append((name_hash, method_id))

library_obj = struct.pack('<I', len(lib_entries)) + b''.join(struct.pack('<QI', h, i) for h, i in lib_entries)
objects = [(LIB, 1, library_obj)] + body_objects

body = b''.join(struct.pack('<III', t, i, len(p)) + p for t, i, p in objects)
data = struct.pack('<4sIII', b'DODB', 1, 16 + len(body), len(objects)) + body
with open(f'{OUT_DIR}/mb_skin_glow.shaders', 'wb') as f:
    f.write(data)

# Render templates: the skin template's inputs plus the glow inputs, and
# techniques that only name methods from the mod's own database.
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

out_templates = []
for suffix, _ in VARIANTS:
    t = skin_xml.replace(f'<template name="{SKIN_T}"', f'<template name="{template_name(suffix)}"', 1)
    t = re.sub(r'(\s*</shader_input_declaration>)', lambda m: ''.join(extra) + m.group(1), t, count=1)
    new_techniques = ''.join(
        f'{indent}<technique name="{technique}">'
        f'{indent}    <method name="{method_name(technique, suffix)}"/>'
        f'{indent}</technique>'
        for technique in ('default', 'shadow_caster'))
    t = t.replace(''.join(techniques), new_techniques, 1)
    assert t.count('<method ') == 2 and 'self_illumination_texture' in t
    assert all(method_name(tech, suffix) in t for tech in ('default', 'shadow_caster'))
    out_templates.append(t)

out = '<diesel_render_system>\n    <render_templates>' + ''.join(out_templates) + '\n    </render_templates>\n</diesel_render_system>\n'
with open(f'{OUT_DIR}/mb_skin_glow.render_template_database', 'w', encoding='utf-8', newline='\n') as f:
    f.write(out)

# Self check: re-read what we wrote and compare every pass with the source,
# and check that every method the templates name is in our database.
d2, o2 = read(f'{OUT_DIR}/mb_skin_glow.shaders')
lib2 = library(o2)
for suffix, with_glow in VARIANTS:
    for technique, source in methods_for(with_glow):
        name = method_name(technique, suffix)
        assert f'<method name="{name}"/>' in out
        entries = method_entries(o2, lib2[idstring(name)])
        assert [h for h, _ in entries] == [h for h, _ in source]
        for (_, new_ids), (_, old_ids) in zip(entries, source):
            assert [o2[i][0] for i in new_ids] == [PASS] * len(new_ids)
            assert [o2[i][2] for i in new_ids] == [objs[i][2] for i in old_ids]
        print('method', technique, suffix, [(hex(h), ids) for h, ids in entries])
lib_raw = o2[1][2]
lib_hashes = [struct.unpack_from('<QI', lib_raw, 4 + i * 12) for i in range(struct.unpack_from('<I', lib_raw, 0)[0])]
assert [h for h, _ in lib_hashes] == sorted(h for h, _ in lib_hashes), 'library not sorted by hash'
assert [i for _, i in lib_hashes] == sorted(i for _, i in lib_hashes), 'method ids not rising with hash'
named = re.findall(r'<method name="([^"]+)"', out)
assert all(idstring(n) in lib2 for n in named), named
print('objects', len(o2), 'bytes', len(d2), 'templates', len(out_templates), 'methods named', len(named))
