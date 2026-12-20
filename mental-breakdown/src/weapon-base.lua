-- Hooks on the game's weapon skin code. Picks, per gun, between the game's
-- own skin code (not a Mental Breakdown skin), the original glow material
-- (src/glow.lua) and pattern mode (src/pattern.lua, animated by
-- src/animator.lua), and swaps in the pattern + glow material configs.

for _, file in ipairs({ 'materials', 'pattern', 'animator', 'glow' }) do
  dofile(string.format('%s/src/%s.lua', MB.root, file))
end

local WEAPON_WIDE = MB.pattern.WEAPON_WIDE
local part_mode = MB.pattern.part_mode
local pattern_value = MB.pattern.value
local weapon_uses_pattern = MB.pattern.weapon_uses_pattern
local build_pattern_cosmetics = MB.pattern.build_cosmetics
local make_anim_entry = MB.animator.make_entry
local apply_skin = MB.glow.apply_skin
local glow_material_config = MB.glow.material_config
local IDS_MATERIAL_CONFIG = MB.materials.IDS_MATERIAL_CONFIG

-- unit name key -> attachment category, per weapon. Worked out once per
-- weapon and Lua state: the factory tweak data does not change while the
-- game runs, and this used to be rebuilt every time a gun was skinned.
local attachment_categories_cache = {}

local function get_attachment_categories(weapon_id)
  local cached = attachment_categories_cache[weapon_id]
  if cached then return cached end

  local parts_by_category = managers.weapon_factory:get_parts_from_weapon_id(weapon_id)
  if not parts_by_category then
    return {}
  end

  local factory_parts = tweak_data.weapon.factory.parts
  local attachment_categories = {}
  for category, parts in pairs(parts_by_category) do
    for _, part in ipairs(parts) do
      -- Parts from other mods can be listed without tweak data or a unit;
      -- skipping them beats an error that leaves the gun unskinned.
      local part_data = factory_parts[part]
      if part_data and part_data.unit then
        attachment_categories[part_data.unit:key()] = category
      end
    end
  end

  attachment_categories_cache[weapon_id] = attachment_categories
  return attachment_categories
end

local _apply_cosmetics_orig = Hooks:GetFunction(NewRaycastWeaponBase, '_apply_cosmetics')

local _material_config_name_orig = NewRaycastWeaponBase._material_config_name
function NewRaycastWeaponBase:_material_config_name(part_id, part_data, use_cc_material_config, ...)
  local ids = _material_config_name_orig(self, part_id, part_data, use_cc_material_config, ...)
  if use_cc_material_config and self._mb_glow_cc then
    local ok, glow_ids = pcall(glow_material_config, self, part_id, ids)
    if not ok then
      log('[MentalBreakdown] Pattern + glow material config failed: ' .. tostring(glow_ids))
    elseif glow_ids then
      return glow_ids
    end
  end
  return ids
end

-- Logs, once per start, which render templates a third-person gun's skin
-- material configs use, to find out what a third-person glow shader needs.
local function log_thq_templates(self)
  if MB._thq_logged or not self._parts then return end
  MB._thq_logged = true
  local ok, err = pcall(function()
    local seen, list = {}, {}
    for part_id in pairs(self._parts) do
      local part_data = tweak_data.weapon.factory.parts[part_id]
      if part_data then
        local ids = _material_config_name_orig(self, part_id, part_data, true)
        local file = ids and DB:has(IDS_MATERIAL_CONFIG, ids) and DB:open('material_config', ids)
        if file and not file:at_end() then
          local data = ScriptSerializer:from_custom_xml(file:read())
          for _, mat in ipairs(data) do
            if type(mat) == 'table' and mat.render_template and not seen[mat.render_template] then
              seen[mat.render_template] = true
              table.insert(list, mat.render_template)
            end
          end
        end
      end
    end
    log(string.format('[MentalBreakdown] Third-person (%s) skin templates: %s',
      tostring(self:use_thq() and 'thq' or 'low'), table.concat(list, ' | ')))
  end)
  if not ok then log('[MentalBreakdown] Third-person template log failed: ' .. tostring(err)) end
end

local function apply_pattern(self, data, config, attachments, depth, async_clbk)
  local weapon = self._name_id

  -- Experimental skin + glow shader (Mod Options), see glow_material_config.
  local skin_glow = MB:load_custom_shaders() and pattern_value(config, weapon, WEAPON_WIDE, 'glow') ~= false

  self._cosmetics_data = build_pattern_cosmetics(data, config, weapon, skin_glow)
  self._materials = nil -- make the game rebuild the skin material configs

  -- Read by _material_config_name while the game's skin code picks the
  -- parts' material configs, which happens straight away inside
  -- _apply_cosmetics (before it waits for textures).
  if skin_glow then
    local key, variant = MB:skin_glow_variant()
    MB:begin_shader_test(key)
    self._mb_glow_cc = { config = config, weapon = weapon, attachments = attachments, key = key, template = variant.template }
  end

  local ok, err = pcall(_apply_cosmetics_orig, self, function()
    if alive(self._unit) and self._parts then
      local part_units = {}
      for _, part in pairs(self._parts) do
        if alive(part.unit) then part_units[part.unit:key()] = true end
      end

      local entries = {}

      for part_id, part in pairs(self._parts) do
        if alive(part.unit) then
          local attachment = attachments[part.unit:name():key()] or 'weirdo'
          local mode = part_mode(config, weapon, attachment)
          local mats = self._materials and self._materials[part_id]
          local glow_fallback = pattern_value(config, weapon, attachment, 'glow_fallback') ~= false

          if mode == 'pattern' and mats then
            table.insert(entries, make_anim_entry(self, config, weapon, attachment, part_id, part.unit, skin_glow))
          elseif mode == 'glow' or (mode == 'pattern' and glow_fallback) then
            -- Drop the part from the skin's material list before its material
            -- config is replaced, so nothing touches the old materials.
            if self._materials then self._materials[part_id] = nil end

            apply_skin {
              unit = part.unit,
              weapon = weapon,
              config = config,
              attachments = attachments,
              depth = depth,
              skip = part_units,
              force = true
            }
          end
        end
      end

      -- The weapon's own root unit, without walking into its parts.
      apply_skin {
        unit = self._unit,
        weapon = weapon,
        config = config,
        attachments = attachments,
        depth = depth,
        skip = part_units,
        force = true
      }

      if #entries > 0 then
        MB.animated[self] = { t = 0, entries = entries, skin_id = config.skin_id, materials = self._materials }
      else
        MB.animated[self] = nil
      end
    end

    if async_clbk then async_clbk() end
  end)

  self._mb_glow_cc = nil
  if not ok then error(err, 0) end
end

-------------------------------------------------------------------------------

local function _apply_cosmetics_ovhk(self, async_clbk)
  local data = self:get_cosmetics_data()

  MB.animated[self] = nil

  if not data or not data.mental_data then

    if not self._tainted_by_mental then
      return _apply_cosmetics_orig(self, async_clbk)
    else
      if async_clbk then async_clbk() end
      return
    end
  end

  local attachments = get_attachment_categories(self._name_id)

  self._tainted_by_mental = true

  local depth = true

  local state = game_state_machine:current_state_name()
  if state:match 'menu' then
    depth = false
  end
  if state:match 'ingame' and self._setup and self._setup.user_unit and alive(self._setup.user_unit) then
    local owner = self._setup.user_unit

    if owner ~= managers.player:local_player() then
      depth = false
    end
  end

  -- Pattern + glow only works on first-person guns: third-person guns use
  -- the _cc_thq material configs, whose skin template our glow shaders don't
  -- cover, so their pattern parts showed the raw frame sheet. Third-person
  -- guns get the original scrolling glow material instead.
  local skin_shader_ok = not self:is_npc()
  if not skin_shader_ok then log_thq_templates(self) end

  if skin_shader_ok and weapon_uses_pattern(data.mental_data, self._name_id, attachments) then
    apply_pattern(self, data, data.mental_data, attachments, depth, async_clbk)
    return
  end

  apply_skin {
    unit = self._unit,
    weapon = self._name_id,
    attachments = attachments,
    config = data.mental_data,
    depth = depth,
    force = true,
  }

  if async_clbk then async_clbk() end
end

Hooks:OverrideFunction(NewRaycastWeaponBase, '_apply_cosmetics', _apply_cosmetics_ovhk)
