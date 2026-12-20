if _G.InfamyTimer then
	return
end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local T = {}
_G.InfamyTimer = T

T.SAVE_FILE = (SavePath or "") .. "infamy_timer.json"

T.SAVE_EVERY = 30
T.MAX_GAP = 120
T.MAX_STEP = 60

function T.log(message)
	if log then
		log("[InfamyTimer] " .. tostring(message))
	end
end

local function now()
	return os.time()
end

local function date()
	local ok, text = pcall(os.date, "%Y-%m-%d %H:%M")

	return ok and text or "?"
end

function T.load()
	if not T.data then
		T.data = ModKit.read_json(T.SAVE_FILE) or {}
		T.data.history = type(T.data.history) == "table" and T.data.history or {}
	end

	return T.data
end

function T.save()
	local data = T.load()
	data.last_seen = now()

	if not ModKit.write_json(T.SAVE_FILE, data) then
		return false
	end

	T._last_save = data.last_seen

	return true
end

function T.format_duration(seconds)
	seconds = math.max(math.floor(tonumber(seconds) or 0), 0)

	local d = math.floor(seconds / 86400)
	local h = math.floor(seconds / 3600) % 24
	local m = math.floor(seconds / 60) % 60
	local s = seconds % 60

	if d > 0 then
		return string.format("%dd %dh %02dm", d, h, m)
	elseif h > 0 then
		return string.format("%dh %02dm %02ds", h, m, s)
	end

	return string.format("%dm %02ds", m, s)
end

T.CAP = 86400

function T.format_clock(seconds)
	local total_ms = math.floor(math.min(math.max(tonumber(seconds) or 0, 0), T.CAP) * 1000)
	local s = math.floor(total_ms / 1000)

	return string.format("%d:%02d:%02d:%03d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60, total_ms % 1000)
end

function T.timer_rows()
	local current = T.load().current

	if not current then
		return nil
	end

	local best = T.fastest()

	return {
		{ "Current Infamy:", "IGT(" .. T.format_clock(current.heist_time) .. ")", "RT (" .. T.format_clock(current.time) .. ")" },
		{ "Fastest Infamy:", "IGT(" .. (best and T.format_clock(best.heist_time) or "") .. ")", "RT (" .. (best and T.format_clock(best.time) or "") .. ")" }
	}
end

local COLUMN_GAP = { 6, 24 }
local COLUMN_TEMPLATE = { nil, "IGT(88:88:88:888)", "RT (88:88:88:888)" }

function T.draw_rows(parent, name, layer, background)
	local rows = T.timer_rows()
	local panel = parent:child(name)

	if not rows then
		if panel then
			parent:remove(panel)
		end

		return nil
	end

	if not panel then
		panel = parent:panel({ name = name, layer = layer or 1 })
	end

	local x, h = 0, 0

	for i = 1, 3 do
		local lines = {}

		for r, row in ipairs(rows) do
			lines[r] = row[i]
		end

		local text = panel:child("col" .. i) or panel:text({
			name = "col" .. i,
			text = "",
			font = tweak_data.menu.pd2_small_font,
			font_size = tweak_data.menu.pd2_small_font_size,
			color = tweak_data.screen_colors.text,
			alpha = 0.9
		})

		text:set_size(2000, 2000)

		local w = 0

		if COLUMN_TEMPLATE[i] then
			text:set_text(COLUMN_TEMPLATE[i])
			local _, _, tw = text:text_rect()
			w = tw
		end

		text:set_text(table.concat(lines, "\n"))

		if i > 1 then
			local pos = 0

			for _, line in ipairs(lines) do
				local open, close = line:find("(", 1, true), #line

				if line:sub(close, close) == ")" then
					close = close - 1
				end

				if open and close >= open + 1 then
					text:set_range_color(pos + open, pos + close, Color(0.35, 0.72, 0.47))
				end

				pos = pos + #line + 1
			end
		end

		local _, _, tw, th = text:text_rect()

		w = math.ceil(math.max(w, tw))
		text:set_size(w, math.ceil(th))
		text:set_position(x, 0)
		x = x + w + (COLUMN_GAP[i] or 0)
		h = math.max(h, math.ceil(th))
	end

	panel:set_size(x, h)

	if background then
		local rect = panel:child("bg")

		if not rect then
			rect = panel:rect({ name = "bg", layer = -1, color = Color.black, alpha = 0.6 })
		end

		rect:set_shape(-8, -4, x + 16, h + 8)
	end

	return panel
end

local function clock()
	return TimerManager and TimerManager:wall() and TimerManager:wall():time()
end

function T.rank_name(rank)
	if managers.experience and managers.experience.rank_string then
		local ok, text = pcall(managers.experience.rank_string, managers.experience, rank)

		if ok and text then
			return "Infamy " .. tostring(text)
		end
	end

	return "Infamy " .. tostring(rank)
end

function T.summary(entry)
	local parts = {
		T.format_duration(entry.time) .. " total",
		T.format_duration(entry.heist_time) .. " in heists",
		tostring(entry.heists or 0) .. (entry.heists == 1 and " heist" or " heists")
	}

	if entry.reached_100 then
		parts[#parts + 1] = "level 100 after " .. T.format_duration(entry.reached_100)
	end

	return table.concat(parts, ", ")
end

local function new_current(rank, partial)
	return {
		rank = rank,
		started = date(),
		time = 0,
		heist_time = 0,
		heists = 0,

		partial = partial or nil
	}
end

local function read_progress()
	local xp = managers.experience

	if not xp or not xp._global then
		return nil
	end

	if managers.savefile and managers.savefile.is_in_loading_sequence and managers.savefile:is_in_loading_sequence() then
		return nil
	end

	local ok_rank, rank = pcall(xp.current_rank, xp)
	local ok_level, level = pcall(xp.current_level, xp)

	if not ok_rank or not ok_level or type(rank) ~= "number" or type(level) ~= "number" then
		return nil
	end

	if rank == 0 and level == 0 then
		return nil
	end

	return rank, level
end

local function finish_current(data, new_rank)
	local done = data.current
	done.finished = date()
	done.next_rank = new_rank
	table.insert(data.history, done)
	data.current = new_current(new_rank, false)

	return done
end

function T.add_time(seconds, in_heist)
	local current = T.data and T.data.current

	if not current or seconds <= 0 then
		return
	end

	current.time = math.min((current.time or 0) + seconds, T.CAP)

	if in_heist then
		current.heist_time = math.min((current.heist_time or 0) + seconds, T.CAP)
	end
end

function T.on_heist_won()
	local data = T.load()

	if data.current then
		data.current.heists = (data.current.heists or 0) + 1
		T.save()
	end
end

function T.tick(in_heist)
	local data = T.load()
	local rank, level = read_progress()
	local c = clock()

	if not rank or not c then
		return
	end

	local t = now()

	if not data.current then
		data.current = new_current(rank, true)
		T.log("started timing " .. T.rank_name(rank) .. " (partway through it)")
		T.save()
	end

	if not T._last_clock then
		local gap = t - (tonumber(data.last_seen) or t)

		if gap > 0 and gap <= T.MAX_GAP then
			T.add_time(gap, false)
		end
	else
		local step = c - T._last_clock

		if step > 0 and step <= T.MAX_STEP then
			T.add_time(step, in_heist)
		end
	end

	T._last_clock = c

	local current = data.current

	if rank > current.rank then
		local done = finish_current(data, rank)
		T.log(string.format("%s done: %s", T.rank_name(done.rank), T.summary(done)))
		T.save()

		if T.on_rank_up then
			pcall(T.on_rank_up, done)
		end
	elseif rank < current.rank then

		data.current = new_current(rank, true)
		T.save()
	elseif level >= 100 and not current.reached_100 then
		current.reached_100 = current.time
		T.save()
	elseif not T._last_save or t - T._last_save >= T.SAVE_EVERY then
		T.save()
	end
end

function T.fastest()
	local best

	for _, entry in ipairs(T.load().history) do
		if not entry.partial and (not best or entry.time < best.time) then
			best = entry
		end
	end

	return best
end
