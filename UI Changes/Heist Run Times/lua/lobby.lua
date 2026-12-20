

if not _G.HeistRunTimes then
	dofile(ModPath .. "lua/core.lua")
end

local H = _G.HeistRunTimes

if not ContractBoxGui or H.lobby_hooked then
	return
end

H.lobby_hooked = true

local building
local DAY_NAMES = { "One", "Two", "Three", "Four", "Five", "Six", "Seven" }

local find_text = H.find_text

local function fine(text)
	local _, _, w, h = text:text_rect()

	text:set_size(w, h)

	return text
end

local function add_row(box)
	local panel = box._contract_panel

	if not panel or not alive(panel) or panel:h() <= 0 or not box._contract_text_header then
		return
	end

	local job = managers.job
	local job_id = job and job:has_active_job() and (job:current_real_job_id() or job:current_job_id())

	if not job_id then
		return
	end

	local payout_header = find_text(panel, managers.localization:to_upper_text("cn_menu_contract_jobpay_header"))

	if not payout_header then
		return
	end

	local settings = Global.game_settings or {}
	local difficulty, one_down = settings.difficulty, settings.one_down and true or false
	local record_id = H.real_job_id(job_id)
	local best = difficulty and H.best_for(record_id, difficulty, one_down) or not difficulty and H.best_for(record_id)

	local labels = { "PERSONAL BEST" }
	local times = { best and H.format_time(best.total) or "NONE YET" }

	if best and best.days and #best.days > 1 then
		for index, day in ipairs(best.days) do
			local stage = day.stage or index
			labels[#labels + 1] = "Day " .. (DAY_NAMES[stage] or tostring(stage))
			times[#times + 1] = H.format_time(day.time)
		end
	end

	local font = tweak_data.menu.pd2_small_font
	local font_size = tweak_data.menu.pd2_small_font_size
	local row_top = payout_header:bottom()
	local row_h = payout_header:h()
	local shift = row_h * #labels

	for _, child in ipairs(panel:children()) do
		if child:top() >= row_top - 0.5 then
			child:set_y(child:y() + shift)
		end
	end

	local header = fine(panel:text({
		name = "hrt_pb_header",
		text = table.concat(labels, "\n"),
		align = "right",
		font = font,
		font_size = font_size,
		color = tweak_data.screen_colors.text
	}))

	header:set_right(payout_header:right())
	header:set_top(row_top)

	local line_x = math.round(payout_header:right() + 4)

	local value = fine(panel:text({
		name = "hrt_pb_value",
		text = table.concat(times, "\n"),
		font = font,
		font_size = font_size,
		color = best and Color(0.35, 0.72, 0.47) or tweak_data.screen_colors.text,
		alpha = best and 1 or 0.6
	}))

	value:set_position(line_x + 5, math.round(row_top))

	panel:rect({
		name = "hrt_pb_vline",
		x = line_x,
		y = math.round(row_top),
		w = 1,
		h = math.round(header:h()),
		layer = 1,
		color = tweak_data.screen_colors.text
	})

	if #labels > 1 then
		local left = math.round(header:x())

		panel:rect({
			name = "hrt_pb_hline",
			x = left,
			y = math.round(row_top + header:h() / #labels),
			w = math.round(value:right()) - left,
			h = 1,
			layer = 1,
			color = tweak_data.screen_colors.text
		})
	end

	panel:set_h(panel:h() + shift)
	panel:set_y(panel:y() - shift)

	local bg = panel:child("hrt_bg") or panel:rect({ name = "hrt_bg", layer = -1, color = Color.black, alpha = 0.6 })

	bg:set_shape(0, 0, panel:w(), panel:h())
	box._contract_text_header:set_y(box._contract_text_header:y() - shift)
end

local function on_frame(self, panel)
	local box = building

	if not box or panel ~= box._contract_panel then
		return
	end

	building = nil

	local ok, err = pcall(add_row, box)

	if not ok and not H.lobby_error_logged then
		H.lobby_error_logged = true
		H.log("could not show the personal best in the lobby: " .. tostring(err))
	end
end

Hooks:PreHook(ContractBoxGui, "create_contract_box", "HeistRunTimes_lobby_start", function(self)
	if not H.lobby_frame_hooked and BoxGuiObject then
		H.lobby_frame_hooked = true
		Hooks:PreHook(BoxGuiObject, "init", "HeistRunTimes_lobby_frame", on_frame)
	end

	building = self
end)

Hooks:PostHook(ContractBoxGui, "create_contract_box", "HeistRunTimes_lobby_end", function(self)
	building = nil
end)
