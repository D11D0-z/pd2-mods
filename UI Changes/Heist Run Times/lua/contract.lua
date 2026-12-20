

if not _G.HeistRunTimes then
	dofile(ModPath .. "lua/core.lua")
end

local H = _G.HeistRunTimes

if not MenuComponentManager or H.contract_hooked then
	return
end

H.contract_hooked = true

local dim_color
local DAY_NAMES = { "One", "Two", "Three", "Four", "Five", "Six", "Seven" }

local function best_text(job_id, difficulty, one_down)
	local run = difficulty and H.best_for(job_id, difficulty, one_down) or not difficulty and H.best_for(job_id)

	if not run then
		return "PERSONAL BEST", "NONE YET", false, 1
	end

	local labels = { "PERSONAL BEST" }
	local times = { H.format_time(run.total) }
	local days = run.days

	if days and #days > 1 then
		for index, day in ipairs(days) do
			local stage = day.stage or index
			labels[#labels + 1] = "Day " .. (DAY_NAMES[stage] or tostring(stage))
			times[#times + 1] = H.format_time(day.time)
		end
	end

	return table.concat(labels, "\n"), table.concat(times, "\n"), true, #labels
end

local function make_line(panel, name, align)
	return panel:text({
		name = name,
		text = "",
		align = align,
		vertical = "top",
		wrap = false,
		word_wrap = false,
		layer = 1,
		font = tweak_data.menu.pd2_small_font,
		font_size = tweak_data.menu.pd2_small_font_size,
		color = tweak_data.screen_colors.text
	})
end

local find_text = H.find_text

local function size_to_text(text)
	text:set_size(2000, 2000)

	local _, _, w, h = text:text_rect()

	text:set_size(math.ceil(w), math.ceil(h))
end

local function show_best(gui)
	local panel = gui and gui._contract_panel

	if not panel or not alive(panel) then
		return
	end

	local params = gui._node and gui._node:parameters()
	local job_data = params and params.menu_component_data

	if type(job_data) ~= "table" or not job_data.job_id then
		return
	end

	local layout = tweak_data.gui.crime_net.contract_gui
	local padding = layout.padding or 10

	local difficulty = job_data.difficulty

	if not difficulty and job_data.difficulty_id then
		difficulty = tweak_data:index_to_difficulty(job_data.difficulty_id)
	end

	local one_down = job_data.one_down == true or job_data.one_down == 1
	local label_text, time_text, has_best, rows = best_text(H.real_job_id(job_data.job_id), difficulty, one_down)

	dim_color = dim_color or Color(0.6, 0.6, 0.6)

	if not alive(gui._hrt_best_line) or not alive(gui._hrt_best_times) then
		if alive(gui._hrt_best_line) then
			panel:remove(gui._hrt_best_line)
		end

		gui._hrt_best_line = make_line(panel, "hrt_personal_best", "right")
		gui._hrt_best_times = make_line(panel, "hrt_personal_best_times", "left")
	end

	if not alive(gui._hrt_best_vline) then
		gui._hrt_best_vline = panel:rect({ name = "hrt_personal_best_vline", w = 1, h = 1, layer = 1, color = tweak_data.screen_colors.text })
		gui._hrt_best_hline = panel:rect({ name = "hrt_personal_best_hline", w = 1, h = 1, layer = 1, color = tweak_data.screen_colors.text })
	end

	local labels, times = gui._hrt_best_line, gui._hrt_best_times
	local vline, hline = gui._hrt_best_vline, gui._hrt_best_hline

	labels:set_text(label_text)
	times:set_text(time_text)
	times:set_color(has_best and Color(0.35, 0.72, 0.47) or dim_color)
	size_to_text(labels)
	size_to_text(times)

	local exp_title = find_text(panel, managers.localization:to_upper_text("menu_experience"))
	local left, top

	if exp_title then
		left = exp_title:x()
		top = exp_title:bottom() + 4
	else
		left = (layout.text_width or 500) + 2 * padding
		top = panel:h() - padding - math.max(labels:h(), times:h())
	end

	left, top = math.round(left), math.round(top)

	local row_h = labels:h() / rows
	local line_x = math.round(labels:right() - labels:x() + left + 4)

	labels:set_position(left, top)
	vline:set_size(1, math.round(labels:h()))
	vline:set_position(line_x, top)
	times:set_position(line_x + 5, top)
	hline:set_visible(rows > 1)
	hline:set_size(math.round(times:right()) - left, 1)
	hline:set_position(left, math.round(top + row_h))

	local bg = panel:child("hrt_bg") or panel:rect({ name = "hrt_bg", layer = -1, color = Color.black, alpha = 0.6 })

	bg:set_shape(0, 0, panel:w(), panel:h())
end
local function refresh(gui)
	local ok, err = pcall(show_best, gui)

	if not ok and not H.contract_error_logged then
		H.contract_error_logged = true
		H.log("could not show the personal best on the contract screen: " .. tostring(err))
	end
end

Hooks:PostHook(MenuComponentManager, "_create_crimenet_contract_gui", "HeistRunTimes_contract_created", function(self)
	refresh(self._crimenet_contract_gui)
end)

Hooks:PostHook(MenuComponentManager, "set_crimenet_contract_difficulty_id", "HeistRunTimes_contract_difficulty", function(self)
	refresh(self._crimenet_contract_gui)
end)

Hooks:PostHook(MenuComponentManager, "set_crimenet_contract_one_down", "HeistRunTimes_contract_one_down", function(self)
	refresh(self._crimenet_contract_gui)
end)

ModKit.every("hrt_preload", 1, function()
	pcall(H.load)

	return false
end, "menu")
