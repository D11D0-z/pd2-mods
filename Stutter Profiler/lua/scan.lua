local SP = StutterProfiler
local wrap = SP.wrap
local is_wrapper = SP.is_wrapper
local stats_of = SP.stats_of
local source_mod = SP.source_mod
local never_wrap = SP.never_wrap
local now = SP.now

local function refresh_never_wrap()
	for _, f in ipairs({ unpack, ipairs, pairs, next, select, type, tostring, tonumber }) do
		never_wrap[f] = true
	end
	local core_code = rawget(_G, "CoreCode")
	for _, f in ipairs({ rawget(_G, "alive") or false, type(core_code) == "table" and rawget(core_code, "alive") or false }) do
		if type(f) == "function" then
			never_wrap[f] = true
		end
	end
	for _, lib in ipairs({ math, string, table }) do
		for _, f in pairs(lib) do
			if type(f) == "function" then
				never_wrap[f] = true
			end
		end
	end
end

SP.refresh_never_wrap = refresh_never_wrap
refresh_never_wrap()

local function source_of(fn)
	local info = debug and debug.getinfo and debug.getinfo(fn, "S")

	if not info or info.what == "C" then
		return nil
	end

	return info.source
end

local function wrap_originals(fn, label, level)
	level = level or 1

	if level > 4 or not (debug and debug.getupvalue and debug.setupvalue) then
		return
	end

	local own = source_of(fn)

	if not own then
		return
	end

	local index = 1

	while true do
		local name, value = debug.getupvalue(fn, index)

		if name == nil then
			break
		end

		if type(value) == "function" and not is_wrapper[value] and name ~= "alive" and not never_wrap[value] then
			local inner = source_of(value)

			if inner and inner ~= own and not SP.is_own(value) then
				local inner_label = label .. " -> original"
				local w = wrap(value, inner_label)

				if w ~= value then
					debug.setupvalue(fn, index, w)
					wrap_originals(value, inner_label, level + 1)
				end
			end
		end

		index = index + 1
	end
end

local function is_class(t)
	return type(t) == "table" and rawget(t, "__index") == t and type(rawget(t, "new")) == "function"
end

local function wrap_blt_hooks(object, method, label)
	local hooks = Hooks and Hooks._function_hooks and Hooks._function_hooks[object]
	local entry = hooks and hooks[method]

	if type(entry) ~= "table" then
		return false
	end

	if type(entry.original) == "function" and not is_wrapper[entry.original] then
		local original = entry.original
		local mod = source_mod(original)

		entry.original = wrap(original, label)

		if mod ~= "game" and mod ~= "SuperBLT" then
			wrap_originals(original, label)
		end
	end

	for _, kind in ipairs({ "pre", "post" }) do
		for _, hook in ipairs(entry.overrides and entry.overrides[kind] or {}) do
			if type(hook) == "table" and type(hook.func) == "function" then
				hook.func = wrap(hook.func, string.format("%s %shook '%s'", label, kind, tostring(hook.id)))
			end
		end
	end

	return true
end

local function profile_method(object, method, label)
	local fn = rawget(object, method)

	if type(fn) == "function" and not is_wrapper[fn] then
		local hooked = wrap_blt_hooks(object, method, label)
		local mod = source_mod(fn)

		if hooked and mod == "SuperBLT" then

			object[method] = wrap(fn, label .. " (hook dispatch)", "SuperBLT")
		else

			object[method] = wrap(fn, label)

			if mod ~= "game" and mod ~= "SuperBLT" then
				wrap_originals(fn, label)
			end
		end
	elseif type(fn) == "function" then
		wrap_blt_hooks(object, method, label)
	end
end

local function scan_classes()
	for name, value in pairs(_G) do
		if type(name) == "string" and is_class(value) and value ~= SP then
			for _, method in ipairs(SP.UPDATE_METHODS) do
				profile_method(value, method, name .. ":" .. method)
			end
		end
	end
end

local UPDATE_HOOKS = { "GameSetupUpdate", "GameSetupPausedUpdate", "MenuUpdate" }

local function scan_blt_hooks()
	local registered = Hooks and Hooks._registered_hooks

	for _, key in ipairs(UPDATE_HOOKS) do
		for _, hook in pairs(registered and registered[key] or {}) do
			if type(hook) == "table" and type(hook.func) == "function" then
				hook.func = wrap(hook.func, string.format("BLT %s '%s'", key, tostring(hook.id)))
			end
		end
	end
end

local function scan_beardlib()
	local beardlib = rawget(_G, "BeardLib")

	if type(beardlib) ~= "table" then
		return
	end

	for _, list in ipairs({ "_updaters", "_paused_updaters" }) do
		local updaters = rawget(beardlib, list)

		if type(updaters) == "table" then
			for id, fn in pairs(updaters) do
				if type(fn) == "function" and not is_wrapper[fn] then
					updaters[id] = wrap(fn, string.format("BeardLib updater '%s'", tostring(id)))
				end
			end
		end
	end
end

local function scan_modkit_tasks()
	local kit = rawget(_G, "ModKit")

	if kit and kit.each_task then
		kit.each_task(function(id, fn)
			if type(fn) == "function" then
				return wrap(fn, string.format("ModKit task '%s'", tostring(id)))
			end
		end)
	end
end

local function scan_specials()
	if type(rawget(_G, "safe_spawn_unit")) == "function" then
		safe_spawn_unit = wrap(safe_spawn_unit, "safe_spawn_unit (spawning units)", nil, "spawn")
		SP.spawn_stats = stats_of[safe_spawn_unit] or SP.spawn_stats
	end

	local drm = rawget(_G, "DynamicResourceManager")

	if is_class(drm) and type(rawget(drm, "load")) == "function" then
		drm.load = wrap(drm.load, "DynamicResourceManager:load (loading assets)", nil, "load")
		SP.load_stats = stats_of[drm.load] or SP.load_stats
	end

	local hud = rawget(_G, "HUDManager")

	if is_class(hud) then
		profile_method(hud, "add_waypoint", "HUDManager:add_waypoint (new HUD waypoint)")
		profile_method(hud, "remove_waypoint", "HUDManager:remove_waypoint")
		profile_method(hud, "_update_waypoints", "HUDManager:_update_waypoints")
	end

	local groupai = rawget(_G, "GroupAIStateBase")

	if is_class(groupai) then
		profile_method(groupai, "on_criminal_suspicion_progress", "GroupAIStateBase:on_criminal_suspicion_progress (detection icons)")
	end

	local dsi = rawget(_G, "DynamicSuspicionIndicatorsManager")

	if type(dsi) == "table" then
		profile_method(dsi, "_update", "DynamicSuspicionIndicators update")

		for _, part in ipairs({ { "WaypointOverlay", "update" }, { "WaypointOverlay", "attach" }, { "HudItem", "place_records" }, { "Detection", "collect" }, { "Records", "tick" } }) do
			local t = rawget(dsi, part[1])

			if type(t) == "table" then
				profile_method(t, part[2], string.format("DynamicSuspicionIndicators %s.%s", part[1], part[2]))
			end
		end
	end
end

function SP.scan()
	local start = now()

	refresh_never_wrap()

	scan_classes()
	scan_blt_hooks()
	scan_modkit_tasks()
	scan_beardlib()
	scan_specials()

	SP.scan_ms = (SP.scan_ms or 0) + (now() - start)
	SP.scans = (SP.scans or 0) + 1
end
