if not (ModernMovement and ModernMovement.settings) then
	return
end

local mode = tonumber(ModernMovement.settings.slidebutton) or 1
if mode ~= 2 and mode ~= 3 then
	return
end

if managers.hud and managers.hud._chat_focus then
	return
end
if managers.menu and managers.menu.active_menu and managers.menu:active_menu() then
	return
end

local player = managers.player and managers.player:player_unit()
if not alive(player) then
	return
end

local state = player:movement() and player:movement():current_state()
if state and state._pd3ms_try_key_slide then
	state:_pd3ms_try_key_slide()
end
