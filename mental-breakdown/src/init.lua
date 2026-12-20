MB = {
  root = ModPath,
  skin_root = 'mods/mental-breakdown-skins',
  tmp_root = string.format('%s/tmp', ModPath),
  skins = {},
  empty_texture = '@mental/empty',
  empty_texture_path = string.format('%s/empty.dds', ModPath),
  dlc = 'mental',
  locale = {
    mental_category_name = 'Animated'
  }
}

-- Reads a JSON file leniently: strips a UTF-8 BOM and trailing commas before
-- decoding, and logs instead of silently dropping the file when it is broken.
-- Returns nil when the file is missing or cannot be parsed.
function MB.read_json(path)
  if not SystemFS:exists(path) then return nil end

  local file = SystemFS:open(path, 'r')
  if not file then return nil end

  local text = ''
  if not file:at_end() then text = file:read() or '' end
  SystemFS:close(file)

  text = text:gsub('^\239\187\191', '')
  text = text:gsub(',(%s*[}%]])', '%1')

  local ok, data = pcall(json.decode, text)
  if ok and type(data) == 'table' then return data end

  log(string.format('[MentalBreakdown] Could not parse %s, using defaults', path))
end

MB.default_config = MB.read_json(string.format('%s/fallback.json', MB.root)) or MB.default_config

dofile(string.format('%s/src/menu.lua', MB.root))
dofile(string.format('%s/src/custom-shaders.lua', MB.root))
MB:check_shader_crash_marker()

function MB:localize(key, value)
  if self.locale.done then
    managers.localization:add_localized_strings { [key] = value }

    return
  end

  self.locale[key] = value
end

-- Walks t[k1][k2]... and returns nil as soon as a level is missing. Uses
-- select instead of packing the keys into a table, so the many config.get
-- calls made while a gun is built create no garbage.
local function safe_index(t, ...)
  for i = 1, select('#', ...) do
    if type(t) ~= 'table' then return end
    t = t[(select(i, ...))]
  end

  return t
end

-- Texture names already registered with DB:create_entry, so building a gun
-- does not register the same file again for every part and material.
local registered_textures = {}

local function make_config(args)
  local raw = args.raw

  local config = {
    skin_id = args.skin_id,
    skin_dir = args.skin_dir,
    fallback = MB.default_config,
    default = raw.default or raw,
    weapons = {},
  }

  config.icon = raw.icon or config.fallback.icon

  if raw.default then
    for k, v in pairs(raw) do
      if k ~= 'default' and k ~= 'icon' then
        config.weapons[k] = v
      end
    end
  end

  function config.get(weapon, attachment, ...)
    if not attachment then

      return config[weapon] or config.default[weapon] or config.fallback[weapon]
    end

    -- First value found, most specific first. Each lookup only runs when the
    -- ones before it found nothing (explicit nil checks, so false is kept).
    local v = safe_index(config.weapons, weapon, attachment, ...)
    if v ~= nil then return v end
    v = safe_index(config.weapons, weapon, ...)
    if v ~= nil then return v end
    v = safe_index(config.default, attachment, ...)
    if v ~= nil then return v end
    v = safe_index(config.default, ...)
    if v ~= nil then return v end
    return safe_index(config.fallback, ...)
  end

  function config.texture_path(...)
    local value = config.get(...)

    if value then
      return string.format('%s/%s', config.skin_dir, value)
    end
  end

  function config.texture(...)
    local value = config.get(...)

    if value then
      local name = string.format('@mental/%s/%s', config.skin_id, value)

      if not registered_textures[name] then
        registered_textures[name] = true
        DB:create_entry(
          Idstring 'texture',
          name:id(),
          string.format('%s/%s', config.skin_dir, value)
        )
      end

      return name
    end
  end

  return config
end

if SystemFS:exists(MB.tmp_root) then
  SystemFS:delete_file(MB.tmp_root)
end

SystemFS:make_dir(MB.tmp_root)

local texture_ids = Idstring 'texture'

DB:create_entry(
  texture_ids,
  MB.empty_texture:id(),
  MB.empty_texture_path
)

local function process_skin(dir)
  local skin_id = dir:gsub('[ -]', '_'):lower()
  local skin_dir = string.format('%s/%s/', MB.skin_root, dir)

  -- Many shared skins ship their settings as effects.json instead of config.json.
  local config = MB.read_json(skin_dir .. 'config.json')
    or MB.read_json(skin_dir .. 'effects.json')
    or {}

  config = make_config {
    skin_id = skin_id,
    skin_dir = skin_dir,
    raw = config
  }

  MB:localize('mental_name_' .. skin_id, dir)

  local icon_name = string.format('guis/dlcs/%s/textures/pd2/blackmarket/icons/weapon_color/%s', MB.dlc, skin_id)
  DB:create_entry(
    texture_ids,
    icon_name:id(),
    config.texture_path('icon') or MB.empty_texture_path
  )

  MB.skins[skin_id] = config
end

MB.registered_textures = registered_textures

-- A missing skins folder means no skins, not a startup error.
if SystemFS:exists(MB.skin_root) then
  for _, dir in ipairs(SystemFS:list(MB.skin_root, true) or {}) do
    process_skin(dir)
  end
else
  log(string.format('[MentalBreakdown] Skin folder %s not found, no skins loaded', MB.skin_root))
end
