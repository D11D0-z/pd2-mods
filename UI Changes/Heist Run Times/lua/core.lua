if _G.HeistRunTimes then
	return
end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local H = {}
_G.HeistRunTimes = H

H.VERSION = 1
H.SAVE_FILE = (SavePath or "") .. "heist_run_times.json"

H.DIFFICULTIES = {
	{ id = "easy", name = "Easy" },
	{ id = "normal", name = "Normal" },
	{ id = "hard", name = "Hard" },
	{ id = "overkill", name = "Very Hard" },
	{ id = "overkill_145", name = "Overkill" },
	{ id = "easy_wish", name = "Mayhem" },
	{ id = "overkill_290", name = "Death Wish" },
	{ id = "sm_wish", name = "Death Sentence" }
}

H.DIFFICULTY_NAME = {}
H.DIFFICULTY_ORDER = {}

for index, difficulty in ipairs(H.DIFFICULTIES) do
	H.DIFFICULTY_NAME[difficulty.id] = difficulty.name
	H.DIFFICULTY_ORDER[difficulty.id] = index
end

function H.log(message)
	if log then
		log("[Heist Run Times] " .. tostring(message))
	end
end

function H.load()
	if H.data then
		return H.data
	end

	local data = ModKit.read_json(H.SAVE_FILE)

	H.data = data and type(data.runs) == "table" and data or { version = H.VERSION, runs = {} }

	if Global and not Global.heist_run_times_csv_written and #H.data.runs > 0 then
		Global.heist_run_times_csv_written = true
		H.write_csv()
	end

	return H.data
end

function H.save()
	return ModKit.write_json(H.SAVE_FILE, H.data)
end

function H.format_time(seconds)
	if type(seconds) ~= "number" then
		return "--:--"
	end

	local total_tenths = math.floor(seconds * 10 + 0.5)
	local tenths = total_tenths % 10
	local total_seconds = math.floor(total_tenths / 10)
	local s = total_seconds % 60
	local m = math.floor(total_seconds / 60) % 60
	local h = math.floor(total_seconds / 3600)

	if h > 0 then
		return string.format("%d:%02d:%02d.%d", h, m, s, tenths)
	end

	return string.format("%d:%02d.%d", m, s, tenths)
end

function H.difficulty_name(difficulty)
	return H.DIFFICULTY_NAME[difficulty] or tostring(difficulty)
end

H.SHORT_DIFFICULTY = {
	easy = "E",
	normal = "N",
	hard = "H",
	overkill = "VH",
	overkill_145 = "OVK",
	easy_wish = "MH",
	overkill_290 = "DW",
	sm_wish = "DS"
}

function H.short_settings(difficulty, one_down)
	return (H.SHORT_DIFFICULTY[difficulty] or H.difficulty_name(difficulty)) .. (one_down and " OD" or "")
end

function H.format_percent(fraction)
	local percent = (tonumber(fraction) or 0) * 100
	local rounded = math.floor(percent + 0.5)

	if math.abs(percent - rounded) < 0.05 then
		return string.format("+%d%%", rounded)
	end

	return string.format("+%.1f%%", percent)
end

function H.run_settings_text(run)
	local parts = { H.difficulty_name(run.difficulty) }

	if run.one_down then
		parts[#parts + 1] = "One Down"
	end

	parts[#parts + 1] = run.stealth and "stealth" or "loud"

	if type(run.ghost_bonus) == "number" then
		parts[#parts + 1] = run.ghost_bonus > 0 and ("stealth bonus " .. H.format_percent(run.ghost_bonus)) or "no stealth bonus"
	end

	if type(run.ghost_earned) == "number" and run.ghost_earned > 0 then
		parts[#parts + 1] = "earned " .. H.format_percent(run.ghost_earned) .. " bonus"
	end

	if run.players then
		parts[#parts + 1] = run.players == 1 and "solo" or (run.players .. " players")
	end

	if run.dropped_in then
		parts[#parts + 1] = "dropped in"
	end

	return table.concat(parts, ", ")
end

H.XP_PARTS = {
	{ key = "contract", name = "Heist completion" },
	{ key = "objectives", name = "Objectives" },
	{ key = "loot", name = "Loot" },
	{ key = "pro_job", name = "Pro job" },
	{ key = "low_level", name = "Low level penalty" },
	{ key = "risk", name = "Difficulty" },
	{ key = "custody", name = "In custody" },
	{ key = "skill", name = "Skills" },
	{ key = "skill_player", name = "Skills (own)" },
	{ key = "skill_team", name = "Skills (team boosts)" },
	{ key = "skill_stealth", name = "Skills (stealth boost)" },
	{ key = "skill_gear", name = "Skills (weapon/skin)" },
	{ key = "infamy", name = "Infamy" },
	{ key = "crew", name = "Crew alive" },
	{ key = "gage", name = "Gage packages" },
	{ key = "ghost", name = "Stealth bonus" },
	{ key = "heat", name = "Heat" },
	{ key = "extra", name = "Event bonus" },
	{ key = "mutators", name = "Mutators" },
	{ key = "other", name = "Other" }
}

local function round(n)
	return math.floor(n + 0.5)
end

function H.xp_from_dissection(total, d, loot_xp)
	local function n(key)
		return tonumber(d[key]) or 0
	end

	local mission = n("bonus_mission_xp")
	local loot = math.min(math.max(tonumber(loot_xp) or 0, 0), math.max(mission, 0))
	local parts = {
		contract = n("stage_xp") + n("job_xp"),
		objectives = mission - loot,
		loot = loot,
		pro_job = n("bonus_pro_job"),
		low_level = math.min(n("bonus_low_level"), 0),
		risk = n("bonus_risk"),
		custody = n("in_custody") + n("bonus_failed"),
		skill = n("bonus_skill"),
		infamy = n("bonus_infamy"),
		crew = n("bonus_num_players"),
		gage = n("bonus_gage_assignment"),
		ghost = n("bonus_ghost"),
		heat = n("heat_xp"),
		extra = n("bonus_extra"),
		mutators = round(n("bonus_mutators"))
	}

	total = round(tonumber(total) or 0)

	local sum = 0

	for key, value in pairs(parts) do
		parts[key] = round(value)
		sum = sum + parts[key]
	end

	if math.abs(total - sum) >= 50 then
		parts.other = total - sum
	end

	for key, value in pairs(parts) do
		if value == 0 then
			parts[key] = nil
		end
	end

	return { total = total, parts = parts }
end

function H.split_skill_xp(xp)
	local skill = xp.parts.skill

	if not skill or skill == 0 then
		return
	end

	local pm = managers.player
	local whisper = managers.groupai and managers.groupai:state():whisper_mode()
	local own = pm:upgrade_value("player", "xp_multiplier", 1) - 1 + pm:upgrade_value("player", "passive_xp_multiplier", 1) - 1
	local team = pm:team_upgrade_value("xp", "multiplier", 1) - 1
	local stealth = whisper and pm:team_upgrade_value("xp", "stealth_multiplier", 1) - 1 or 0
	local gear = pm:get_skill_exp_multiplier(whisper) - 1 - own - team - stealth
	local sum = own + team + stealth + gear

	if sum <= 0 then
		return
	end

	local shares = { skill_player = own, skill_team = team, skill_stealth = stealth, skill_gear = gear }
	local left = skill

	for _, key in ipairs({ "skill_player", "skill_team", "skill_stealth" }) do
		local value = round(skill * shares[key] / sum)

		xp.parts[key] = value ~= 0 and value or nil
		left = left - value
	end

	xp.parts.skill_gear = left ~= 0 and left or nil
	xp.parts.skill = nil
end

function H.sum_xp(days)
	local result

	for _, day in ipairs(days or {}) do
		if type(day.xp) == "table" then
			result = result or { total = 0, parts = {} }
			result.total = result.total + (tonumber(day.xp.total) or 0)

			for key, value in pairs(day.xp.parts or {}) do
				result.parts[key] = (result.parts[key] or 0) + (tonumber(value) or 0)
			end
		end
	end

	return result
end

function H.format_xp(n)
	n = round(tonumber(n) or 0)

	local text = tostring(math.abs(n))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")

	return (n < 0 and "-" or "") .. formatted
end

function H.xp_part_lines(xp, separator)
	local lines = {}

	for _, part in ipairs(H.XP_PARTS) do
		local value = xp and xp.parts and tonumber(xp.parts[part.key])

		if value and value ~= 0 then
			lines[#lines + 1] = part.name .. (separator or ": ") .. (value > 0 and "+" or "") .. H.format_xp(value)
		end
	end

	return lines
end

function H.counts(run)
	return run and not run.dropped_in and type(run.total) == "number"
end

function H.days_text(run, separator)
	local days = run and run.days

	if not days or #days < 2 then
		return nil
	end

	local parts = {}

	for index, day in ipairs(days) do
		parts[#parts + 1] = "Day " .. tostring(day.stage or index) .. " " .. H.format_time(day.time)
	end

	return table.concat(parts, separator or ", ")
end

function H.best_day(job_id, difficulty, one_down, stage, level_id)
	local best

	for _, run in ipairs(H.load().runs) do
		if run.job_id == job_id and H.counts(run) and run.difficulty == difficulty
			and (run.one_down or false) == (one_down or false) then
			for _, day in ipairs(run.days or {}) do
				if day.stage == stage and (not level_id or not day.level_id or day.level_id == level_id)
					and type(day.time) == "number" and (not best or day.time < best) then
					best = day.time
				end
			end
		end
	end

	return best
end

function H.contracts()
	local by_job = {}
	local list = {}

	for _, run in ipairs(H.load().runs) do
		local entry = by_job[run.job_id]

		if not entry then
			entry = { job_id = run.job_id, name = run.job_name or run.job_id, runs = {} }
			by_job[run.job_id] = entry
			list[#list + 1] = entry
		end

		if run.job_name then
			entry.name = run.job_name
		end

		entry.runs[#entry.runs + 1] = run

		if H.counts(run) and (not entry.best or run.total < entry.best.total) then
			entry.best = run
		end
	end

	table.sort(list, function(a, b)
		return tostring(a.name):lower() < tostring(b.name):lower()
	end)

	return list, by_job
end

function H.best_per_difficulty(entry)
	local best = {}
	local keys = {}

	for _, run in ipairs(entry.runs) do
		if H.counts(run) then
			local key = tostring(run.difficulty) .. (run.one_down and "|od" or "")

			if not best[key] then
				keys[#keys + 1] = key
			end

			if not best[key] or run.total < best[key].total then
				best[key] = run
			end
		end
	end

	table.sort(keys, function(a, b)
		local ra, rb = best[a], best[b]
		local oa = H.DIFFICULTY_ORDER[ra.difficulty] or 99
		local ob = H.DIFFICULTY_ORDER[rb.difficulty] or 99

		if oa ~= ob then
			return oa < ob
		end

		return not ra.one_down and rb.one_down
	end)

	local result = {}

	for _, key in ipairs(keys) do
		result[#result + 1] = best[key]
	end

	return result
end

function H.best_for(job_id, difficulty, one_down)
	local best

	for _, run in ipairs(H.load().runs) do
		if run.job_id == job_id and H.counts(run)
			and (difficulty == nil or (run.difficulty == difficulty and (run.one_down or false) == (one_down or false)))
			and (not best or run.total < best.total) then
			best = run
		end
	end

	return best
end

function H.real_job_id(job_id)
	local jobs = tweak_data and tweak_data.narrative and tweak_data.narrative.jobs

	for _ = 1, 5 do
		local job = jobs and jobs[job_id]

		if not job or not job.wrapped_to_job then
			break
		end

		job_id = job.wrapped_to_job
	end

	return job_id
end

function H.best_by_job()
	local data = H.load()

	if H._best_cache and H._best_cache_data == data and H._best_cache_count == #data.runs then
		return H._best_cache
	end

	local best = {}

	for _, run in ipairs(data.runs) do
		if H.counts(run) and (not best[run.job_id] or run.total < best[run.job_id].total) then
			best[run.job_id] = run
		end
	end

	H._best_cache, H._best_cache_data, H._best_cache_count = best, data, #data.runs

	return best
end

H.CSV_FILE = (SavePath or "") .. "heist_run_times.csv"

local function csv_field(value)
	if value == nil then
		return ""
	end

	local text = tostring(value)

	if text:find('[,"\r\n]') then
		text = '"' .. text:gsub('"', '""') .. '"'
	end

	return text
end

local function csv_number(n, fmt)
	n = tonumber(n)
	return n and string.format(fmt or "%d", n) or ""
end

local function csv_percent(fraction)
	fraction = tonumber(fraction)

	if not fraction then
		return ""
	end

	local percent = fraction * 100
	local rounded = math.floor(percent + 0.5)

	return math.abs(percent - rounded) < 0.05 and tostring(rounded) or string.format("%.1f", percent)
end

local function yes_no(value)
	if value == nil then
		return ""
	end

	return value and "yes" or "no"
end

function H.csv_lines()
	local runs = H.load().runs
	local day_columns = 3

	for _, run in ipairs(runs) do
		for _, day in ipairs(run.days or {}) do
			day_columns = math.max(day_columns, tonumber(day.stage) or 1)
		end
	end

	local header = { "Date", "Contract", "Job ID", "Difficulty", "One Down", "Time", "Seconds", "Days" }

	for i = 1, day_columns do
		header[#header + 1] = "Day " .. i
	end

	for _, name in ipairs({ "Stealth", "Players", "Dropped in", "Record", "Stealth bonus %", "Bonus earned %", "XP total" }) do
		header[#header + 1] = name
	end

	for _, part in ipairs(H.XP_PARTS) do
		header[#header + 1] = "XP " .. part.name
	end

	local lines = { table.concat(header, ",") }
	local best_diff, best_overall = {}, {}

	for _, run in ipairs(runs) do
		local record = ""

		if H.counts(run) then
			local diff_key = tostring(run.job_id) .. "|" .. tostring(run.difficulty) .. (run.one_down and "|od" or "")
			local overall = best_overall[run.job_id]
			local diff = best_diff[diff_key]

			if not overall or run.total < overall then
				record = "contract"
			elseif not diff or run.total < diff then
				record = "difficulty"
			end

			if not overall or run.total < overall then
				best_overall[run.job_id] = run.total
			end

			if not diff or run.total < diff then
				best_diff[diff_key] = run.total
			end
		end

		local day_time = {}

		for index, day in ipairs(run.days or {}) do
			day_time[tonumber(day.stage) or index] = day.time
		end

		local xp = type(run.xp) == "table" and run.xp or nil
		local row = {
			csv_field(run.date),
			csv_field(run.job_name or run.job_id),
			csv_field(run.job_id),
			csv_field(H.difficulty_name(run.difficulty)),
			yes_no(run.one_down or false),
			csv_field(H.format_time(run.total)),
			csv_number(run.total, "%.1f"),
			csv_number(#(run.days or {}))
		}

		for i = 1, day_columns do
			row[#row + 1] = day_time[i] and csv_field(H.format_time(day_time[i])) or ""
		end

		for _, value in ipairs({
			yes_no(run.stealth),
			csv_number(run.players),
			yes_no(run.dropped_in or false),
			record,
			csv_percent(run.ghost_bonus),
			csv_percent(run.ghost_earned),
			xp and csv_number(xp.total) or ""
		}) do
			row[#row + 1] = value
		end

		for _, part in ipairs(H.XP_PARTS) do
			row[#row + 1] = xp and csv_number(xp.parts and xp.parts[part.key]) or ""
		end

		lines[#lines + 1] = table.concat(row, ",")
	end

	return lines
end

function H.write_csv()
	local ok, lines = pcall(H.csv_lines)

	if not ok then
		H.log("could not build the CSV: " .. tostring(lines))
		return false
	end

	local file = io.open(H.CSV_FILE, "wb")

	if not file then
		H.log("could not write " .. H.CSV_FILE .. " (open in another program?)")
		return false
	end

	file:write("\239\187\191", table.concat(lines, "\r\n"), "\r\n")
	file:close()

	return true
end

function H.on_day_finished(info)
	if not info.success then
		return nil
	end

	local current = Global.heist_run_times_current

	if info.stage == 1 or not current or current.job_id ~= info.job_id
		or current.difficulty ~= info.difficulty or (current.one_down or false) ~= (info.one_down or false) then
		current = {
			job_id = info.job_id,
			difficulty = info.difficulty,
			one_down = info.one_down,
			days = {},
			dropped_in = false,
			stealth = true,
			missing_days = info.stage ~= 1
		}
		Global.heist_run_times_current = current
	end

	for index = #current.days, 1, -1 do
		local day = current.days[index]

		if day.stage == info.stage and day.level_id == info.level_id then
			table.remove(current.days, index)
		end
	end

	current.days[#current.days + 1] = {
		stage = info.stage, level_id = info.level_id, time = info.time, xp = info.xp, bags = info.bags,
		ghost_bonus = info.ghost_bonus, ghost_earned = info.ghost_earned
	}
	current.dropped_in = current.dropped_in or not info.from_start
	current.stealth = current.stealth and info.stealth or false

	if not info.last_stage then
		return nil, nil, current.days[#current.days]
	end

	Global.heist_run_times_current = nil

	local total = 0
	local bags
	local ghost_bonus, ghost_earned

	for _, day in ipairs(current.days) do
		total = total + (day.time or 0)

		if type(day.bags) == "number" then
			bags = (bags or 0) + day.bags
		end

		if type(day.ghost_bonus) == "number" then
			ghost_bonus = math.max(ghost_bonus or 0, day.ghost_bonus)
		end

		if type(day.ghost_earned) == "number" then
			ghost_earned = (ghost_earned or 0) + day.ghost_earned
		end
	end

	local run = {
		job_id = info.job_id,
		job_name = info.job_name,
		difficulty = info.difficulty,
		one_down = info.one_down or false,
		total = total,
		xp = H.sum_xp(current.days),
		bags = bags,
		days = current.days,
		date = info.date,
		stealth = current.stealth,
		ghost_bonus = ghost_bonus,
		ghost_earned = ghost_earned,
		players = info.players,
		dropped_in = current.dropped_in or current.missing_days or false
	}

	local previous_best = H.best_for(run.job_id, run.difficulty, run.one_down)
	local previous_overall = H.best_for(run.job_id)

	table.insert(H.load().runs, run)
	H.save()
	H.write_csv()

	local result = {
		new_best = H.counts(run) and (not previous_best or run.total < previous_best.total) or false,
		new_overall = H.counts(run) and (not previous_overall or run.total < previous_overall.total) or false,
		previous_best = previous_best
	}

	return run, result
end

function H.is_text(object)
	return object and object.set_font_size ~= nil and object.text_rect ~= nil
end

function H.find_text(panel, wanted)
	if wanted == nil then
		return nil
	end

	for _, child in ipairs(panel:children()) do
		if H.is_text(child) and child:text() == wanted then
			return child
		end
	end
end
