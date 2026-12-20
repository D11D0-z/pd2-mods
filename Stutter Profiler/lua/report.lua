local SP = StutterProfiler
local now = SP.now
local log_line = SP.log
local stats_list = SP.stats_list
local HIST_STEP = SP.HIST_STEP
local HIST_MAX = SP.HIST_MAX

local function percentile_ms(s, fraction)
	local target = (s.frames - s.over) * fraction
	local count = 0

	for i = 0, HIST_MAX do
		count = count + s.hist[i]

		if count >= target then
			return (i + 0.5) * HIST_STEP
		end
	end

	return HIST_MAX * HIST_STEP
end

local function fps(ms)
	return ms > 0 and 1000 / ms or 0
end

local function pad(text, width)
	text = tostring(text)

	if #text >= width then
		return text:sub(1, width)
	end

	return text .. string.rep(" ", width - #text)
end

local function duration(seconds)
	seconds = math.floor(seconds)

	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function in_menu()
	return rawget(_G, "MenuSetup") ~= nil
end

local function where()
	if in_menu() then
		return "menu"
	end

	local level = managers and managers.job and managers.job.current_level_id and managers.job:current_level_id()

	if not level and Global and Global.level_data then
		level = Global.level_data.level_id
	end

	return (tostring(level or "heist"):gsub("[^%w_%-]", "_"))
end

SP.in_menu = in_menu
SP.where = where

function SP.causes(limit)
	local s = SP.session
	local causes = {}

	if not s or s.stutter_count == 0 then
		return causes
	end

	causes[#causes + 1] = {
		name = "Engine / unprofiled (rendering, physics, streaming, GPU, non-update Lua)",
		mod = "-",
		ms = s.stutter_other
	}

	for _, stats in ipairs(stats_list) do
		if stats.stutter_self > 0 then
			causes[#causes + 1] = { name = stats.name, mod = stats.mod, ms = stats.stutter_self, stats = stats }
		end
	end

	table.sort(causes, function(a, b) return a.ms > b.ms end)

	while limit and #causes > limit do
		causes[#causes] = nil
	end

	return causes
end

function SP.summary()
	local s = SP.session

	if not s or s.frames == 0 then
		return "Stutter Profiler: no frames measured yet" .. (SP.is_active() and " (still warming up)." or " (profiling is off).")
	end

	local seconds = s.frame_ms / 1000
	local text = string.format("%d stutters in %s, avg %.0f FPS, 1%% low %.0f FPS.", s.stutter_count, duration(seconds),
		fps(s.frame_ms / s.frames), fps(percentile_ms(s, 0.99)))
	local causes = SP.causes(3)

	if #causes > 0 then
		local parts = {}

		for _, cause in ipairs(causes) do
			parts[#parts + 1] = string.format("%s%s %.0f%%", cause.name:gsub(" %(.*", ""), cause.mod ~= "-" and (" [" .. cause.mod .. "]") or "",
				100 * cause.ms / s.stutter_ms)
		end

		text = text .. " Stutter time: " .. table.concat(parts, ", ") .. "."
	end

	local top

	for _, stats in ipairs(stats_list) do
		if stats.alloc_kb > 0 and (not top or stats.alloc_kb > top.alloc_kb) then
			top = stats
		end
	end

	if top then
		text = text .. string.format(" Most garbage: %s [%s] %.0f KB/s.", top.name, top.mod, top.alloc_kb / math.max(seconds, 0.001))
	end

	return text
end

local function ensure_dir()
	if type(rawget(_G, "file")) == "table" and file.DirectoryExists and file.CreateDirectory then
		if not file.DirectoryExists(SP.REPORT_DIR) then
			pcall(file.CreateDirectory, SP.REPORT_DIR)
		end

		return file.DirectoryExists(SP.REPORT_DIR) and SP.REPORT_DIR
	end

	return nil
end

SP.ensure_dir = ensure_dir

local function prune_reports(dir)
	if not (dir and file.GetFiles) then
		return
	end

	local ok, files = pcall(file.GetFiles, dir)

	if not ok or type(files) ~= "table" then
		return
	end

	local reports = {}

	for _, name in pairs(files) do
		if type(name) == "string" and name:match("%.txt$") then
			reports[#reports + 1] = name
		end
	end

	table.sort(reports)

	for i = 1, #reports - SP.KEEP_REPORTS do
		os.remove(dir .. reports[i])
	end
end

function SP.report_lines()
	local s = SP.session
	local lines = {}
	local function add(text) lines[#lines + 1] = text or "" end

	add("STUTTER PROFILER REPORT")
	add(string.format("Where: %s     Started: %s     Timer: %s", where(), s.date, SP.timer_name))
	add(string.format("Profiling %d functions (%d scans, %.1f ms total scanning).", #stats_list, SP.scans or 0, SP.scan_ms or 0))

	local pause = collectgarbage("setpause", 200)

	collectgarbage("setpause", pause)
	add(string.format("Lua garbage collector: pause %d (%s).", pause,
		pause == 200 and "game default: a cycle starts when memory reaches 2x the live data"
		or string.format("a cycle starts when memory reaches %.1fx the live data%s", pause / 100, rawget(_G, "LuaGCTuner") and ", set by Lua GC Tuner" or "")))
	add()

	if s.frames == 0 then
		add("No frames measured yet (the first " .. SP.WARMUP_MS / 1000 .. " seconds after loading are skipped).")
		return lines
	end

	local avg = s.frame_ms / s.frames
	local lua_avg = s.lua_ms / s.frames
	local seconds = s.frame_ms / 1000

	add("== FRAMES ==")
	add(string.format("Measured: %s, %d frames.  Average %.2f ms (%.0f FPS).  Median %.2f ms.", duration(seconds), s.frames, avg, fps(avg), percentile_ms(s, 0.5)))
	add(string.format("Slowest 1%%: %.1f ms (%.0f FPS).  Slowest 0.1%%: %.1f ms (%.0f FPS).  Worst frame: %.1f ms.",
		percentile_ms(s, 0.99), fps(percentile_ms(s, 0.99)), percentile_ms(s, 0.999), fps(percentile_ms(s, 0.999)), s.max_frame))
	add(string.format("Average frame: %.2f ms profiled Lua + %.2f ms engine/unprofiled (%.0f%% Lua).", lua_avg, avg - lua_avg, 100 * lua_avg / avg))
	add(string.format("Lua memory: %.0f KB allocated per second, %d full garbage-collection cycles (%.1f per minute), peak %.1f MB.",
		s.gc_alloc_kb / math.max(seconds, 0.001), s.gc_cycles, s.gc_cycles / math.max(seconds / 60, 0.001), s.gc_peak_kb / 1024))
	add()
	add("How to read this: if most of the frame or the stutter time is 'engine / unprofiled', the cause is")
	add("rendering, the GPU, physics or asset streaming, not mod Lua - lower graphics settings, texture")
	add("quality or the number of custom assets. Lua entries name the class and the mod in [brackets].")
	add()

	add("== STUTTERS ==")

	if s.stutter_count == 0 then
		add("No stutter frames (a frame at least 2x the usual frame time and 12 ms longer).")
	else
		add(string.format("%d stutter frames (%.1f per minute), %.0f ms in total: %.0f%% engine/unprofiled, %.0f%% profiled Lua.",
			s.stutter_count, s.stutter_count / math.max(seconds / 60, 0.001), s.stutter_ms,
			100 * s.stutter_other / s.stutter_ms, 100 * s.stutter_lua / s.stutter_ms))
		add(string.format("%d of them had a full Lua garbage-collection cycle finish in that frame.", s.stutter_gc_cycles))
		add()
		add("What the stutter frames were spent on (share of all stutter time; 'normal' = average per normal frame):")

		for i, cause in ipairs(SP.causes(25)) do
			local normal = ""

			if cause.stats then
				local normal_frames = math.max(s.frames - s.stutter_count, 1)
				local normal_ms = (cause.stats.self - cause.stats.stutter_self) / normal_frames

				normal = string.format("  (in a stutter: %.2f ms, normal: %.3f ms)", cause.ms / math.max(cause.stats.stutter_hits, 1), normal_ms)
			end

			add(string.format("%2d. %5.1f%%  %s%s%s", i, 100 * cause.ms / s.stutter_ms, cause.name, cause.mod ~= "-" and (" [" .. cause.mod .. "]") or "", normal))
		end

		add()
		add("Worst stutter frames:")

		local worst = {}

		for _, record in ipairs(s.stutters) do
			worst[#worst + 1] = record
		end

		table.sort(worst, function(a, b) return a.ms > b.ms end)

		for i = 1, math.min(#worst, 40) do
			local r = worst[i]
			local extras = {}

			if r.gc_cycle then
				extras[#extras + 1] = "GC finished"
			elseif r.gc_kb > 256 then
				extras[#extras + 1] = string.format("%.0f KB allocated", r.gc_kb)
			end

			if r.spawns > 0 then
				extras[#extras + 1] = r.spawns .. " unit spawns"
			end

			if r.loads > 0 then
				extras[#extras + 1] = r.loads .. " asset loads"
			end

			local top = {}

			for _, item in ipairs(r.top) do
				if item.ms >= 0.05 then
					top[#top + 1] = string.format("%s [%s] %.1f", item.name, item.mod, item.ms)
				end
			end

			add(string.format("  at %s  %6.1f ms = Lua %5.1f + other %6.1f%s", duration(r.at), r.ms, r.lua, math.max(r.ms - r.lua, 0),
				#extras > 0 and ("  (" .. table.concat(extras, ", ") .. ")") or ""))

			if #top > 0 then
				add("        " .. table.concat(top, ";  "))
			end
		end
	end

	add()
	add("== EVERY FRAME (low FPS) ==")
	add("Average Lua cost per frame, biggest first:")

	local by_cost = {}

	for _, stats in ipairs(stats_list) do
		if stats.calls > 0 then
			by_cost[#by_cost + 1] = stats
		end
	end

	table.sort(by_cost, function(a, b) return a.self > b.self end)

	add("   ms/frame  calls/frame  worst call  function [mod]")

	for i = 1, math.min(#by_cost, 40) do
		local stats = by_cost[i]

		add(string.format("  %9.3f  %11.1f  %8.2f ms  %s [%s]", stats.self / s.frames, stats.calls / s.frames, stats.max, stats.name, stats.mod))
	end

	add()
	add("== BY MOD ==")
	add("Average Lua cost per frame and in stutters, grouped by where the code comes from:")

	local mods, mod_list = {}, {}

	for _, stats in ipairs(stats_list) do
		if stats.calls > 0 then
			local m = mods[stats.mod]

			if not m then
				m = { name = stats.mod, self = 0, stutter = 0, max = 0, alloc = 0 }
				mods[stats.mod] = m
				mod_list[#mod_list + 1] = m
			end

			m.self = m.self + stats.self
			m.stutter = m.stutter + stats.stutter_self
			m.max = math.max(m.max, stats.max)
			m.alloc = m.alloc + stats.alloc_kb
		end
	end

	table.sort(mod_list, function(a, b) return a.self > b.self end)

	for _, m in ipairs(mod_list) do
		add(string.format("  %8.3f ms/frame   %7.1f ms in stutters   worst single call %7.2f ms   %7.0f KB/s garbage   %s",
			m.self / s.frames, m.stutter, m.max, m.alloc / math.max(seconds, 0.001), m.name))
	end

	add()
	add("== MEMORY (garbage) ==")

	local profiled_kb = 0

	for _, stats in ipairs(stats_list) do
		profiled_kb = profiled_kb + stats.alloc_kb
	end

	add(string.format("All Lua: %.0f KB/s allocated, %.1f full collection cycles per minute. Profiled updates below: at least %.0f KB/s (%.0f%%).",
		s.gc_alloc_kb / math.max(seconds, 0.001), s.gc_cycles / math.max(seconds / 60, 0.001),
		profiled_kb / math.max(seconds, 0.001), math.min(100, 100 * profiled_kb / math.max(s.gc_alloc_kb, 0.001))))
	add("The rest comes from Lua that isn't a per-frame update (events, network messages, mission scripts) and")
	add("from the profiler not seeing memory freed during a call. More garbage = more frequent collector work,")
	add("which shows up as random 5-15 ms spikes in whatever code is running at the time ('GC ran inside').")
	add("     KB/s    bytes/call  GC ran inside  function [mod]")

	local by_alloc = {}

	for _, stats in ipairs(by_cost) do
		if stats.alloc_kb > 0 or stats.gc_inside > 0 then
			by_alloc[#by_alloc + 1] = stats
		end
	end

	table.sort(by_alloc, function(a, b) return a.alloc_kb > b.alloc_kb end)

	for i = 1, math.min(#by_alloc, 30) do
		local stats = by_alloc[i]

		add(string.format("  %7.1f  %12.0f  %13d  %s [%s]", stats.alloc_kb / math.max(seconds, 0.001), 1024 * stats.alloc_kb / math.max(stats.calls, 1),
			stats.gc_inside, stats.name, stats.mod))
	end

	add()
	add("== SLOWEST SINGLE CALLS ==")

	table.sort(by_cost, function(a, b) return a.max > b.max end)

	for i = 1, math.min(#by_cost, 20) do
		local stats = by_cost[i]

		add(string.format("  %8.2f ms  %s [%s]  (%d calls)", stats.max, stats.name, stats.mod, stats.calls))
	end

	return lines
end

function SP.write_report()
	local session = SP.session

	if not session then
		return nil
	end

	local start = now()
	local dir = ensure_dir()
	local path = (dir or "mods/logs/stutter_profiler_") .. session.file_date .. "_" .. where() .. ".txt"
	local ok, lines = pcall(SP.report_lines)

	if not ok then
		log_line("could not build the report: " .. tostring(lines))
		return nil
	end

	local out = io.open(path, "w")

	if out then
		out:write(table.concat(lines, "\n"), "\n")
		out:close()

		if not SP.pruned then
			SP.pruned = true
			prune_reports(dir)
		end
	else
		log_line("could not write " .. path)
		path = nil
	end

	SP.last_report_path = path

	SP.frame_log_flush()

	local own = now() - start
	local profiler_stats = SP.profiler_stats

	profiler_stats.self = profiler_stats.self + own
	profiler_stats.max = math.max(profiler_stats.max, own)

	return path
end

function SP.notify(text)
	if not in_menu() and managers and managers.hud and managers.hud.show_hint then
		pcall(managers.hud.show_hint, managers.hud, { text = text, time = 6 })
	elseif rawget(_G, "QuickMenu") then
		ModKit.show("Frame Profiler", text, { ModKit.close_option("OK") })
	end

	log_line(text)
end

function SP.report_now()
	if not SP.session then
		SP.notify("Profiling is off. Turn it on in Mod Options > Frame Profiler (or with its keybind).")
		return
	end

	local path = SP.write_report()

	local frames = SP.settings.frame_log and SP.frame_log_path()

	SP.notify(SP.summary() .. (path and ("\nReport: " .. path) or "") .. (frames and ("\nPer-frame log: " .. frames) or ""))
end

