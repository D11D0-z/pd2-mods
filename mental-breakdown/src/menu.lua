-- Settings page under Options > Mod Options > Mental Breakdown.
-- Saved to <PAYDAY 2>/mods/saves/mental_breakdown.json.

local GLOW_TESTS = { 'full', 'copy' } -- see src/custom-shaders.lua

MB.settings_path = SavePath .. 'mental_breakdown.json'
MB.settings = {
  mode = 'pattern',    -- always 'pattern' (the Skin mode option was removed)
  speed = 1,           -- multiplier on every skin's scroll, spin and pulse speed
  skin_speeds = {},    -- skin_id -> extra multiplier for that skin (default 1)
  skin_glow = true,    -- scrolling glow on top of pattern mode (custom shader), always on
  glow_test = 'full',  -- which custom shader 'Pattern + glow' uses: 'full' or a test variant
}

function MB:load_settings()
  local data = self.read_json(self.settings_path)
  if not data then return end

  for k, v in pairs(data) do
    if self.settings[k] ~= nil and type(v) == type(self.settings[k]) then
      self.settings[k] = v
    end
  end

  -- Older saves had separate glow and pattern speeds; the glow one wins.
  if data.speed == nil then
    local old = tonumber(data.glow_speed) or tonumber(data.pattern_speed)
    if old then self.settings.speed = old end
  end
end

-- Speed for one skin: the global Speed slider times that skin's own slider.
function MB:speed_for(skin_id)
  local settings = self.settings or {}
  local own = skin_id and type(settings.skin_speeds) == 'table' and tonumber(settings.skin_speeds[skin_id]) or 1
  return (tonumber(settings.speed) or 1) * own
end

function MB:save_settings()
  local file = io.open(self.settings_path, 'w+')
  if file then
    file:write(json.encode(self.settings))
    file:close()
  end
end

MB:load_settings()

-- Pattern + glow is always on and every part uses pattern mode; both menu
-- options were removed. The boot script (wren/boot_shaders.wren) reads
-- "skin_glow":true from the saved file, so write it back if it differs. If
-- the crash guard (src/custom-shaders.lua) turned glow off after a crash,
-- the next start runs without glow and this turns it back on for the one
-- after that. Within the run where the guard tripped, Global (which survives
-- level loads) remembers it, so later level loads do not turn glow back on.
local glow_tripped = Global and Global.mb_skin_glow_tripped
if glow_tripped then
  MB.settings.skin_glow = false
elseif MB.settings.mode ~= 'pattern' or MB.settings.skin_glow ~= true then
  MB.settings.mode = 'pattern'
  MB.settings.skin_glow = true
  MB:save_settings()
end

local MENU_ID = 'mental_breakdown_options'
local SKIN_MENU_ID = 'mental_breakdown_skin_speeds'
local skin_speed_items = {} -- menu item id -> skin_id

local function glow_test_index()
  for i, key in ipairs(GLOW_TESTS) do
    if key == MB.settings.glow_test then return i end
  end
  return 1
end

Hooks:Add('LocalizationManagerPostInit', 'MentalBreakdown_settings_loc', function(loc)
  loc:add_localized_strings {
    mb_menu_title = 'Mental Breakdown',
    mb_menu_desc = 'Animated skin settings',
    mb_speed_title = 'Speed',
    mb_speed_desc = 'Multiplier on every skin\'s scroll speed (glow and pattern). 0 freezes it. Applies the next time a gun is equipped or built.',
    mb_skin_speeds_title = 'Speed per skin',
    mb_skin_speeds_desc = 'Set a scroll speed for each skin, on top of the Speed setting.',
    mb_skin_speed_desc = 'Multiplier on this skin\'s scroll speed, on top of Speed. 1 = normal, 0 freezes it. Applies the next time a gun is equipped or built.',
    mb_glow_test_title = 'Glow shader test',
    mb_glow_test_desc = 'Normal: skin + glow. Test 1 shows the skin without glow, through a copy of the game\'s skin shader, to find out what breaks. Applies the next time a gun is built.',
    mb_glow_test_full = 'Normal (skin + glow)',
    mb_glow_test_copy = 'Test 1: copied skin shader',
  }
end)

Hooks:Add('MenuManagerSetupCustomMenus', 'MentalBreakdown_settings_setup', function()
  MenuHelper:NewMenu(MENU_ID)
  MenuHelper:NewMenu(SKIN_MENU_ID)
end)

Hooks:Add('MenuManagerPopulateCustomMenus', 'MentalBreakdown_settings_populate', function()
  MenuCallbackHandler.mb_set_speed = function(_, item)
    MB.settings.speed = item:value()
    MB:save_settings()
  end

  MenuCallbackHandler.mb_set_skin_speed = function(_, item)
    local skin_id = skin_speed_items[item:name()]
    if not skin_id then return end
    if type(MB.settings.skin_speeds) ~= 'table' then MB.settings.skin_speeds = {} end
    MB.settings.skin_speeds[skin_id] = item:value()
    MB:save_settings()
  end

  MenuCallbackHandler.mb_set_glow_test = function(_, item)
    MB.settings.glow_test = GLOW_TESTS[item:value()] or 'full'
    MB:save_settings()
  end

  MenuHelper:AddMultipleChoice {
    id = 'mb_glow_test',
    title = 'mb_glow_test_title',
    desc = 'mb_glow_test_desc',
    callback = 'mb_set_glow_test',
    items = { 'mb_glow_test_full', 'mb_glow_test_copy' },
    value = glow_test_index(),
    menu_id = MENU_ID,
    priority = 4,
  }

  MenuHelper:AddSlider {
    id = 'mb_speed',
    title = 'mb_speed_title',
    desc = 'mb_speed_desc',
    callback = 'mb_set_speed',
    value = MB.settings.speed,
    min = 0,
    max = 5,
    step = 0.05,
    show_value = true,
    menu_id = MENU_ID,
    priority = 20,
  }

  -- One slider per installed skin, sorted by skin id. The title is the skin
  -- folder name (localized as mental_name_<skin_id> in init.lua).
  local ids = {}
  for skin_id in pairs(MB.skins or {}) do table.insert(ids, skin_id) end
  table.sort(ids)
  for i, skin_id in ipairs(ids) do
    local item_id = 'mb_skin_speed_' .. skin_id
    skin_speed_items[item_id] = skin_id
    local own = type(MB.settings.skin_speeds) == 'table' and tonumber(MB.settings.skin_speeds[skin_id]) or 1
    MenuHelper:AddSlider {
      id = item_id,
      title = 'mental_name_' .. skin_id,
      desc = 'mb_skin_speed_desc',
      callback = 'mb_set_skin_speed',
      value = own,
      min = 0,
      max = 5,
      step = 0.05,
      show_value = true,
      menu_id = SKIN_MENU_ID,
      priority = #ids - i + 1,
    }
  end
end)

Hooks:Add('MenuManagerBuildCustomMenus', 'MentalBreakdown_settings_build', function(_, nodes)
  nodes[SKIN_MENU_ID] = MenuHelper:BuildMenu(SKIN_MENU_ID)
  nodes[MENU_ID] = MenuHelper:BuildMenu(MENU_ID)
  MenuHelper:AddMenuItem(nodes[MENU_ID], SKIN_MENU_ID, 'mb_skin_speeds_title', 'mb_skin_speeds_desc')
  MenuHelper:AddMenuItem(nodes['blt_options'], MENU_ID, 'mb_menu_title', 'mb_menu_desc')
end)
