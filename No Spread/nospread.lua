local function zero()
	return 0, 0
end

for _, name in ipairs({ "RaycastWeaponBase", "NewRaycastWeaponBase", "WeaponUnderbarrelRaycast", "PlayerTurretBase" }) do
	local c = rawget(_G, name)

	if c then
		c._get_spread = zero
	end
end
