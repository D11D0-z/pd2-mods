_G.MoveBagPopup = _G.MoveBagPopup or {}
local M = MoveBagPopup
if M.loaded then
	return
end
M.loaded = true

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

M.path = ModPath
M.settings = ModKit.settings(SavePath .. "move_bag_popup.json", { x = 0, y = 0, instant = true })

function M:Apply(hudtemp)
	hudtemp = hudtemp or self.hudtemp
	local panel = hudtemp and hudtemp._temp_panel
	if not panel or not alive(panel) then
		return
	end

	local parent = panel:parent()
	if not parent or not alive(parent) then
		return
	end

	local cx, cy = panel:x(), panel:y()
	local ax, ay = hudtemp._mbp_applied_x, hudtemp._mbp_applied_y
	if not hudtemp._mbp_base_x or not ax or math.abs(cx - ax) > 0.5 or math.abs(cy - ay) > 0.5 then
		hudtemp._mbp_base_x, hudtemp._mbp_base_y = cx, cy
	end

	local dx = parent:w() * (tonumber(self.settings.x) or 0) / 100
	local dy = parent:h() * (tonumber(self.settings.y) or 0) / 100
	local nx, ny = hudtemp._mbp_base_x + dx, hudtemp._mbp_base_y + dy
	panel:set_position(nx, ny)
	hudtemp._mbp_applied_x, hudtemp._mbp_applied_y = panel:x(), panel:y()
end
