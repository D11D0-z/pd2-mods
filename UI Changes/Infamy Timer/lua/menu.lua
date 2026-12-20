if not _G.InfamyTimer then
	dofile(ModPath .. "lua/core.lua")
end

local T = _G.InfamyTimer

if T.menu_hooked then
	return
end

T.menu_hooked = true

local HISTORY_PER_PAGE = 6

local function safe_tick(in_heist)
	local ok, err = pcall(T.tick, in_heist)

	if not ok and not T._tick_error_logged then
		T._tick_error_logged = true
		T.log("tick error: " .. tostring(err))
	end
end

ModKit.every("InfamyTimer_menu", 0.05, function(t)
	safe_tick(false)

	if T.lobby_box and T.refresh_lobby_text then
		local ok, err = pcall(T.refresh_lobby_text)

		if not ok and not T._lobby_error_logged then
			T._lobby_error_logged = true
			T.log("lobby text error: " .. tostring(err))
		end
	end
end, "menu")

ModKit.every("InfamyTimer_game", 0.05, function(t)
	safe_tick(Utils and Utils.IsInHeist and Utils:IsInHeist() or false)

	if T.tab_text and T.refresh_tab_text and managers.hud and managers.hud:showing_stats_screen() then
		pcall(T.refresh_tab_text)
	end
end, "game")

local function entry_lines(entry, lines, indent)
	lines[#lines + 1] = indent .. "Play time: " .. T.format_duration(entry.time)
	lines[#lines + 1] = indent .. "In heists: " .. T.format_duration(entry.heist_time)
	lines[#lines + 1] = indent .. "Heists completed: " .. tostring(entry.heists or 0)

	if entry.reached_100 then
		lines[#lines + 1] = indent .. "Reached level 100 after: " .. T.format_duration(entry.reached_100)
	end
end

function T.on_rank_up(done)
	local lines = { string.format("%s took:", T.rank_name(done.rank)) }

	entry_lines(done, lines, "  ")

	if done.partial then
		lines[#lines + 1] = ""
		lines[#lines + 1] = "(Timing started partway through this rank, so the real time was longer.)"
	else
		local best = T.fastest()

		if best == done then
			lines[#lines + 1] = ""
			lines[#lines + 1] = "Your fastest infamy rank so far!"
		elseif best then
			lines[#lines + 1] = ""
			lines[#lines + 1] = string.format("Fastest: %s in %s", T.rank_name(best.rank), T.format_duration(best.time))
		end
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "Timer started for " .. T.rank_name(done.next_rank) .. "."

	local show = function()
		ModKit.show("Infamy Timer", table.concat(lines, "\n"), { ModKit.close_option("OK") })
	end

	if DelayedCalls then
		DelayedCalls:Add("InfamyTimer_rank_up_popup", 1.5, show)
	else
		show()
	end
end

local open_history

local function open_current()
	local data = T.load()
	local lines = {}
	local current = data.current

	if current then
		lines[#lines + 1] = string.format("Current: %s (since %s)", T.rank_name(current.rank), tostring(current.started))
		entry_lines(current, lines, "  ")

		if current.partial then
			lines[#lines + 1] = "  (timing started partway through this rank)"
		end
	else
		lines[#lines + 1] = "Waiting for your profile to load."
	end

	local best = T.fastest()

	lines[#lines + 1] = ""
	lines[#lines + 1] = string.format("Finished ranks recorded: %d", #data.history)

	if best then
		lines[#lines + 1] = string.format("Fastest: %s in %s", T.rank_name(best.rank), T.format_duration(best.time))
	end

	ModKit.show("Infamy Timer", table.concat(lines, "\n"), {
		{ text = "Finished ranks", callback = function() open_history(1) end },
		ModKit.close_option()
	})
end

open_history = function(page)
	local history = T.load().history
	local best = T.fastest()

	ModKit.pages({
		title = "Infamy Timer",
		page = page,
		per_page = HISTORY_PER_PAGE,
		count = #history,
		empty_text = "No finished infamy ranks yet.\n\nThe current rank is being timed; it shows up here when you go infamous.",
		prev_text = "< Newer",
		next_text = "Older >",
		extra = { text = "Back", callback = open_current },
		open = open_history,
		header = function(p, pages)
			return string.format("Finished ranks, newest first (page %d of %d):", p, pages)
		end,
		line = function(n)
			local entry = history[#history - n + 1]
			local marks = (entry == best and "  <- fastest" or "") .. (entry.partial and "  (partial)" or "")

			return {
				"",
				string.format("%s  %s -> %s%s", T.rank_name(entry.rank), tostring(entry.started), tostring(entry.finished), marks),
				"    " .. T.summary(entry)
			}
		end
	})
end

ModKit.menu({
	id = "infamy_timer_menu",
	title = "Infamy Timer",
	desc = "How long each infamy rank takes.",
	items = {
		{ type = "button", id = "infamy_timer_open", title = "View infamy times", desc = "The current rank's timer and every finished rank.", callback = open_current }
	}
})
