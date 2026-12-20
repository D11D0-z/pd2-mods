if not _G.HeistRunTimes then
	dofile(ModPath .. "lua/core.lua")
end

local H = _G.HeistRunTimes

if H.menu_hooked then
	return
end

H.menu_hooked = true

local CONTRACTS_PER_PAGE = 8
local RUNS_PER_PAGE = 12
local XP_RUNS_PER_PAGE = 2

H.ui = H.ui or {}
local UI = H.ui

function UI.open_list(page)
	local list = H.contracts()
	local total_runs = 0

	for _, entry in ipairs(list) do
		total_runs = total_runs + #entry.runs
	end

	ModKit.pages({
		title = #list == 0 and "Heist Run Times" or "Heist Run Times - fastest time per contract",
		page = page,
		per_page = CONTRACTS_PER_PAGE,
		count = #list,
		empty_text = "No completed contracts recorded yet.\n\nFinish a contract and its time will show up here.",
		open = UI.open_list,
		header = function(p, pages)
			return string.format("%d contracts, %d completed runs. Pick a contract to see every run.\nPage %d of %d.", #list, total_runs, p, pages)
		end,
		option = function(index, p)
			local entry = list[index]
			local label

			if entry.best then
				local days = H.days_text(entry.best, " + ")

				label = string.format("%s  -  %s  (%s)%s", entry.name, H.format_time(entry.best.total), H.difficulty_name(entry.best.difficulty), days and ("  [" .. days .. "]") or "")
			else
				label = string.format("%s  -  no full run from the start", entry.name)
			end

			return {
				text = label,
				callback = function()
					UI.open_contract(entry.job_id, 1, p)
				end
			}
		end
	})
end

local function run_line(index, run, best)
	local marker = (best and run == best) and "  <- fastest" or ""
	local days_text = H.days_text(run)
	local days = days_text and ("  [" .. days_text .. "]") or ""

	local xp = (run.bags and ("  " .. run.bags .. " bags") or "") .. (run.xp and ("  " .. H.format_xp(run.xp.total) .. " XP") or "")

	return string.format("%d. %s  %s  (%s)%s%s%s", index, tostring(run.date or "?"), H.format_time(run.total),
		H.run_settings_text(run), xp, days, marker)
end

local function xp_lines(item)
	local run = item.run
	local lines = {
		"",
		string.format("%d. %s  %s  (%s)", item.number, tostring(run.date or "?"), H.format_time(run.total), H.run_settings_text(run)),
		"    TOTAL: " .. H.format_xp(run.xp.total) .. " XP"
	}

	for _, line in ipairs(H.xp_part_lines(run.xp)) do
		lines[#lines + 1] = "    " .. line
	end

	if run.days and #run.days > 1 then
		local per_day = {}

		for _, day in ipairs(run.days) do
			per_day[#per_day + 1] = day.xp and H.format_xp(day.xp.total) or "?"
		end

		lines[#lines + 1] = "    Per day: " .. table.concat(per_day, " + ")
	end

	return lines
end

function UI.open_xp(job_id, page, contract_page, list_page)
	local _, by_job = H.contracts()
	local entry = by_job[job_id]

	if not entry then
		UI.open_list(list_page)
		return
	end

	local runs = {}

	for index = #entry.runs, 1, -1 do
		if entry.runs[index].xp then
			runs[#runs + 1] = { number = #entry.runs - index + 1, run = entry.runs[index] }
		end
	end

	ModKit.pages({
		title = entry.name .. " - XP",
		page = page,
		per_page = XP_RUNS_PER_PAGE,
		count = #runs,
		empty_text = "No XP recorded for this contract yet.\n\nXP is recorded for runs finished with this version of the mod.",
		prev_text = "< Newer runs",
		next_text = "Older runs >",
		extra = { text = "Back to runs", callback = function() UI.open_contract(job_id, contract_page, list_page) end },
		open = function(p)
			UI.open_xp(job_id, p, contract_page, list_page)
		end,
		header = function(p, pages)
			return string.format("Where the XP came from, newest first (page %d of %d):", p, pages)
		end,
		line = function(index)
			return xp_lines(runs[index])
		end
	})
end

local function contract_header(entry, run_count, page, pages)
	local lines = {}

	if entry.best then
		lines[#lines + 1] = "FASTEST: " .. H.format_time(entry.best.total) .. "  (" .. H.run_settings_text(entry.best) .. ", " .. tostring(entry.best.date) .. ")"

		local days = H.days_text(entry.best)

		if days then
			lines[#lines + 1] = "    " .. days
		end
	else
		lines[#lines + 1] = "FASTEST: none yet (only drop-in runs recorded)"
	end

	local most_xp, total_xp

	for _, run in ipairs(entry.runs) do
		if run.xp then
			total_xp = (total_xp or 0) + run.xp.total

			if not most_xp or run.xp.total > most_xp.xp.total then
				most_xp = run
			end
		end
	end

	if most_xp then
		lines[#lines + 1] = string.format("MOST XP: %s  (%s, %s)   XP from all runs: %s", H.format_xp(most_xp.xp.total),
			H.run_settings_text(most_xp), tostring(most_xp.date), H.format_xp(total_xp))
	end

	local per_difficulty = H.best_per_difficulty(entry)

	if #per_difficulty > 0 then
		lines[#lines + 1] = ""
		lines[#lines + 1] = "Best per difficulty:"

		for _, run in ipairs(per_difficulty) do
			local days = H.days_text(run)

			lines[#lines + 1] = string.format("  %s%s: %s%s", H.difficulty_name(run.difficulty), run.one_down and " (One Down)" or "", H.format_time(run.total), days and ("  [" .. days .. "]") or "")
		end
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = string.format("All %d runs, newest first (page %d of %d):", run_count, page, pages)

	return lines
end

function UI.open_contract(job_id, page, list_page)
	local _, by_job = H.contracts()
	local entry = by_job[job_id]

	if not entry then
		UI.open_list(list_page)
		return
	end

	local runs = {}

	for index = #entry.runs, 1, -1 do
		runs[#runs + 1] = entry.runs[index]
	end

	ModKit.pages({
		title = entry.name,
		page = page,
		per_page = RUNS_PER_PAGE,
		count = #runs,
		prev_text = "< Newer runs",
		next_text = "Older runs >",
		extra = { text = "Back to contracts", callback = function() UI.open_list(list_page) end },
		open = function(p)
			UI.open_contract(job_id, p, list_page)
		end,
		before = function(p)
			return { text = "XP breakdowns", callback = function() UI.open_xp(job_id, 1, p, list_page) end }
		end,
		header = function(p, pages)
			return contract_header(entry, #runs, p, pages)
		end,
		line = function(index)
			return run_line(index, runs[index], entry.best)
		end
	})
end

ModKit.menu({
	id = "heist_run_times_menu",
	title = "Heist Run Times",
	desc = "Fastest time on every contract and every completed run.",
	items = {
		{
			type = "button",
			id = "hrt_open",
			title = "View fastest times and runs",
			desc = "Opens the list of contracts with your fastest time on each. Pick one to see every run.",
			callback = function()
				UI.open_list(1)
			end
		}
	}
})
