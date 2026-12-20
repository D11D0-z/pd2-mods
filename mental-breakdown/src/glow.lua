-- Glow materials: the original Mental Breakdown scrolling glow material
-- (MB.glow.apply_skin), and the pattern + glow material configs that point
-- a part's skin materials at the skin + glow shader (MB.glow.material_config).
--
-- Loaded by src/weapon-base.lua.

local is_sight = MB.materials.is_sight
local part_mode = MB.pattern.part_mode
local pattern_value = MB.pattern.value
local crack_setting = MB.pattern.crack_setting
local skin_texture = MB.pattern.skin_texture

local function apply_skin(args)
  local unit = args.unit
  local weapon = args.weapon
  local config = args.config

  local attachment = args.attachments[unit:name():key()] or 'weirdo'
  local glow_speed = MB:speed_for(config.skin_id)

  local function make_material(mat)
    local render_template =
    'generic:DIFFUSE_TEXTURE:DIFFUSE_UVANIM:SELF_ILLUMINATION:SELF_ILLUMINATION_BLOOM:SELF_ILLUMINATION_UVANIM'

    if args.depth then
      render_template =
      'generic:DEPTH_SCALING:DIFFUSE_TEXTURE:DIFFUSE_UVANIM:SELF_ILLUMINATION:SELF_ILLUMINATION_BLOOM:SELF_ILLUMINATION_UVANIM'
    end

    return {
      {
        _meta = 'diffuse_texture',
        file = config.texture(weapon, attachment, 'textures', 'diffuse_texture')
      },
      {
        _meta = 'self_illumination_texture',
        file = config.texture(weapon, attachment, 'textures', 'self_illumination_texture')
      },
      {
        _meta = 'variable',
        name = 'uv_speed',
        value = string.format(
          '%.3f %.3f 0.0',
          config.get(weapon, attachment, 'uv', 'x') * glow_speed,
          config.get(weapon, attachment, 'uv', 'y') * glow_speed
        ),
        type = 'vector3'
      },
      {
        _meta = 'variable',
        name = 'il_bloom',
        value = string.format('%.3f', config.get(weapon, attachment, 'il', 'bloom')),
        type = 'scalar'
      },
      {
        _meta = 'variable',
        name = 'il_multiplier',
        value = string.format('%.3f', config.get(weapon, attachment, 'il', 'multiplier')),
        type = 'scalar'
      },
      version = '2',
      _meta = 'material',
      name = mat.name,
      render_template = render_template
    }
  end

  -- `force` = the caller already decided this unit should glow (pattern mode
  -- fallback), so only an explicit enable = false stops it.
  local mode = part_mode(config, weapon, attachment)
  local wants_glow = mode == 'glow' or (args.force and mode ~= 'off')

  -- The material config is only read for units that get the glow material.
  if wants_glow then
    local source = PackageManager:unit_data(unit:name()):material_config()
    -- Everything make_material reads: same key, same material config.
    local key = string.format('glow|%s|%s|%s|%s|%s|%s', source:key(), tostring(config.skin_id),
      tostring(weapon), tostring(attachment), tostring(args.depth and true or false), tostring(glow_speed))

    local new_name = MB.materials.derive(key, source, function(data)
      local new_material = { version = '3', group = data.group }
      for _, mat in ipairs(data) do
        if is_sight(mat) then
          table.insert(new_material, make_material(mat))
        else
          table.insert(new_material, mat)
        end
      end
      return new_material
    end)

    if new_name then unit:set_material_config(new_name, true) end
  end

  for _, child in ipairs(unit:children()) do
    -- `skip` holds weapon parts that are handled separately in pattern mode.
    -- A linked unit with its own weapon base is another gun: the menu links
    -- the second gun of an akimbo preview to the first one. It gets its skin
    -- from its own _apply_cosmetics; changing its parts from here swapped
    -- their material configs under its own skin code (glow on the second
    -- gun, parts of it invisible).
    local child_base = child:base()
    local other_gun = child_base and child_base._factory_id ~= nil
    if not other_gun and not (args.skip and args.skip[child:key()]) then
      apply_skin {
        unit = child,
        weapon = weapon,
        config = config,
        attachments = args.attachments,
        depth = args.depth,
        skip = args.skip,
        force = args.force
      }
    end
  end
end

-------------------------------------------------------------------------------
-- Pattern + glow (experimental, src/custom-shaders.lua)
--
-- The game's skin code picks a "_cc" material config for every skinned part
-- (NewRaycastWeaponBase:_material_config_name). For pattern parts, a copy of
-- that config is handed back instead, with the skin materials pointed at the
-- skin + glow template and given the glow variables (uv_speed, il_bloom,
-- il_multiplier) and the skin's glow texture. The game then sets up the skin
-- on those materials as usual.
--
-- Switching the template on finished materials (set_render_template) kept
-- their old variable list, so Glow speed had no effect, and Nebula came out
-- grey and worn (2026-12-04).
-------------------------------------------------------------------------------

local function glow_material_config(base, part_id, cc_ids)
  local ctx = base._mb_glow_cc
  local part = base._parts and base._parts[part_id]
  if not (ctx and part and alive(part.unit)) then return end

  local config, weapon = ctx.config, ctx.weapon
  local attachment = ctx.attachments[part.unit:name():key()] or 'weirdo'
  if part_mode(config, weapon, attachment) ~= 'pattern' then return end

  local glow_speed = MB:speed_for(config.skin_id)
  -- The glow layer is the skin's full-colour art (base.dds), which is what
  -- makes glow mode bright; illum.dds alone only adds highlights. A skin can
  -- set "pattern": { "glow_layer": "illum" } to use illum.dds instead.
  local layer = pattern_value(config, weapon, attachment, 'glow_layer') == 'illum'
    and 'self_illumination_texture' or 'diffuse_texture'
  local texture = config.texture(weapon, attachment, 'textures', layer)

  -- Frame sheet: "pattern": { "frames": { "file": "frames.dds", "grid": 4,
  -- "fps": 12 } } swaps the glow art for an N x N sheet of frames (frame 0
  -- top-left, left to right, top to bottom) that the shader flips through
  -- while it scrolls. The shader reads grid and fps from uv_speed.z as
  -- grid * 1000 + fps.
  local frames_z = 0
  local frames_file = pattern_value(config, weapon, attachment, 'frames', 'file')
  local cracks = crack_setting(config, weapon, attachment)
  if cracks and cracks.frames then frames_file = cracks.frames end
  if frames_file then
    local grid = math.floor(tonumber((pattern_value(config, weapon, attachment, 'frames', 'grid'))) or 4)
    local fps = math.floor(tonumber((pattern_value(config, weapon, attachment, 'frames', 'fps'))) or 12)
    local sheet = skin_texture(config, frames_file)
    if sheet and grid >= 1 and grid <= 64 and fps >= 0 and fps <= 999 then
      texture = sheet
      frames_z = grid * 1000 + fps
      -- +0.5: the sheet's alpha is a crack mask that stays fixed on the part
      -- while the camo scrolls under it (shader v32).
      if cracks and cracks.frames == frames_file then frames_z = frames_z + 0.5 end
    else
      log(string.format('[MentalBreakdown] Frame sheet %s for %s not used (missing file or bad grid/fps)',
        tostring(frames_file), tostring(config.skin_id)))
    end
  end

  local values = string.format('%s|%s|%.3f|%.3f|%.3f|%.3f|%s|%.1f', cc_ids:key(), ctx.template,
    (config.get(weapon, attachment, 'uv', 'x') or 0) * glow_speed,
    (config.get(weapon, attachment, 'uv', 'y') or 0) * glow_speed,
    config.get(weapon, attachment, 'il', 'bloom') or 1,
    config.get(weapon, attachment, 'il', 'multiplier') or 1,
    tostring(texture), frames_z)

  local skin_ids = Idstring(MB.SKIN_TEMPLATE)
  -- Counted only when the config is built now (not when it was cached).
  local changed = 0

  local new_ids = MB.materials.derive('pattern_glow|' .. values, cc_ids, function(data)
    local out = { version = data.version or '3', group = data.group }

    for _, mat in ipairs(data) do
      if type(mat) == 'table' and mat.render_template and Idstring(mat.render_template) == skin_ids then
        mat.render_template = ctx.template
        table.insert(mat, {
          _meta = 'variable', name = 'uv_speed', type = 'vector3',
          value = string.format('%.3f %.3f %.1f',
            (config.get(weapon, attachment, 'uv', 'x') or 0) * glow_speed,
            (config.get(weapon, attachment, 'uv', 'y') or 0) * glow_speed,
            frames_z)
        })
        table.insert(mat, {
          _meta = 'variable', name = 'il_bloom', type = 'scalar',
          value = string.format('%.3f', config.get(weapon, attachment, 'il', 'bloom') or 1)
        })
        table.insert(mat, {
          _meta = 'variable', name = 'il_multiplier', type = 'scalar',
          value = string.format('%.3f', config.get(weapon, attachment, 'il', 'multiplier') or 1)
        })
        if texture then
          table.insert(mat, { _meta = 'self_illumination_texture', file = texture })
        end
        changed = changed + 1
      end
      table.insert(out, mat)
    end

    if changed == 0 then return end
    return out
  end, true)

  if new_ids and changed > 0 and not ctx.logged then
    ctx.logged = true
    log(string.format('[MentalBreakdown] Pattern + glow material config for %s (%s): %d skin materials, glow texture %s, frames %.1f',
      tostring(config.skin_id), ctx.key, changed, tostring(texture), frames_z))
  end
  return new_ids
end

MB.glow = {
  apply_skin = apply_skin,
  material_config = glow_material_config,
}
