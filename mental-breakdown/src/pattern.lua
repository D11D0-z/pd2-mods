-- Pattern mode settings: which mode a part uses, the skin's pattern values
-- and textures, and the cosmetics data handed to the game's skin code.
--
-- Loaded by src/weapon-base.lua. Everything is in MB.pattern.
-------------------------------------------------------------------------------
-- Pattern mode
--
-- Hands the gun to the game's own weapon skin code (the generic_customizable
-- render template), then scrolls, spins and pulses the pattern every frame by
-- setting material variables:
--   pattern_pos     pattern offset (x, y)
--   pattern_tweak   tiling, rotation (radians), spec opacity
--   wear_tear_value wear mask reference
-- Parts set to 'glow', and parts the skin shader can't paint (optics etc.),
-- still get the original scrolling glow material.
-------------------------------------------------------------------------------

-- Lookup key that matches no attachment, so config.get falls through to the
-- weapon-wide and default settings.
local WEAPON_WIDE = '__mental_weapon__'

-- 'glow' (default): scrolling texture + glow material, the original behaviour.
-- 'pattern': the game's real weapon skin shader, with the pattern animated from Lua.
-- 'off': enable = false, part left alone.
local function part_mode(config, weapon, attachment)
  if not config.get(weapon, attachment, 'enable') then return 'off' end

  -- Mod Options override: force every enabled part to one mode.
  local forced = MB.settings and MB.settings.mode
  if forced == 'glow' or forced == 'pattern' then return forced end

  return config.get(weapon, attachment, 'mode') or 'glow'
end

local function pattern_value(config, weapon, attachment, ...)
  return config.get(weapon, attachment, 'pattern', ...)
end

-- Cracked parts: "pattern": { "cracks": { "parts": ["magazine", "sight"],
-- "frames": "frames_cracks.dds", "gradient": "pattern_gradient_dark.dds" } }
-- gives those attachment types a dark skin layer (gradient) and a glow sheet
-- that only lights up along cracks (made by tools/make_frames.py cracks).
local function crack_setting(config, weapon, category)
  local cracks = config.get(weapon, WEAPON_WIDE, 'pattern', 'cracks')
  if type(cracks) ~= 'table' or type(cracks.parts) ~= 'table' then return end
  for _, name in ipairs(cracks.parts) do
    if name == category then return cracks end
  end
end

-- Registers a file in the skin folder as a texture, if it exists. The answer
-- is remembered per file for this Lua state (skin files only change between
-- game starts), so building a gun does not check the disk again and again.
local skin_texture_cache = {}

local function skin_texture(config, file)
  local path = config.skin_dir .. file
  local cached = skin_texture_cache[path]
  if cached ~= nil then return cached or nil end

  if not SystemFS:exists(path) then
    skin_texture_cache[path] = false
    return
  end

  local name = string.format('@mental/%s/%s', config.skin_id, file)
  local registered = MB.registered_textures
  if not (registered and registered[name]) then
    if registered then registered[name] = true end
    DB:create_entry(Idstring 'texture', name:id(), path)
  end

  skin_texture_cache[path] = name
  return name
end

-- Pattern textures for a skin, or nil when it has none. The skin shader looks
-- the pattern's value up in pattern_gradient, so full-colour art can't be used
-- as a pattern directly: skins need either their own pattern textures in
-- config.json, or pattern_auto.dds + pattern_gradient_auto.dds made by
-- tools/make_pattern.py from their art.
local function pattern_textures(config, weapon)
  local function texture(key)
    return config.texture(weapon, WEAPON_WIDE, 'pattern', 'textures', key)
  end

  local textures = {
    base_gradient = texture('base_gradient'),
    sticker = texture('sticker'),
  }

  local pattern = texture('pattern')
  if pattern then
    textures.pattern = pattern
    textures.pattern_gradient = texture('pattern_gradient')
    return textures
  end

  local auto = skin_texture(config, 'pattern_auto.dds')
  local auto_gradient = auto and skin_texture(config, 'pattern_gradient_auto.dds')
  if auto and auto_gradient then
    textures.pattern = auto
    textures.pattern_gradient = auto_gradient
    return textures
  end
end

-- Skins without pattern textures always use glow, even when Pattern is
-- forced in Mod Options.
local function weapon_uses_pattern(config, weapon, attachments)
  if not pattern_textures(config, weapon) then return false end

  if part_mode(config, weapon, WEAPON_WIDE) == 'pattern' then return true end

  local seen = {}
  for _, category in pairs(attachments) do
    if not seen[category] then
      seen[category] = true
      if part_mode(config, weapon, category) == 'pattern' then return true end
    end
  end

  return false
end

local function pattern_scale(self)
  local scales = tweak_data.blackmarket.weapon_color_pattern_scales
  local entry = self._cosmetics_pattern_scale and scales and scales[self._cosmetics_pattern_scale]

  return entry and entry.value or 1
end

-- Copy of the skin's cosmetics data, pointed at the pattern textures. The
-- per-weapon tables the colour-skin template adds are dropped so they can't
-- override the pattern settings.
local function build_pattern_cosmetics(data, config, weapon, glow)
  local out = {}
  for k, v in pairs(data) do out[k] = v end

  out.weapons, out.types, out.parts = nil, nil, nil

  local textures = pattern_textures(config, weapon) or {}
  out.pattern = textures.pattern or out.pattern
  out.pattern_gradient = textures.pattern_gradient or out.pattern_gradient
  out.base_gradient = textures.base_gradient or out.base_gradient
  out.sticker = textures.sticker

  -- Skin layer frame sheet (skin + glow shader v33 only, the vanilla shader
  -- would show the whole sheet): "pattern": { "frames": { "pattern_file":
  -- "pattern_frames.dds" } } uses the glow sheet's grid and fps. Lua puts
  -- grid * 1000 + frame position in pattern_pos.z every frame.
  local pattern_file = glow and pattern_value(config, weapon, WEAPON_WIDE, 'frames', 'pattern_file')
  if pattern_file then
    local grid = math.floor(tonumber((pattern_value(config, weapon, WEAPON_WIDE, 'frames', 'grid'))) or 4)
    local fps = math.floor(tonumber((pattern_value(config, weapon, WEAPON_WIDE, 'frames', 'fps'))) or 12)
    local sheet = skin_texture(config, pattern_file)
    if sheet and grid >= 2 and grid <= 64 and fps >= 0 then
      out.pattern = sheet
      -- "pattern_art": true means the sheet holds full-colour art (like
      -- frames.dds), drawn as the gun's colour as is (shader v46): no palette
      -- lookup and none of the gun's own metal mixed in.
      local art = pattern_value(config, weapon, WEAPON_WIDE, 'frames', 'pattern_art') == true
      out._mb_pattern_sheet = { grid = grid, fps = fps, art = art }
    end
    -- Logged once per skin and Lua state, not every time a gun is built.
    MB._sheet_logged = MB._sheet_logged or {}
    if not MB._sheet_logged[config.skin_id] then
      MB._sheet_logged[config.skin_id] = true
      log(string.format('[MentalBreakdown] Skin layer frame sheet %s for %s: %s',
        tostring(pattern_file), tostring(config.skin_id), sheet and 'on' or 'missing'))
    end
  end

  -- Per attachment type overrides, read by the game's skin code (types).
  local cracks = config.get(weapon, WEAPON_WIDE, 'pattern', 'cracks')
  if type(cracks) == 'table' and type(cracks.parts) == 'table' and cracks.gradient then
    local dark = skin_texture(config, cracks.gradient)
    if dark then
      out.types = {}
      -- With an art sheet on the body, crack parts keep the palette index
      -- sheet (pattern_frames.dds) so they stay dark (see sheet_base).
      -- frames_dark.dds (a darkened copy of the art sheet) keeps them in art
      -- mode too, so no bare gun metal shows through.
      local sheet_info = out._mb_pattern_sheet
      local dark_art = sheet_info and sheet_info.art and skin_texture(config, 'frames_dark.dds')
      if dark_art then sheet_info.crack_art = true end
      local index_sheet = sheet_info and sheet_info.art and (dark_art or skin_texture(config, 'pattern_frames.dds'))
      for _, category in ipairs(cracks.parts) do
        out.types[category] = { pattern_gradient = dark, pattern = index_sheet or nil, cubemap_pattern_control = Vector3(0.25, 0.25, 0) }
      end
    end
  end

  out.pattern_tweak = Vector3(
    pattern_value(config, weapon, WEAPON_WIDE, 'tiling') or 1,
    pattern_value(config, weapon, WEAPON_WIDE, 'rotation') or 0,
    pattern_value(config, weapon, WEAPON_WIDE, 'spec') or 1
  )
  out.pattern_pos = Vector3(
    pattern_value(config, weapon, WEAPON_WIDE, 'offset', 'x') or 0,
    pattern_value(config, weapon, WEAPON_WIDE, 'offset', 'y') or 0,
    out._mb_pattern_sheet and (out._mb_pattern_sheet.grid + (out._mb_pattern_sheet.art and 100 or 0)) * 1000 or 0
  )

  -- "pattern": { "gloss": { "intensity": 1, "influence": 1 } } makes the skin
  -- layer shiny and reflective (the game skin's cubemap_pattern_control).
  local gloss_i = pattern_value(config, weapon, WEAPON_WIDE, 'gloss', 'intensity')
  local gloss_f = pattern_value(config, weapon, WEAPON_WIDE, 'gloss', 'influence')
  if gloss_i or gloss_f then
    out.cubemap_pattern_control = Vector3(tonumber(gloss_i) or 0, tonumber(gloss_f) or 0, 0)
  end

  out._mental_pattern = true

  return out
end

MB.pattern = {
  WEAPON_WIDE = WEAPON_WIDE,
  part_mode = part_mode,
  value = pattern_value,
  crack_setting = crack_setting,
  skin_texture = skin_texture,
  textures = pattern_textures,
  weapon_uses_pattern = weapon_uses_pattern,
  scale = pattern_scale,
  build_cosmetics = build_pattern_cosmetics,
}
