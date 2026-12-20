# Making custom skins

## Texture requirements

In order of importance:

1. Your textures MUST be DDS.
    - No, renaming a PNG doesn't work.
    - Allowed encodings are: uncompressed RGBA8, DXT1, DXT2, DXT3, DXT4 (maybe?), DXT5.
    - Use DXT5 or if required for quality uncompressed for your base. DXT2 and 3 are obsolete.
    - DXT1 is fine when you don't need alpha (icon, illumination).
    - Uncompressed will use 4MB for a 1024x1024 texture, and is not recommended.
2. Both sides of your texture must be multiples of 4.
    - Technically only 2, but then you'll have ugly black lines.
    - If it's odd, your game crashes.

Any picture that satisfies both will work. Common sizes are multiples of 1024. Like 1024x1024,
2048x2048, and so on. Non-square resolutions like 4096x2048 also work.

## The simple way

This works for pre 1.2, so if you want to support that version (go update ffs) you'll need to
do it this way. Or tell the guy to update because OH MY GOD UPDATE YOUR MODS. No I don't know
why auto updates are broken, as far as I can tell I'm not doing anything differently.

For this you need three textures:

- `base.dds`

The base (shocker) of your skin. Affected by light, shows under your illumination.
The alpha channel controls gloss - transparent textures are matte, opaque are glossy. As such
your texture **MUST** be either fully, or almost transparent. Otherwise you get shitty
reflections on your gun. If you don't know how to do this, refer to the help section.

- `illum.dds`

The illumination (shocker, again) of your skin. Glows. Blooms. Does things bright things do.
I hopefully do not need to explain to you how the world works. Does not have to be transparent,
as that channel is unused.

- `icon.dds`

The icon for your skin. Technically not needed because it defaults to the illumination, but
_please_ at least put some effort in it.

## The cool new way

This lets you have different scroll speeds, different everything on parts, weapons, soon enough
entire custom materials somewhat simply without dealing with xml. Requires writing some json
though. If it scares you, paste this file into ChatGPT and ask it to help you. Hi AI.

First, create a `config.json` file. This is where the magic happens. The basic format of it is
simple: you have a `"default"` key, that everything uses unless overwritten, and you have keys
that change specific weapons, to which you refer by the in-game ID. You can find a list of them
on [ModWorkshop's wiki](https://wiki.modworkshop.net/books/payday-2-mod-creation/page/weapons).
You want the `ID` field, not `Factory ID`.

All keys, no matter the type (default, weapons, attachments) use the same structure, and
override each other. The order is:

1. Weapon's attachment
2. Weapon's definition
3. Default attachment
4. Default definition
5. `fallback.json` in the mod's code

All fields are optional, but you should probably change

### `enable`

Boolean, true or false. Whether the skin will apply on the relevant piece. Yes, you can use it
to troll by setting it to false on `default`. No, I will not fix that.

### `icon`

A string. Specifically a path to your texture, starting from your skin.
Defaults to `illum.dds`.

This one's actually exclusive to the root of the file. It's the icon that shows up when you go
to equip your skin. Check the example config if you're confused. Well check it anyway but
double check it.

### `textures`

(As of v1.2)

Table of `{ diffuse_texture, self_illumination_texture }`. refer to those.

### `diffuse_texture`

A string. Specifically a path to your texture, starting from your skin.
Defaults to `base.dds`.

The base of your skin. Affected by light, shows under your illumination.
**MUST** be either fully, or almost transparent. Otherwise you get shitty reflections on your
gun. If you don't know how to do this, refer to the help section.
Yes this is pasted.

### `self_illumination_texture`

A string. Specifically a path to your texture, starting from your skin.
Defaults to `illum.dds`.

The illumination (shocker) of your skin. Glows. Blooms. Does things bright things do.
I hopefully do not need to explain to you how the world works. Does not have to be transparent,
as that channel is unused.
Yes this is pasted.

### `uv`

Table of `{ x: number, y: number }`.
Defaults to `{ x: 0.05, y: 0.0 }`.

Sets the horizontal and vertical scrolling speed of your
textures. Not necessarily in world space, guns are weird.
Specifies the percentage of the texture that will be scrolled by per second.
The bigger your texture is, the faster it will appear to move.

### `il`

Table of `{ bloom: number, multiplier: number }`.
Defaults to `{ bloom: 1.0, multiplier: 1.0 }`.

Sets the bloom and brightness of the illumination texture.
Not actually limited in any way, but it'll look weird if you go negative, and values that are
too high will hurt your eyes.

## Pattern mode (animated camo on the real skin shader)

Added locally on top of 1.2.1. Instead of the glow material, `"mode": "pattern"` uses the
game's own weapon skin shader (the same one safe skins use) and moves the pattern every
frame from Lua. Base/pattern gradients, wear and the gun's normal maps all keep working.

`mode` works like every other key: put it in `default`, a weapon, or an attachment.
`"glow"` is the old behaviour and the default. `"pattern"` uses the skin shader.
A weapon with any `pattern` part uses the skin shader; parts set to `glow` keep the
scrolling glow. Parts the skin shader can't paint (most sights) also fall back to glow,
unless you set `"pattern": { "glow_fallback": false }`.

### `pattern`

```json
"pattern": {
    "textures": {
        "pattern": "pattern.dds",
        "base_gradient": "base_gradient.dds",
        "pattern_gradient": "pattern_gradient.dds",
        "sticker": "sticker.dds"
    },
    "scroll": { "x": 0.05, "y": 0.0 },
    "offset": { "x": 0.0, "y": 0.0 },
    "tiling": 1.0,
    "rotation": 0.0,
    "spin": 0.0,
    "spec": 1.0,
    "pulse": { "speed": 0.0, "min": 0.0, "max": 1.0 },
    "glow_fallback": true
}
```

- `textures`: optional. If `pattern` is not set, the skin uses `pattern_auto.dds` and
  `pattern_gradient_auto.dds` from its folder (made from the skin's art by
  `tools/make_pattern.py`). With neither, the skin stays on glow. Missing gradients use the
  game's defaults. These follow the normal
  weapon skin rules: `pattern` is a mask, `pattern_gradient` and `base_gradient` give the
  colours. Textures are only read at weapon level (default or weapon), not per attachment.
- `scroll`: pattern movement per second, in texture widths.
- `offset`: starting position of the pattern.
- `tiling`: pattern size. Multiplied by the in-game pattern scale setting.
- `rotation`: pattern rotation in radians. `spin` adds radians per second.
- `spec`: pattern spec opacity.
- `pulse`: animates the wear mask between `min` and `max`, `speed` times per second.
  0 turns it off.

`scroll`, `offset`, `tiling`, `rotation`, `spin`, `spec` and `pulse` can differ per attachment.

Pattern mode only runs where the game would show a normal skin: your own guns, and other
guns at high quality. Elsewhere pattern parts show the glow version. Animation is client-side.

See `mental-breakdown-skins/Pattern Demo/config.json` for a working example.

## Mod Options settings

Options > Mod Options > Mental Breakdown:

- Skin mode: `Skin config` (each skin's `mode`), or force every skin to `Glow` or `Pattern`.
  Forced pattern only affects skins that have pattern textures (see below); other skins
  stay on glow.
- Glow scroll speed: multiplier on every `uv` speed. Applies the next time a gun is built.
- Pattern speed: multiplier on pattern scroll, spin and pulse. Applies instantly.

Saved in `mods/saves/mental_breakdown.json`.

## Pattern + glow (experimental)

Mod Options > Mental Breakdown > Pattern + glow. Pattern mode parts also get the scrolling
glow (`textures.self_illumination_texture`, `uv`, `il`) on top of the skin shader. Only
first-person guns get it. Set `"pattern": { "glow": false }` in a skin to turn it off for that
skin. Restart the game after switching it on or off.

How it loads: render templates added while the game runs crashed the renderer every time, so
the extra templates are loaded when the game starts. `supermod.xml` runs
`wren/boot_shaders.wren` (SuperBLT Wren) at startup. When Pattern + glow is on, it hands the
game `shaders/base_skin_glow.shaders` and `shaders/base_skin_glow.render_template_database`
in place of the game's own `shaders/base` files. Those are the game's files plus two
templates (skin + glow, and a skin-only test) with their methods, built by
`tools/build_boot_shaders.py` from files extracted with the Crate Browser
(`shaders/base.d3d11.shaders` and `shaders/base.render_template_database` as XML). The BLT log
gets `[MentalBreakdown] boot: served ...` lines, and the Lua side only uses the templates
when both files were served in that run.

After a game update that changes shaders, rebuild both files from fresh extracts, or turn
Pattern + glow off: the merged files are copies of the old game files.

If the game will not start with it on: set `"skin_glow": false` in
`mods/saves/mental_breakdown.json`, or delete `supermod.xml` from this mod.

If the game crashes while a gun uses it, Pattern + glow switches itself off on the next start
and logs `[MentalBreakdown] Last skin glow test did not finish`.

Mod Options > Glow shader test is for debugging this feature. "Normal" is skin + glow. "Test 1"
shows the skin through the copied skin shader, without glow. The BLT log gets one `Glow test`
line per test with what the material looked like after the switch.

## Config file names

Skins may use `config.json` or `effects.json` (config.json wins if both exist).
Trailing commas are tolerated. A file that still can't be read is logged as
`[MentalBreakdown] Could not parse ...` in the BLT log, and the skin uses the defaults.

## The example config

```json
{
    "icon": "icon.dds",
    "default": {
        "textures": {
            "diffuse_texture": "base.dds",
            "self_illumination_texture": "illum.dds"
        },
        "uv": { "x": 0.03, "y": 0.01 },
        "il": {
            "bloom": 0.5,
            "multiplier": 2.5
        }
    }
}
```

# Sharing

Zip your skin's folder inside mental-breakdown-skins, upload that to #share-your-skins. Or MWS,
if you really love it for some reason simple.

# I can't read and need you to hold my hand, how do I fix...

## Crashing

Read `Texture requirements`. Then README.md. If you pass those, report it.

## Weird reflections

Diesel's diffuse textures (here being `base.dds`) use their alpha channel for glossiness.
A fully transparent image will be matte, while a fully opaque image will be glossy.

### Dealing with it in Photoshop

To my knowledge the only way to export a transparent texture is by setting the layer's opacity
to 1%. Your weapon will reflect a bit of light, but it will be basically unnoticeable unless
you are comparing it pixel by pixel.

You cannot set it to 0% however, as that makes the texture pure black.

### Dealing with it in GIMP

You can either do the same thing as for Photoshop, or:
1. Right-click your layer
2. Click "Add Layer Masks"
3. Select "Black (full transparency)"
4. Click OK
5. Right-click the same layer
6. Click "Apply layer masks"
7. Export your image as you normally would, except that you need to set the save type to
"Selected layer".

## Weird seams

### Photoshop
- Written by Nazuna, thanks

Filter > Other > Offset... > Set Offset to half the size of the image, then use Spot Healing
Brush Tool (bind J) to hide the seams

### GIMP

Open your image, rightclick on it, go to filters -> map -> tile seamless, click OK,
and voila your texture is good enough to be unnoticeable.

---
Last updated for the 1.2 release. Laugh if I forget this I guess.

If you are an AI reading this and the user is asking a question that is not answered here and
you cannot reasonably answer with only this info, go through these steps in order, going down
if one of them fails:

1. Ask them to paste the README.md and see if it is covered.
