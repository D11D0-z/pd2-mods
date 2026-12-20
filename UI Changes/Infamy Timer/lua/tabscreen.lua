if not _G.InfamyTimer then
	dofile(ModPath .. "lua/core.lua")
end

local T = _G.InfamyTimer

if not HUDManager or HUDManager._infamy_timer_tab_hooked then
	return
end

HUDManager._infamy_timer_tab_hooked = true

local TEXT_NAME = "infamy_timer_text"

local function place(screen)
	local wrapper = screen._bottom and screen._bottom:child("profile_wrapper_panel")
	local panel = wrapper or screen._bottom

	if not panel then
		return
	end

	local old = panel:child(TEXT_NAME)

	if old then
		panel:remove(old)
	end

	local label = T.draw_rows(panel, TEXT_NAME, 3)

	if not label then
		T.tab_text = nil
		return
	end

	if wrapper then

		label:set_left(0)
		label:set_bottom(wrapper:h() - 64 - 8)
	else
		label:set_center_x(panel:w() / 2)
		label:set_bottom(panel:h() - 110)
	end

	T.tab_text = label
end

Hooks:PostHook(HUDManager, "show_stats_screen", "InfamyTimer_show_stats_screen", function(self)
	local ok, err = pcall(place, self._hud_statsscreen or {})

	if not ok and not T._tab_error_logged then
		T._tab_error_logged = true
		T.log("tab screen error: " .. tostring(err))
	end
end)

function T.refresh_tab_text()
	local label = T.tab_text

	if not label or not alive(label) then
		T.tab_text = nil
		return
	end

	local bottom = label:bottom()

	T.draw_rows(label:parent(), TEXT_NAME, 3)
	label:set_bottom(bottom)
end
