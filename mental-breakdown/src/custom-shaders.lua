-- Experimental: weapon skin shader + scrolling glow.
--
-- Two extra render templates: the game's weapon skin shader passes plus the
-- glow shader's "self_illumination" pass, all copied byte for byte from the
-- game's shaders/base, with the skin inputs plus self_illumination_texture,
-- uv_speed, il_bloom and il_multiplier.
--
-- Templates added while the game runs crashed its renderer every time
-- (2026-12-04, builds v5 to v7, whatever the load order), so they are loaded
-- when the game starts instead: wren/boot_shaders.wren (declared in
-- supermod.xml) hands the game merged copies of its shaders/base shader and
-- template files (built by tools/build_boot_shaders.py) when Pattern + glow is
-- on. This file checks that the game started with them and uses them.
--
-- In the first working boot (2026-12-04 06:31 local) the game took the merged
-- template file but never asked for shaders/base.shaders through the hook (the
-- d3d11 shader file is loaded some other way, or before SuperBLT starts). So
-- when only the templates were served, the methods they name are loaded from
-- the mod's own shaders/mb_skin_glow.shaders (tools/build_skin_glow.py, same
-- method names) with RenderDevice:load_shader_database, once per game start.
-- Loading shader databases while the game runs never crashed; adding
-- templates while it runs did.
--
-- The guns get the templates through their material configs: for pattern
-- parts, src/weapon-base.lua hands the game's skin code a copy of the part's
-- _cc material config pointed at the skin + glow template (glow_material_config).
-- An older way switched finished materials over with set_render_template
-- (MB:apply_skin_glow); it lost the glow variables and was removed in v53.
--
-- A test template helps find out what breaks (Mod Options > Glow shader test):
--   copy  the skin passes only, without glow
--
-- A marker file is written before the first switch and removed once the game
-- has rendered for a while. If the game crashes in between, the marker is
-- still there on the next start and Pattern + glow switches itself off (the
-- start after that runs with the game's own shader files again).

local SKIN_TEMPLATE = 'generic_customizable:CUBE_ENVIRONMENT_MAPPING:DECAL_STICKER_UV2:DEPTH_SCALING:DIFFUSE_TEXTURE:GRADIENTMAP:NORMALMAP:PATTERN_GRADIENTMAP:PATTERN_GRADIENTMAP_ANGLE_OFFSET:PATTERN_UV2:WEAR_TEAR_MASKING'

MB.SKIN_TEMPLATE = SKIN_TEMPLATE
MB.GLOW_TESTS = { 'full', 'copy' }

local VARIANTS = {
  -- The game's glow defines, sorted into the skin template's name like every
  -- game template name (tools/build_*.py). The first name, ending in
  -- :MB_SELF_ILLUMINATION_UVANIM, drew the skin but never its glow pass.
  full = {
    template = 'generic_customizable:CUBE_ENVIRONMENT_MAPPING:DECAL_STICKER_UV2:DEPTH_SCALING:DIFFUSE_TEXTURE:GRADIENTMAP:NORMALMAP:PATTERN_GRADIENTMAP:PATTERN_GRADIENTMAP_ANGLE_OFFSET:PATTERN_UV2:SELF_ILLUMINATION:SELF_ILLUMINATION_BLOOM:SELF_ILLUMINATION_UVANIM:WEAR_TEAR_MASKING',
    label = 'skin + glow',
  },
  copy = { template = SKIN_TEMPLATE .. ':MB_TEST_SKIN_COPY', label = 'test: copied skin shader, no glow' },
}

-- New name for each new way of loading, so a marker left by an older build's
-- crash does not switch off a build that was never tried.
MB.crash_marker_path = SavePath .. 'mental_breakdown_shader_test_v17'
local OLD_CRASH_MARKERS = {
  'mental_breakdown_shader_test', 'mental_breakdown_shader_test_v6', 'mental_breakdown_shader_test_v7',
  'mental_breakdown_shader_test_v8', 'mental_breakdown_shader_test_v10'
}

local function write_file(path, content)
  local f = io.open(path, 'wb')
  if not f then return false end
  f:write(content)
  f:close()
  return true
end

local function read_file(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local content = f:read('*all')
  f:close()
  return content
end

-- Runs at startup: a leftover marker means the last test crashed.
function MB:check_shader_crash_marker()
  -- A marker from an older build says nothing about this one.
  for _, name in ipairs(OLD_CRASH_MARKERS) do
    local old_marker = SavePath .. name
    if SystemFS:exists(old_marker) then SystemFS:delete_file(old_marker) end
  end

  if not SystemFS:exists(self.crash_marker_path) then return end

  -- The game reloads all Lua on every level change, which kills the 20 second
  -- timers, but the Global table survives it (a real crash or restart clears
  -- it). If this game process wrote the marker, a test was cut short by a
  -- level change, not a crash. The next shader use starts a fresh test.
  if Global and (Global.mb_shader_tests_pending or 0) > 0 then
    Global.mb_shader_tests_pending = 0
    SystemFS:delete_file(self.crash_marker_path)
    return
  end

  local what = read_file(self.crash_marker_path) or ''
  log(string.format('[MentalBreakdown] Last skin glow test did not finish (crash?) [%s]. Turning skin glow off.', what))
  self.settings.skin_glow = false
  self.skin_glow_crashed = true
  -- Read by src/menu.lua on later level loads of this run (see there).
  if Global then Global.mb_skin_glow_tripped = true end
  self:save_settings()
  SystemFS:delete_file(self.crash_marker_path)
end

-- Starts a crash test the first time `tag` is used in this Lua state.
-- Once a test has passed, this game process has shown the shaders work, so
-- later level loads skip it. Before, every level load wrote the marker
-- again, and a crash of any kind (another mod, alt-F4) in the 5 seconds
-- after a load switched Pattern + glow off for the next start.
function MB:begin_shader_test(tag)
  if Global and Global.mb_shader_tests_passed and Global.mb_shader_tests_passed[tag] then return end

  self._tests_started = self._tests_started or {}
  if self._tests_started[tag] then return end
  self._tests_started[tag] = true

  write_file(self.crash_marker_path, tag)
  if Global then Global.mb_shader_tests_pending = (Global.mb_shader_tests_pending or 0) + 1 end

  -- Earlier crashes all came within a few frames. 20 seconds was long
  -- enough that quitting the game soon after looking at a gun left the
  -- marker behind and switched Pattern + glow off (2026-12-04 07:10).
  DelayedCalls:Add('MentalBreakdown_shader_test_' .. tag, 5, function()
    local pending = 0
    if Global then
      pending = math.max((Global.mb_shader_tests_pending or 1) - 1, 0)
      Global.mb_shader_tests_pending = pending
    end

    if pending == 0 and SystemFS:exists(MB.crash_marker_path) then
      SystemFS:delete_file(MB.crash_marker_path)
    end

    if Global then
      Global.mb_shader_tests_passed = Global.mb_shader_tests_passed or {}
      Global.mb_shader_tests_passed[tag] = true
    end

    log(string.format('[MentalBreakdown] Skin glow test passed (%s).', tag))
  end)
end

-- Readable summary of a render template as the game sees it, for the log.
local function template_info(name)
  if not (RenderTemplateDatabase and RenderTemplateDatabase.render_template) then
    return 'cannot check (no RenderTemplateDatabase)'
  end

  local ok, template = pcall(RenderTemplateDatabase.render_template, RenderTemplateDatabase, Idstring(name))
  if not ok then return 'error: ' .. tostring(template) end
  if not template then return 'MISSING' end

  local ok_vars, vars = pcall(function() return template:variables() end)
  if not ok_vars or type(vars) ~= 'table' then return 'found (variables unreadable)' end

  local types = {}
  for _, var in ipairs(vars) do types[#types + 1] = tostring(var.type) end

  return string.format('found, %d variables (%s)', #vars, table.concat(types, ','))
end

-- true / false, or nil when the game gives no way to check.
local function template_registered(name)
  if not (RenderTemplateDatabase and RenderTemplateDatabase.render_template) then return nil end

  local ok, template = pcall(RenderTemplateDatabase.render_template, RenderTemplateDatabase, Idstring(name))
  if not ok then return nil end
  return template ~= nil
end

-- true / false, or nil when the game gives no way to check.
local function all_templates_registered()
  for _, key in ipairs(MB.GLOW_TESTS) do
    local registered = template_registered(VARIANTS[key].template)
    if registered ~= true then return registered end
  end
  return true
end

-- What wren/boot_shaders.wren did when this game started, read from the BLT
-- log: the lines after the last "Scanning for signatures" belong to this run.
local function scan_boot_log(path)
  local state = { log_found = false }
  local f = io.open(path, 'r')
  if not f then return state end

  for line in f:lines() do
    if line:find('Scanning for signatures', 1, true) then
      state = { log_found = true }
    elseif line:find('[MentalBreakdown] boot:', 1, true) then
      if line:find('served shaders/base.shaders', 1, true) then state.shaders = true end
      if line:find('served shaders/base.render_template_database', 1, true) then state.templates = true end
      if line:find('hooked shaders/base', 1, true) then state.hooked = true end
    end
  end
  f:close()

  return state
end

local function boot_state()
  if Global and Global.mb_boot_state then return Global.mb_boot_state end

  -- BLT names its log by date. A game started before midnight wrote its boot
  -- lines to the previous day's file, so that one is read when today's file
  -- has no start of a run in it.
  local state = scan_boot_log(string.format('mods/logs/%s_log.txt', os.date('%Y_%m_%d')))
  if not state.log_found then
    state = scan_boot_log(string.format('mods/logs/%s_log.txt', os.date('%Y_%m_%d', os.time() - 86400)))
  end

  if Global then Global.mb_boot_state = state end
  return state
end

local RUNTIME_SHADERS_NAME = 'mods/mental-breakdown/shaders/mb_skin_glow'

-- Loads the mod's own shader database (the methods the boot templates name),
-- once per game start. Returns true when it is loaded.
local function load_runtime_shaders(mb)
  if Global and Global.mb_runtime_shaders_state then
    return Global.mb_runtime_shaders_state == 'loaded'
  end

  local path = string.format('%s/shaders/mb_skin_glow.shaders', mb.root)
  if not SystemFS:exists(path) then
    log('[MentalBreakdown] shaders/mb_skin_glow.shaders is missing, leaving skins as they are.')
    if Global then Global.mb_runtime_shaders_state = 'failed' end
    return false
  end
  if not (RenderDevice and RenderDevice.load_shader_database) then
    log('[MentalBreakdown] This game version cannot load shader databases.')
    if Global then Global.mb_runtime_shaders_state = 'failed' end
    return false
  end

  mb:begin_shader_test('load shaders')
  local ok, err = pcall(function()
    DB:create_entry(Idstring('shaders'), Idstring(RUNTIME_SHADERS_NAME), path)
    RenderDevice:load_shader_database(Idstring(RUNTIME_SHADERS_NAME))
  end)
  if Global then Global.mb_runtime_shaders_state = ok and 'loaded' or 'failed' end

  if not ok then
    log('[MentalBreakdown] Loading shaders/mb_skin_glow.shaders failed: ' .. tostring(err))
    return false
  end
  log('[MentalBreakdown] Loaded shaders/mb_skin_glow.shaders for the boot templates.')
  return true
end

-- Returns true when the skin glow templates and their shaders are loaded.
function MB:load_custom_shaders()
  -- Checked first, so switching it off in Mod Options works straight away.
  if not (self.settings and self.settings.skin_glow) then return false end

  if self._custom_shaders ~= nil then return self._custom_shaders end
  self._custom_shaders = false

  local registered = all_templates_registered()
  local boot = boot_state()

  if not (Global and Global.mb_boot_logged) then
    if Global then Global.mb_boot_logged = true end
    log(string.format('[MentalBreakdown] Boot shaders: hooked %s, shaders served %s, templates served %s, templates %s',
      tostring(boot.hooked == true), tostring(boot.shaders == true), tostring(boot.templates == true),
      registered == true and 'registered' or registered == false and 'missing' or 'cannot check'))
    log('[MentalBreakdown] Template check, game skin: ' .. template_info(SKIN_TEMPLATE))
    for _, key in ipairs(self.GLOW_TESTS) do
      log(string.format('[MentalBreakdown] Template check, %s: %s', key, template_info(VARIANTS[key].template)))
    end
  end

  if registered == false then
    if not boot.hooked then
      log('[MentalBreakdown] Pattern + glow needs a game restart after switching it on.')
    end
    return false
  end

  if not boot.templates then
    log('[MentalBreakdown] The game did not load the merged template file this run, leaving skins as they are.')
    return false
  end

  -- Templates without their shaders would break the renderer: if the merged
  -- shader file was not served, load the mod's own copy of those methods.
  if not boot.shaders and not load_runtime_shaders(self) then
    return false
  end

  self._custom_shaders = true
  return true
end

function MB:skin_glow_variant()
  local key = self.settings and self.settings.glow_test
  if not VARIANTS[key] then key = 'full' end
  return key, VARIANTS[key]
end
