if _G.StutterProfiler and _G.StutterProfiler.loaded then
	return
end

local SP = _G.StutterProfiler or {}
_G.StutterProfiler = SP
SP.loaded = true

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

SP.settings = ModKit.settings((SavePath or "mods/saves/") .. "stutter_profiler.json", { enabled = false, frame_log = true, track_menu = false, load_timer = false })
SP.REPORT_DIR = "mods/logs/stutter_profiler/"

ModKit.every("sp_load_times", 2, function()
	local LT = rawget(_G, "StutterLoadTimes")

	if LT then
		pcall(LT.report)
	end

	return false
end, "menu game")

SP.WARMUP_MS = 5000
SP.REPORT_EVERY_MS = 30000
SP.RESCAN_AT_MS = { 0, 1000, 3000, 6000, 10000, 20000 }
SP.RESCAN_EVERY_MS = 15000
SP.KEEP_REPORTS = 30
SP.MAX_STUTTERS = 400
SP.UPDATE_METHODS = { "update", "paused_update", "late_update" }

local function log_line(text)
	if log then
		log("[Stutter Profiler] " .. tostring(text))
	end
end

local now, timer_name

do
	local loaded = rawget(_G, "package") and package.loaded
	local ffi = type(loaded) == "table" and rawget(loaded, "ffi") or nil
	local ok = ffi ~= nil

	if ok and type(ffi) == "table" and ffi.cdef then
		pcall(ffi.cdef, "int QueryPerformanceCounter(int64_t *count); int QueryPerformanceFrequency(int64_t *frequency);")

		local ok2, timer = pcall(function()
			local buffer = ffi.new("int64_t[1]")

			if ffi.C.QueryPerformanceFrequency(buffer) == 0 then
				return nil
			end

			local to_ms = 1000 / tonumber(buffer[0])
			local counter = ffi.C.QueryPerformanceCounter

			counter(buffer)

			local base = buffer[0]

			return function()
				counter(buffer)
				return tonumber(buffer[0] - base) * to_ms
			end
		end)

		if ok2 and type(timer) == "function" then
			now, timer_name = timer, "high resolution (QueryPerformanceCounter)"
		end
	end

	if not now then
		local clock = os.clock

		now = function()
			return clock() * 1000
		end
		timer_name = "os.clock (1 ms steps; per-call times are averages)"
	end
end

SP.now = now

local wall_offset, wall_last_t, wall_last_tick

local function wall_calibrate(tick_ms)
	if wall_offset or not os.time then
		return
	end

	local t = os.time()

	if wall_last_t and t ~= wall_last_t then
		wall_offset = t - (wall_last_tick + tick_ms) / 2000
	end

	wall_last_t, wall_last_tick = t, tick_ms
end

function SP.wall_time(tick_ms)
	if wall_offset then
		return wall_offset + tick_ms / 1000, true
	end

	return os.time and os.time() or 0, false
end

local active = false
local depth = 0
local child = {}
local child_kb = {}
local frame_lua = 0
local gc_count = collectgarbage

local touched, touched_n = {}, 0

local stats_list = {}
local wrapped = {}
local is_wrapper = {}
local stats_of = {}

SP.stats_list = stats_list
SP.is_wrapper = is_wrapper
SP.stats_of = stats_of
SP.log = log_line
SP.timer_name = timer_name

local function new_stats(name, mod, kind)
	local s = {
		name = name,
		mod = mod,
		kind = kind,
		calls = 0,
		self = 0,
		total = 0,
		max = 0,
		frame_self = 0,
		frame_calls = 0,
		touched = false,
		stutter_self = 0,
		stutter_hits = 0,
		alloc_kb = 0,
		gc_inside = 0
	}

	stats_list[#stats_list + 1] = s

	return s
end

local function finish(s, start, kb_start, ...)
	local kb = gc_count("count") - kb_start
	local elapsed = now() - start
	local own = elapsed
	local d = depth
	local own_kb = kb

	if kb < 0 then
		kb, own_kb = 0, 0
		s.gc_inside = s.gc_inside + 1
	end

	if d > 0 then
		own = elapsed - child[d]

		own_kb = own_kb - child_kb[d]
		if own_kb < 0 then
			own_kb = 0
		end
		depth = d - 1

		if d > 1 then
			child[d - 1] = child[d - 1] + elapsed
			child_kb[d - 1] = child_kb[d - 1] + kb
		else
			frame_lua = frame_lua + elapsed
		end
	else
		frame_lua = frame_lua + elapsed
	end

	s.alloc_kb = s.alloc_kb + own_kb

	s.calls = s.calls + 1
	s.self = s.self + own
	s.total = s.total + elapsed

	if elapsed > s.max then
		s.max = elapsed
	end

	if not s.touched then
		s.touched = true
		touched_n = touched_n + 1
		touched[touched_n] = s
	end

	s.frame_self = s.frame_self + own
	s.frame_calls = s.frame_calls + 1

	return ...
end

local xpcall = rawget(_G, "xpcall")

local function on_error(err)
	if type(err) == "string" then
		return debug.traceback(err, 2)
	end

	return err
end

local function finish_checked(s, start, kb_start, d, ok, ...)
	if not ok then
		depth = d - 1
		error((...), 0)
	end

	return finish(s, start, kb_start, ...)
end

local function make_wrapper(fn, s)
	return function(...)
		if not active then
			return fn(...)
		end

		local d = depth + 1

		depth = d
		child[d] = 0
		child_kb[d] = 0

		local kb_start = gc_count("count")
		local start = now()

		if xpcall then
			return finish_checked(s, start, kb_start, d, xpcall(fn, on_error, ...))
		end

		return finish(s, start, kb_start, fn(...))
	end
end

local function source_mod(fn)
	local info = debug and debug.getinfo and debug.getinfo(fn, "S")
	local source = info and info.source or ""
	local mod = source:match("[Mm][Oo][Dd][Ss][/\\]([^/\\]+)[/\\]")

	if mod == "base" then
		return "SuperBLT"
	end

	return mod or "game"
end

SP.source_mod = source_mod

local own_dir = (debug.getinfo(1, "S").source or ""):match("^(.*[/\\])") or ""

local function is_own(fn)
	local info = debug.getinfo(fn, "S")

	return info and info.source:sub(1, #own_dir) == own_dir
end

SP.is_own = is_own

local never_wrap = setmetatable({}, { __mode = "k" })

SP.never_wrap = never_wrap

local function wrap(fn, name, mod, kind)
	if type(fn) ~= "function" or is_wrapper[fn] or is_own(fn) or never_wrap[fn] then
		return fn
	end

	local w = wrapped[fn]

	if not w then
		local s = new_stats(name, mod or source_mod(fn), kind)

		w = make_wrapper(fn, s)
		wrapped[fn] = w
		is_wrapper[w] = true
		stats_of[w] = s
	end

	return w
end

SP.wrap = wrap

SP.HIST_STEP = 0.25
SP.HIST_MAX = 2000

local HIST_STEP = SP.HIST_STEP
local HIST_MAX = SP.HIST_MAX

local session

local function new_session()
	local s = {
		started = now(),
		date = os.date and os.date("%Y-%m-%d %H:%M:%S") or "?",
		file_date = os.date and os.date("%Y-%m-%d_%H-%M-%S") or tostring(math.floor(now())),
		frames = 0,
		frame_ms = 0,
		lua_ms = 0,
		max_frame = 0,
		hist = {},
		over = 0,
		ema = nil,
		stutters = {},
		stutter_count = 0,
		stutter_ms = 0,
		stutter_lua = 0,
		stutter_other = 0,
		stutter_gc_cycles = 0,
		gc_alloc_kb = 0,
		gc_cycles = 0,
		gc_kb = collectgarbage("count"),
		gc_peak_kb = collectgarbage("count"),
		last_tick = nil,
		last_report = now(),
		next_scan = 1
	}

	for i = 0, HIST_MAX do
		s.hist[i] = 0
	end

	for _, stats in ipairs(stats_list) do
		stats.calls, stats.self, stats.total, stats.max = 0, 0, 0, 0
		stats.alloc_kb, stats.gc_inside = 0, 0
		stats.stutter_self, stats.stutter_hits = 0, 0
	end

	return s
end

local function reset_frame()
	for i = 1, touched_n do
		local s = touched[i]

		s.frame_self = 0
		s.frame_calls = 0
		s.touched = false
		touched[i] = nil
	end

	touched_n = 0
	frame_lua = 0
end

local profiler_stats = new_stats("Stutter Profiler (itself: frame bookkeeping, scans, writing reports)", "Stutter Profiler")
SP.profiler_stats = profiler_stats

local gc_probe = setmetatable({}, { __mode = "k" })

gc_probe[{}] = true

function SP.gc_cycle_finished()
	if next(gc_probe) == nil then
		gc_probe[{}] = true
		return true
	end

	return false
end

local function record_stutter(frame_ms, gc_alloc, gc_cycle)
	local s = session
	local top = {}

	for i = 1, touched_n do
		local stats = touched[i]

		stats.stutter_self = stats.stutter_self + stats.frame_self
		stats.stutter_hits = stats.stutter_hits + 1

		local inserted = false

		for j = 1, #top do
			if stats.frame_self > top[j].frame_self then
				table.insert(top, j, stats)
				inserted = true
				break
			end
		end

		if not inserted then
			top[#top + 1] = stats
		end

		if #top > 4 then
			top[5] = nil
		end
	end

	s.stutter_count = s.stutter_count + 1
	s.stutter_ms = s.stutter_ms + frame_ms
	s.stutter_lua = s.stutter_lua + frame_lua
	s.stutter_other = s.stutter_other + math.max(frame_ms - frame_lua, 0)

	if gc_cycle then
		s.stutter_gc_cycles = s.stutter_gc_cycles + 1
	end

	if #s.stutters < SP.MAX_STUTTERS then
		local record = {
			at = (now() - s.started) / 1000,
			ms = frame_ms,
			lua = frame_lua,
			gc_kb = gc_alloc,
			gc_cycle = gc_cycle,
			spawns = SP.spawn_stats and SP.spawn_stats.frame_calls or 0,
			loads = SP.load_stats and SP.load_stats.frame_calls or 0,
			top = {}
		}

		for _, stats in ipairs(top) do
			record.top[#record.top + 1] = { name = stats.name, mod = stats.mod, ms = stats.frame_self }
		end

		s.stutters[#s.stutters + 1] = record
	end
end

function SP.tick()
	if not active or not session then
		return
	end

	local s = session
	local tick_start = now()
	local g = rawget(_G, "Global")

	if g then
		local previous = g.stutter_profiler_last_tick

		if not s.load_checked then
			s.load_checked = true

			if previous and tick_start > previous then
				pcall(SP.log_load, tick_start - previous)
			end
		end

		g.stutter_profiler_last_tick = tick_start
	end

	if SP.chat_pending then
		pcall(SP.chat_load)
	end

	if not SP.settings.track_menu and SP.in_menu() then
		s.last_tick = nil
		reset_frame()
		return
	end

	wall_calibrate(tick_start)

	if depth > 8 then
		depth = 0
	end

	local gc_kb = collectgarbage("count")
	local gc_alloc = gc_kb - s.gc_kb
	local gc_cycle = false

	s.gc_kb = gc_kb
	s.gc_peak_kb = math.max(s.gc_peak_kb, gc_kb)

	if not s.last_tick then
		s.last_tick = tick_start
		reset_frame()
		return
	end

	local frame_ms = tick_start - s.last_tick

	if frame_ms < 0.2 then
		return
	end

	s.last_tick = tick_start
	gc_cycle = SP.gc_cycle_finished()

	if tick_start - s.started >= SP.WARMUP_MS then

		if not s.warm then
			s.warm = true

			for _, stats in ipairs(stats_list) do
				stats.calls, stats.self, stats.total, stats.max = 0, 0, 0, 0
				stats.alloc_kb, stats.gc_inside = 0, 0
			end

			reset_frame()
			return
		end

		s.frames = s.frames + 1
		s.frame_ms = s.frame_ms + frame_ms
		s.lua_ms = s.lua_ms + frame_lua
		s.max_frame = math.max(s.max_frame, frame_ms)

		if gc_cycle then
			s.gc_cycles = s.gc_cycles + 1
		end

		if gc_alloc > 0 then
			s.gc_alloc_kb = s.gc_alloc_kb + gc_alloc
		end

		local bucket = math.floor(frame_ms / HIST_STEP)

		if bucket > HIST_MAX then
			s.over = s.over + 1
		else
			s.hist[bucket] = s.hist[bucket] + 1
		end

		local ema = s.ema or frame_ms

		local is_stutter = s.ema and frame_ms > math.max(ema * 2, ema + 12) or false

		if is_stutter then
			record_stutter(frame_ms, math.max(gc_alloc, 0), gc_cycle)

			s.slow_run = (s.slow_run or 0) + 1

			if s.slow_run >= 10 then
				s.ema = frame_ms
				s.slow_run = 0
			end
		else
			s.ema = ema + (frame_ms - ema) * 0.05
			s.slow_run = 0
		end

		if SP.settings.frame_log then
			SP.log_frame(frame_ms, frame_lua, gc_alloc, gc_cycle, is_stutter, tick_start - s.started, touched, touched_n)
		end
	end

	reset_frame()

	local elapsed = tick_start - s.started
	local due_scan = SP.RESCAN_AT_MS[s.next_scan] or (SP.RESCAN_AT_MS[#SP.RESCAN_AT_MS] + (s.next_scan - #SP.RESCAN_AT_MS) * SP.RESCAN_EVERY_MS)

	if elapsed >= due_scan then
		s.next_scan = s.next_scan + 1
		SP.scan()
	end

	if tick_start - s.last_report >= SP.REPORT_EVERY_MS then
		s.last_report = tick_start
		SP.write_report()
	end

	local own = now() - tick_start

	profiler_stats.calls = profiler_stats.calls + 1
	profiler_stats.self = profiler_stats.self + own
	profiler_stats.total = profiler_stats.total + own
	profiler_stats.max = math.max(profiler_stats.max, own)
	profiler_stats.frame_self = own
	profiler_stats.touched = true
	touched_n = touched_n + 1
	touched[touched_n] = profiler_stats

	if depth > 0 then
		child[depth] = child[depth] + own
	else
		frame_lua = frame_lua + own
	end
end

function SP.start()
	if active then
		return
	end

	SP.frame_log_reset()
	session = new_session()
	SP.session = session
	SP.scan()
	reset_frame()
	depth = 0
	active = true
	log_line("profiling started (" .. SP.where() .. ", timer: " .. timer_name .. ")")
end

function SP.stop()
	if not active then
		return
	end

	SP.write_report()
	SP.frame_log_close()
	active = false

	if rawget(_G, "Global") then
		Global.stutter_profiler_last_tick = nil
	end

	log_line("profiling stopped; report: " .. tostring(SP.last_report_path))
end

function SP.is_active()
	return active
end

function SP.set_enabled(enabled)
	SP.settings.enabled = enabled and true or false
	ModKit.save(SP.settings)

	if SP.settings.enabled then
		SP.start()
	else
		SP.stop()
	end
end

dofile(ModPath .. "lua/scan.lua")
dofile(ModPath .. "lua/report.lua")
dofile(ModPath .. "lua/framelog.lua")

local function hook_menu_tick()
	if SP.menu_tick_hooked or type(rawget(_G, "MenuSetup")) ~= "table" or type(MenuSetup.update) ~= "function" then
		return
	end

	SP.menu_tick_hooked = true
	Hooks:PreHook(MenuSetup, "update", "StutterProfiler_menu_tick", function()
		SP.tick()
	end)
end

Hooks:Add("GameSetupUpdate", "StutterProfiler_tick_GameSetupUpdate", SP.tick)
Hooks:Add("GameSetupPausedUpdate", "StutterProfiler_tick_GameSetupPausedUpdate", SP.tick)
Hooks:Add("MenuUpdate", "StutterProfiler_tick_MenuUpdate", function()
	if not SP.menu_tick_hooked then
		SP.tick()
	end
end)

ModKit.every("StutterProfiler_autostart", 0, function()
	hook_menu_tick()

	if SP.settings.enabled and not active and not SP.autostarted then
		SP.autostarted = true
		SP.start()
	end

	return false
end)
