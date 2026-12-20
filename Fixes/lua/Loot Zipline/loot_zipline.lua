local F = FixesMerge
local SPEED = 8
local MOUNT = "zipline_mount"

if RequiredScript == "lib/units/props/zipline" then
	local Z = rawget(_G, "ZipLine")

	if not Z or not F.once(Z, "loot_zipline") then
		return
	end

	local orig = Z._update_sled

	function Z:_update_sled(t, dt, ...)
		if self._usage_type ~= "person" then
			dt = dt * SPEED
		end

		return orig(self, t, dt, ...)
	end

	return
end

if RequiredScript ~= "lib/managers/missionmanager" or not F.once(MissionManager, "loot_zipline") then
	return
end

local function mount_all()
	if not Network:is_server() then
		return false
	end

	local player = managers.player and managers.player:player_unit()

	if not alive(player) then
		return true
	end

	for _, unit in ipairs(World:find_units_quick("all")) do
		local inter = alive(unit) and unit:interaction()

		if inter and inter.tweak_data == MOUNT then
			inter:set_active(true)
			inter:interact(player)
		end
	end

	return false
end

F.on_mission_ready(nil, function()
	ModKit.every("fixes_loot_zipline", 1, mount_all, "game")
end)
