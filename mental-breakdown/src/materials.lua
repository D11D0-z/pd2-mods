-- Material config helpers shared by the glow and pattern + glow paths:
-- reading one of the game's material configs, changing it and registering
-- the result as a new material config.
--
-- Loaded by src/weapon-base.lua. Everything is in MB.materials.

local M = {}
MB.materials = M

local IDS_MATERIAL_CONFIG = Idstring('material_config')
M.IDS_MATERIAL_CONFIG = IDS_MATERIAL_CONFIG

local function write_tmp(content)
  local filename = content:key()
  local path = string.format('%s/%s', MB.tmp_root, filename)

  if not SystemFS:exists(path) then
    local f = io.open(path, 'w')
    if not f then
      log('[MentalBreakdown] Could not write ' .. path)
      return path
    end
    f:write(content)
    f:close()
  end

  return path
end
M.write_tmp = write_tmp

local function is_sight(material)
  local name = material.name
  local template = material.render_template

  return (name and template) and not (name:match('glass') or name:match('gfx') or template:match('effect:'))
end
M.is_sight = is_sight

-- cache key -> new material config ids, or false when nothing was made.
-- Material configs only change between game starts, so one result per key
-- holds for the whole Lua state, and each new config is loaded once instead
-- of once per gun build.
local derived = {}

-- Reads the material config `source_ids`, hands its decoded material list to
-- `transform(data)`, and registers what transform returns as a new material
-- config. transform returns nil to keep the original. Returns the new ids, or
-- nil. Results are remembered by `cache_key`, which must cover everything the
-- output depends on. `check_db`: ask DB:has first (the pattern + glow path
-- always did; the glow path opened unit material configs directly).
function M.derive(cache_key, source_ids, transform, check_db)
  local cached = derived[cache_key]
  if cached ~= nil then return cached or nil end
  derived[cache_key] = false

  if check_db and not DB:has(IDS_MATERIAL_CONFIG, source_ids) then return end
  local file = DB:open('material_config', source_ids)
  if not file or file:at_end() then return end

  local out = transform(ScriptSerializer:from_custom_xml(file:read()))
  if not out then return end

  local xml = ScriptSerializer:to_custom_xml(out):gsub('<(/?)table', '<%1materials')
  local path = write_tmp(xml)
  local new_ids = path:id()

  DB:create_entry(IDS_MATERIAL_CONFIG, new_ids, path)
  managers.dyn_resource:load(IDS_MATERIAL_CONFIG, new_ids, managers.dyn_resource.DYN_RESOURCES_PACKAGE)

  derived[cache_key] = new_ids
  return new_ids
end
