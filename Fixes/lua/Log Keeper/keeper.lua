local LK = rawget(_G, "LogKeeper")

if not LK then
	LK = {
		DIR = "mods/logs/",
		MAX_SESSIONS = 10,
		COPY_INTERVAL = 1
	}

	rawset(_G, "LogKeeper", LK)
end

local function now()
	return os.date("%I:%M:%S %p")
end

local function daily_log_name()
	return os.date("%Y_%m_%d") .. "_log.txt"
end

local function file_size(path)
	local f = io.open(path, "rb")

	if not f then
		return nil
	end

	local size = f:seek("end")

	f:close()

	return size
end

local function append(path, data)
	local f = io.open(path, "ab")

	if not f then
		return false
	end

	f:write(data)
	f:close()

	return true
end

local function prune()
	if not (file and file.GetFiles) then
		return
	end

	local sessions = {}

	for _, name in ipairs(file.GetFiles(LK.DIR) or {}) do
		if name:match("^session_%d%d%d%d%-%d%d%-%d%d_%d%d%-%d%d%-%d%d%.txt$") then
			sessions[#sessions + 1] = name
		end
	end

	table.sort(sessions)

	for i = 1, #sessions - LK.MAX_SESSIONS do
		os.remove(LK.DIR .. sessions[i])
	end
end

local function state()
	local s = Global.log_keeper

	if not s then
		s = {
			out = LK.DIR .. "session_" .. os.date("%Y-%m-%d_%H-%M-%S") .. ".txt",
			src = daily_log_name(),
			offset = 0
		}
		Global.log_keeper = s

		append(s.out, "[LogKeeper] game session started " .. os.date("%Y-%m-%d ") .. now() .. "; copy of mods/logs/" .. s.src .. "\r\n")
		pcall(prune)
	end

	return s
end

local function copy_new(s)
	local path = LK.DIR .. s.src
	local f = io.open(path, "rb")

	if not f then
		return
	end

	local size = f:seek("end")

	if size < s.offset then
		s.offset = 0
	end

	if size > s.offset then
		f:seek("set", s.offset)

		local data = f:read(size - s.offset)

		if data and #data > 0 and append(s.out, data) then
			s.offset = s.offset + #data
		end
	end

	f:close()
end

function LK.copy()
	local s = state()

	copy_new(s)

	local today = daily_log_name()

	if today ~= s.src and file_size(LK.DIR .. today) then
		s.src = today
		s.offset = 0

		append(s.out, "[LogKeeper] " .. now() .. " continuing with mods/logs/" .. today .. "\r\n")
		copy_new(s)
	end

	LK._last_copy = os.clock()
end

function LK.mark(text)
	local s = state()

	copy_new(s)
	append(s.out, "[LogKeeper] " .. now() .. " " .. text .. "\r\n")
end

local function safe(fn, ...)
	local ok, err = pcall(fn, ...)

	if not ok and not LK._warned then
		LK._warned = true

		if LK.orig_log then
			pcall(LK.orig_log, "[LogKeeper] " .. tostring(err))
		end
	end
end

if RequiredScript and RequiredScript:lower() == "lib/setups/setup" and Setup and not Setup._log_keeper_hooked then
	Setup._log_keeper_hooked = true

	local s = Global.log_keeper
	local loading = s and s.loading

	safe(LK.mark, (Global.load_level and "heist" or "menu") .. " is loading" .. (loading and (" (after " .. loading .. ")") or ""))

	LK.urgent = true

	LK.in_transition = false

	local function transition(name, describe)
		local orig = Setup[name]

		if type(orig) ~= "function" then
			return
		end

		Setup[name] = function(self, ...)
			safe(function(...)
				local what = describe and describe(...) or name

				state().loading = what
				LK.urgent = true
				LK.in_transition = true
				LK.mark(what)
			end, ...)

			return orig(self, ...)
		end
	end

	transition("load_level", function(level, mission, world_setting, level_class_name, level_id)
		local job = managers and managers.job and managers.job.current_job_id and managers.job:current_job_id()

		return "level load started: " .. tostring(level_id or level) .. (job and (" (job " .. tostring(job) .. ")") or "")
	end)
	transition("load_start_menu", function()
		return "going to the main menu"
	end)
	transition("load_start_menu_lobby", function()
		return "going to the menu lobby"
	end)
	transition("restart", function()
		return "restart"
	end)
	transition("quit", function()
		return "quitting the game"
	end)

	if not LK.orig_log and type(rawget(_G, "log")) == "function" then
		LK.orig_log = log

		rawset(_G, "log", function(...)
			LK.orig_log(...)

			if LK.urgent then
				safe(LK.copy)
			end
		end)
	end

	local function update()
		local s = Global.log_keeper

		if LK.urgent and not LK.in_transition then

			LK.urgent = false

			if s and s.loading then
				s.loading = nil
				safe(LK.mark, "loaded")
			end
		end

		if os.clock() - (LK._last_copy or 0) >= LK.COPY_INTERVAL then
			safe(LK.copy)
		end
	end

	ModKit.every("LogKeeper", 0, update, "menu game paused")
end
