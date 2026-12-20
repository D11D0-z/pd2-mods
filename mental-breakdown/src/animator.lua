-- Pattern animation: every frame, scrolls, spins and pulses the pattern of
-- each animated gun by setting its skin materials' variables. The only
-- Mental Breakdown code that runs every frame.
--
-- Loaded by src/weapon-base.lua. Entries are made with
-- MB.animator.make_entry; guns being animated are in MB.animated.

local pattern_value = MB.pattern.value
local pattern_scale = MB.pattern.scale
local crack_setting = MB.pattern.crack_setting

local IDS_PATTERN_POS = Idstring('pattern_pos')
local IDS_PATTERN_TWEAK = Idstring('pattern_tweak')
local IDS_WEAR_TEAR_VALUE = Idstring('wear_tear_value')
local TWO_PI = math.pi * 2

MB.animated = MB.animated or setmetatable({}, { __mode = 'k' })

local IDS_MATERIAL = Idstring('material')

-- One entry per weapon part. The game can rebuild a part's materials (menus
-- do this a lot), and writing to a stale handle crashes the game. So the
-- part's material config is remembered and animation stops if it changes,
-- and the cached material handles (e.mats, v54) are dropped whenever the
-- weapon's _materials table is replaced (update_animated).
local function make_anim_entry(self, config, weapon, attachment, part_id, unit, glow)
  local function get(...) return pattern_value(config, weapon, attachment, ...) end
  local tiling = (get('tiling') or 1) * pattern_scale(self)

  -- With the skin + glow shader on, the skin layer scrolls exactly like the
  -- glow layer above it: the skin's uv speed times the Glow scroll speed
  -- setting, on an unscaled clock (the shader's own clock runs at 1x).
  local scroll_x, scroll_y
  if glow then
    local glow_speed = MB:speed_for(config.skin_id)
    scroll_x = (config.get(weapon, attachment, 'uv', 'x') or 0) * glow_speed
    scroll_y = (config.get(weapon, attachment, 'uv', 'y') or 0) * glow_speed
  else
    -- No pattern scroll set: reuse the skin's glow scroll speed.
    scroll_x = get('scroll', 'x') or config.get(weapon, attachment, 'uv', 'x') or 0
    scroll_y = get('scroll', 'y') or config.get(weapon, attachment, 'uv', 'y') or 0
  end

  local sheet = glow and self._cosmetics_data and self._cosmetics_data._mb_pattern_sheet

  return {
    sheet_grid = sheet and sheet.grid or 0,
    -- pattern_pos.z base: grid * 1000, plus 100000 for art sheets (shader v46).
    -- Crack parts never use art mode: they keep their dark palette sheet.
    sheet_base = sheet and (sheet.grid + ((sheet.art and (sheet.crack_art or not crack_setting(config, weapon, attachment))) and 100 or 0)) * 1000 or 0,
    sheet_fps = sheet and sheet.fps or 0,
    sheet_frames = sheet and sheet.grid * sheet.grid or 0,
    part_id = part_id,
    unit = unit,
    material_config = unit:material_config(),
    pos = Vector3(),
    tweak = Vector3(),
    offset_x = get('offset', 'x') or 0,
    offset_y = get('offset', 'y') or 0,
    scroll_x = scroll_x,
    scroll_y = scroll_y,
    glow = glow,
    -- The shader multiplies pattern_pos by tiling, so the art repeats every
    -- 1 / tiling of pattern_pos. Wrapping there keeps the scroll seamless.
    wrap = tiling > 0 and 1 / tiling or 1,
    tiling = tiling,
    rotation = get('rotation') or 0,
    spin = get('spin') or 0,
    spec = get('spec') or 1,
    -- Skin wear lets the bare gun show through the skin layer in worn spots.
    -- With the glow shader that reads as a hole in the camo, so glow parts
    -- default to mint (1). "pattern": { "wear": 0.5 } sets it.
    wear = tonumber((get('wear'))) or (glow and 1) or nil,
    pulse_speed = get('pulse', 'speed') or 0,
    pulse_min = get('pulse', 'min') or 0,
    pulse_max = get('pulse', 'max') or 1,
  }
end

local NO_ENTRIES = {}

local function update_animated(t, dt)
  for base, anim in pairs(MB.animated) do
    local data = base._cosmetics_data

    if not alive(base._unit) or not data or not data._mental_pattern then
      MB.animated[base] = nil
    else
      -- The speed from Mod Options (global x this skin's) scales the clock,
      -- so changes apply live without the pattern jumping. Glow parts scroll
      -- at the speed baked into their material when the gun was built.
      anim.t = anim.t + dt * MB:speed_for(anim.skin_id)
      anim.rt = (anim.rt or 0) + dt
      local time = anim.t
      local live = 0

      -- Holstered gun: PlayerInventory unlinks the gun not in hand and
      -- disables its unit, so it is not drawn. The clocks above keep running
      -- so the skin layer stays in step with the glow layer, but its
      -- materials are not updated. Its parts count as live so the animation
      -- is not dropped. (The weapon base's own _enabled flag is not used:
      -- the menu's akimbo preview sets it to false on a gun it still shows.)
      local entries = anim.entries

      -- The skin code replaces base._materials when it rebuilds the gun's
      -- materials, even under the same material config names. Handles
      -- cached before that may be stale: look them up again.
      if anim.materials ~= base._materials then
        anim.materials = base._materials
        for i = 1, #entries do
          entries[i].mats, entries[i].wear_mats = nil, nil
        end
      end

      if not base._unit:enabled() then
        live = #entries
        entries = NO_ENTRIES
      end

      for _, e in ipairs(entries) do
        local part = base._parts and base._parts[e.part_id]
        local unit = e.unit

        if part and part.unit == unit and alive(unit) and unit:material_config() == e.material_config then
          live = live + 1

          local scroll_t = e.glow and anim.rt or time
          mvector3.set_static(e.pos,
            (e.offset_x + e.scroll_x * scroll_t) % e.wrap,
            (e.offset_y + e.scroll_y * scroll_t) % e.wrap,
            e.sheet_grid > 0
              -- Fractional frame position: shader v34 crossfades frame
              -- floor(pos) into the next one by frac(pos).
              and e.sheet_base + (anim.rt * e.sheet_fps) % e.sheet_frames
              or 0)

          local wear = e.wear
          if e.pulse_speed ~= 0 then
            local s = 0.5 + 0.5 * math.sin(time * e.pulse_speed * TWO_PI)
            wear = e.pulse_min + (e.pulse_max - e.pulse_min) * s
          end

          if e.spin ~= 0 then
            mvector3.set_static(e.tweak, e.tiling, (e.rotation + e.spin * time) % TWO_PI, e.spec)
          end

          -- v54: the part's pattern materials are looked up once and kept.
          -- get_objects_by_type builds a new table and material objects on
          -- every call, which made ~1 KB of garbage per frame (GC hitches).
          -- The material_config check above drops the entry if the part
          -- gets a different material config; re-applying the skin builds
          -- new entries (apply_pattern), so the cache is never reused then.
          local mats = e.mats
          if not mats then
            mats, e.wear_mats = {}, {}
            for _, material in ipairs(unit:get_objects_by_type(IDS_MATERIAL)) do
              if material:variable_exists(IDS_PATTERN_POS) then
                mats[#mats + 1] = material
                e.wear_mats[#mats] = material:variable_exists(IDS_WEAR_TEAR_VALUE)
              end
            end
            e.mats = mats
          end

          local wear_mats = e.wear_mats
          for i = 1, #mats do
            local material = mats[i]
            material:set_variable(IDS_PATTERN_POS, e.pos)

            if e.spin ~= 0 then
              material:set_variable(IDS_PATTERN_TWEAK, e.tweak)
            end

            if wear and wear_mats[i] then
              material:set_variable(IDS_WEAR_TEAR_VALUE, wear)
            end
          end
        end
      end

      -- Every part was rebuilt or removed: stop until the skin is re-applied.
      if live == 0 then MB.animated[base] = nil end
    end
  end
end

Hooks:Add('GameSetupUpdate', 'MentalBreakdown_pattern_update_game', update_animated)
Hooks:Add('MenuUpdate', 'MentalBreakdown_pattern_update_menu', update_animated)

MB.animator = {
  make_entry = make_anim_entry,
  update = update_animated,
}
