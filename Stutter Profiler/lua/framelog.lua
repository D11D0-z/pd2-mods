local SP = StutterProfiler
local log_line = SP.log
local ensure_dir = SP.ensure_dir
local in_menu = SP.in_menu

SP.FRAME_LOG_MAX_MB = 100
SP.KEEP_FRAME_LOGS = 20
SP.FRAME_FLUSH_FRAMES = 60

local flog = nil
local wall_sec, wall_sec_text = nil, ""
local mod_ms = {}
local row = {}
local clean_names = {}
local heist_location = nil

local ms_cache, ms_cache_n = {}, 0

local function ms_text(ms)
	local text = ms_cache[ms]

	if not text then
		if ms_cache_n >= 4096 then
			ms_cache, ms_cache_n = {}, 0
		end

		text = string.format("%.3f", ms)
		ms_cache[ms] = text
		ms_cache_n = ms_cache_n + 1
	end

	return text
end

local function csv_name(text)
	return (tostring(text):gsub("[,\r\n\"]", " "))
end

local function clean(text)
	local c = clean_names[text]

	if not c then
		c = csv_name(text)
		clean_names[text] = c
	end

	return c
end

local function shared_log()
	local g = rawget(_G, "Global")

	if type(g) ~= "table" then
		SP._shared_log = SP._shared_log or {}
		return SP._shared_log
	end

	g.stutter_profiler_frame_log = g.stutter_profiler_frame_log or {}

	return g.stutter_profiler_frame_log
end

local function mod_columns()
	local cols = { "game", "SuperBLT" }
	local seen = { game = true, SuperBLT = true, base = true }
	local names = {}
	local f = rawget(_G, "file")

	if type(f) == "table" and f.GetDirectories then
		local ok, dirs = pcall(f.GetDirectories, "mods/")

		if ok and type(dirs) == "table" then
			for _, d in pairs(dirs) do
				if type(d) == "string" and not seen[d] and (io.file_is_readable("mods/" .. d .. "/mod.txt") or io.file_is_readable("mods/" .. d .. "/supermod.xml")) then
					seen[d] = true
					names[#names + 1] = d
				end
			end
		end
	end

	table.sort(names, function(a, b)
		return a:lower() < b:lower()
	end)

	for _, name in ipairs(names) do
		cols[#cols + 1] = name
	end

	return cols
end

local function flog_flush()
	if flog and flog.file and (flog.pending or 0) > 0 then
		flog.file:flush()
		flog.pending = 0
	end
end

SP.frame_log_flush = flog_flush

local function flog_close()
	if flog and flog.file then
		flog_flush()
		flog.file:close()
		flog.file = nil
	end
end

SP.frame_log_close = flog_close

function SP.frame_log_reset()
	flog_close()
	flog = nil
end

local function prune_frame_logs(dir)
	if not (dir and file.GetFiles) then
		return
	end

	local ok, files = pcall(file.GetFiles, dir)

	if not ok or type(files) ~= "table" then
		return
	end

	local logs = {}

	for _, name in pairs(files) do
		if type(name) == "string" and name:match("_frames.*%.csv$") then
			logs[#logs + 1] = name
		end
	end

	table.sort(logs)

	for i = 1, #logs - SP.KEEP_FRAME_LOGS * 2 do
		os.remove(dir .. logs[i])
	end
end

local HEADER = { "frame", "time_s", "wall_time", "unix_s", "place", "location", "game_state", "frame_ms", "fps", "lua_ms", "engine_ms", "gc_alloc_kb", "gc_cycle", "stutter", "load_s" }

local function flog_open(new_part)
	local g = shared_log()

	flog_close()

	g.cols = g.cols or mod_columns()
	g.file_date = g.file_date or SP.session.file_date

	local part = g.part or 1

	if new_part then
		part = part + 1
	end

	local dir = ensure_dir() or "mods/logs/"
	local path = dir .. g.file_date .. "_frames" .. (part > 1 and ("_part" .. part) or "") .. ".csv"
	local append = not new_part and g.path == path and io.file_is_readable(path)
	local out = io.open(path, append and "a" or "w")

	flog = { file = out, path = path, part = part, cols = g.cols, col_of = {}, pending = 0, bytes = 0 }
	g.path, g.part = path, part

	for i, name in ipairs(g.cols) do
		flog.col_of[name] = i
	end

	if not out then
		flog.stopped = true
		log_line("could not write " .. path)
		return
	end

	if append then
		flog.bytes = out:seek("end") or 0
		log_line("per-frame log (continued): " .. path)
		return
	end

	local header = {}

	for i, name in ipairs(HEADER) do
		header[i] = name
	end

	for _, name in ipairs(g.cols) do
		header[#header + 1] = csv_name(name)
	end

	local text = table.concat(header, ",") .. "\n"

	out:write(text)
	flog.bytes = #text

	if part == 1 then
		prune_frame_logs(dir)
	end

	log_line("per-frame log: " .. path)
end

local function find_heist_location()
	local level = managers and managers.job and managers.job.current_level_id and managers.job:current_level_id()

	if not level and Global and Global.level_data then
		level = Global.level_data.level_id
	end

	if not level then
		return nil
	end

	local name
	local loc = managers and managers.localization
	local level_data = tweak_data and tweak_data.levels and tweak_data.levels[level]

	if loc and level_data and level_data.name_id then
		name = loc:text(level_data.name_id)
	end

	if not name or name == "" then
		local job = managers.job.current_job_id and managers.job:current_job_id()
		local job_data = job and tweak_data and tweak_data.narrative and tweak_data.narrative.jobs and tweak_data.narrative.jobs[job]

		if loc and job_data and job_data.name_id then
			name = loc:text(job_data.name_id)
		end
	end

	return csv_name((name and name ~= "" and (name .. " (" .. level .. ")")) or level)
end

local function frame_place()
	local gsm = rawget(_G, "game_state_machine")
	local state = gsm and gsm.current_state_name and gsm:current_state_name() or ""

	if in_menu() then
		local mm = managers and managers.menu
		local menu = mm and mm:active_menu()
		local logic = menu and menu.logic
		local node = logic and logic:selected_node()
		local params = node and node:parameters()
		local name = params and params.name

		return "menu", name and clean(name) or "none", state
	end

	if not heist_location then
		heist_location = find_heist_location()
	end

	return "heist", heist_location or "loading", state
end

function SP.log_frame(frame_ms, frame_lua, gc_alloc, gc_cycle, is_stutter, elapsed_ms, touched, touched_n)
	local session = SP.session

	if flog and flog.stopped then
		return
	end

	for k in pairs(mod_ms) do
		mod_ms[k] = nil
	end

	if flog == nil then
		flog_open(false)

		if flog.stopped then
			return
		end
	end

	local missing = nil

	for i = 1, touched_n do
		local st = touched[i]
		local m = st.mod or "?"

		mod_ms[m] = (mod_ms[m] or 0) + st.frame_self

		if not flog.col_of[m] then
			missing = missing or {}
			missing[m] = true
		end
	end

	if missing then
		local g = shared_log()
		local added = {}

		for m in pairs(missing) do
			added[#added + 1] = m
		end

		table.sort(added)

		for _, m in ipairs(added) do
			g.cols[#g.cols + 1] = m
		end

		log_line("new mod in the frame log (" .. table.concat(added, ", ") .. "); starting a new part with the extra column")
		flog_open(true)

		if flog.stopped then
			return
		end
	end

	flog.frame = (flog.frame or 0) + 1

	local wall = SP.wall_time(session.started + elapsed_ms)
	local sec = math.floor(wall)

	if sec ~= wall_sec then
		wall_sec = sec
		wall_sec_text = os.date and os.date("%Y-%m-%d %H:%M:%S", sec) or tostring(sec)
	end

	local place, location, state = frame_place()
	local wall_ms = math.min(math.floor((wall - sec) * 1000), 999)
	local head = string.format("%s,%.3f,%s.%03d,%d.%03d,%s,%s,%s,%.3f,%.1f,%.3f,%.3f,%.1f,%s,%s,", tostring(session.frames),
		elapsed_ms / 1000, wall_sec_text, wall_ms, sec, wall_ms, place, location, state, frame_ms, 1000 / frame_ms, frame_lua, math.max(frame_ms - frame_lua, 0), gc_alloc,
		gc_cycle and "1" or "0", is_stutter and "1" or "0")

	local n = 0
	local cols = flog.cols

	for i = 1, #cols do
		local ms = mod_ms[cols[i]]

		n = i
		row[n] = ms and ms > 0 and ms_text(ms) or ""
	end

	for i = #row, n + 1, -1 do
		row[i] = nil
	end

	local file = flog.file

	if not file then
		return
	end

	if n > 0 then
		local rest = table.concat(row, ",")

		file:write(head, ",", rest, "\n")
		flog.bytes = flog.bytes + #head + #rest + 2
	else
		file:write(head, "\n")
		flog.bytes = flog.bytes + #head + 1
	end

	flog.pending = (flog.pending or 0) + 1

	if flog.pending >= SP.FRAME_FLUSH_FRAMES then
		flog_flush()

		if flog.bytes > SP.FRAME_LOG_MAX_MB * 1024 * 1024 then
			log_line("per-frame log reached " .. SP.FRAME_LOG_MAX_MB .. " MB; starting a new part")
			flog_open(true)
		end
	end
end

function SP.chat_load()
	local msg = SP.chat_pending
	local chat = managers.chat

	if not msg or not chat then
		return
	end

	if SP.now() - msg.t > 60 then
		SP.chat_pending = nil
		return
	end

	for channel = 1, 3 do
		if chat._receivers and chat._receivers[channel] and #chat._receivers[channel] > 0 then
			chat:_receive_message(channel, "Load Timer", msg.text, Color(1, 0.4, 0.8, 1))
			SP.chat_pending = nil
			return
		end
	end
end

function SP.log_load(gap_ms)
	local session = SP.session

	SP.chat_pending = { text = string.format("%.3fs", gap_ms / 1000), t = SP.now() }

	if not SP.settings.frame_log or (flog and flog.stopped) then
		return
	end

	if flog == nil then
		flog_open(false)
	end

	if flog.stopped or not flog.file then
		return
	end

	local sec = os.time and os.time() or 0
	local _, _, state = frame_place()
	local fields = { tostring(session.frames), "0.000", os.date and os.date("%Y-%m-%d %H:%M:%S", sec) or tostring(sec), tostring(sec), "loading", clean(SP.where()), state, "", "", "", "", "", "", "", string.format("%.3f", gap_ms / 1000) }
	local text = table.concat(fields, ",") .. string.rep(",", #flog.cols) .. "\n"

	flog.file:write(text)
	flog.bytes = flog.bytes + #text
	flog.pending = (flog.pending or 0) + 1
	log_line(string.format("loading screen: %.1f s (%s)", gap_ms / 1000, SP.where()))
end

function SP.frame_log_path()
	return flog and flog.path
end

function SP.set_frame_log(enabled)
	SP.settings.frame_log = enabled and true or false
	ModKit.save(SP.settings)

	if not SP.settings.frame_log then
		flog_close()
	elseif flog and flog.file == nil then
		flog = nil
	end
end

