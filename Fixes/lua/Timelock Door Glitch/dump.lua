local TDG = _G.TimelockDoorGlitch
local player = TDG and managers.player and managers.player:player_unit()
if not alive(player) then return end

local cam = player:camera()
local from = cam:position()
local ray = World:raycast("ray", from, from + cam:rotation():y() * 3000, "slot_mask", managers.slot:get_mask("all"), "ignore_unit", player)
if not ray or not alive(ray.unit) then
	TDG:notify(TDG:status_text() .. " - nothing under crosshair")
	return
end

local unit = ray.unit
TDG:log(string.format("dump: unit key %s at %s", unit:name():key(), tostring(unit:position())))
for i = 0, unit:num_bodies() - 1 do
	local body = unit:body(i)
	if body then
		TDG:log(string.format("  body %d key %s enabled=%s mover=%s", i, body:name():key(), tostring(body:enabled()), tostring(body:collides_with_mover())))
	end
end

TDG:notify(TDG:status_text() .. " - dumped " .. unit:num_bodies() .. " bodies to the BLT log")
