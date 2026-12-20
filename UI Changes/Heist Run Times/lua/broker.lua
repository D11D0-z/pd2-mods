if not _G.HeistRunTimes then
	dofile(ModPath .. "lua/core.lua")
end

local H = _G.HeistRunTimes

if not ContractBrokerHeistItem or H.broker_hooked then
	return
end

H.broker_hooked = true

local PADDING = 10
local MIN_FONT_SIZE = 12

local get_last_played_text_original = ContractBrokerHeistItem.get_last_played_text

function ContractBrokerHeistItem:get_last_played_text(...)
	local text = get_last_played_text_original(self, ...)

	self._hrt_last_played_text = text

	return text
end

local is_text = H.is_text
local find_text = H.find_text

local function left_limit(panel, row_bottom, exclude)
	local limit = 0

	for _, child in ipairs(panel:children()) do
		if child ~= exclude and is_text(child) and child:visible() and child:text() ~= ""
			and math.abs(child:bottom() - row_bottom) <= 2 and child:left() < panel:w() * 0.5 then
			limit = math.max(limit, child:right())
		end
	end

	return limit
end

local function measure(text, label, size)
	text:set_text(label)
	text:set_font_size(size)

	local _, _, w, h = text:text_rect()

	text:set_size(w, h)

	return w
end

local function add_best_time(item)
	local panel = item._panel

	if not panel or not alive(panel) or type(item._job_data) ~= "table" then
		return
	end

	local best = H.best_by_job()[H.real_job_id(item._job_data.job_id)]

	local labels

	if best then
		local time = H.format_time(best.total)

		labels = {}

		if best.days and #best.days > 1 then
			local split = {}

			for index, day in ipairs(best.days) do
				split[#split + 1] = "D" .. tostring(day.stage or index) .. " " .. H.format_time(day.time)
			end

			split = table.concat(split, "  ")
			labels[#labels + 1] = string.format("BEST: %s  (%s)", time, split)
			labels[#labels + 1] = string.format("%s  (%s)", time, split)
		end

		labels[#labels + 1] = string.format("BEST: %s", time)
		labels[#labels + 1] = time
	else
		labels = { "No personal best", "No PB" }
	end

	local size = tweak_data.menu.pd2_medium_font_size * 0.8
	local text = panel:text({
		name = "hrt_best_time",
		text = "",
		align = "right",
		halign = "right",
		valign = "top",
		vertical = "top",
		layer = 1,
		alpha = best and 1 or 0.6,
		font = tweak_data.menu.pd2_medium_font,
		font_size = size,
		color = Color(0.35, 0.72, 0.47)
	})

	local function place()
	if not alive(panel) or not alive(text) then
		return
	end

	local last_played = item._hrt_last_played
	local right, bottom

	if not (last_played and alive(last_played)) then
		last_played = find_text(panel, item._hrt_last_played_text)
		item._hrt_last_played = last_played
	end

	if last_played then
		last_played:set_visible(false)

		right, bottom = last_played:right(), last_played:bottom()
	else
		right, bottom = panel:w() * 0.6, panel:h() * 0.5 + PADDING * 0.5
	end

	local room = right - (left_limit(panel, bottom, text) + 2 * PADDING)

	local fits = false

	for index, label in ipairs(labels) do
		label = label:upper()

		local w = measure(text, label, size)

		if w <= room then
			fits = true
			break
		end

		if index == #labels and room > 0 then
			fits = measure(text, label, math.max(math.floor(size * room / w), MIN_FONT_SIZE)) <= room
		end
	end

	text:set_visible(fits)

	if text:text():sub(1, 5) == "BEST:" then
		text:set_range_color(0, 5, Color.yellow)
	end

	text:set_right(math.round(right))
	text:set_bottom(math.round(bottom))
	end

	place()

	if DelayedCalls then
		DelayedCalls:Add("HeistRunTimes_broker_" .. tostring(item), 0, place)
	end
end

Hooks:PostHook(ContractBrokerHeistItem, "init", "HeistRunTimes_broker_row", function(self)
	local ok, err = pcall(add_best_time, self)

	if not ok and not H.broker_error_logged then
		H.broker_error_logged = true
		H.log("could not show the best time in the Contract Broker: " .. tostring(err))
	end
end)
