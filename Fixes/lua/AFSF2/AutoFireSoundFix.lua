_G.AutoFireSoundFixBlacklist = {
	["saw"] = true,
	["saw_secondary"] = true,
	["flamethrower_mk2"] = true,
	["m134"] = true,
	["mg42"] = true,
	["shuno"] = true,
	["system"] = true,
	["par"] = true
}

Hooks:Register("AFSF2_OnWriteBlacklist")
Hooks:Add("BaseNetworkSessionOnLoadComplete","AFSF2_OnLoadComplete",function()
	Hooks:Call("AFSF2_OnWriteBlacklist",AutoFireSoundFixBlacklist)
end)

function RaycastWeaponBase:_soundfix_should_play_normal()
	local name_id = self:get_name_id() or "xX69dank420blazermachineXx"
	local weapon_tweak = tweak_data.weapon[name_id]

	if not self._setup or self._setup.user_unit ~= managers.player:player_unit() then

		return true
	elseif not weapon_tweak then
		return true
	elseif weapon_tweak.use_fix ~= nil then

		return weapon_tweak.use_fix
	elseif AutoFireSoundFixBlacklist[name_id] then

		return true

	elseif not (weapon_tweak.sounds and weapon_tweak.sounds.fire_single) then

		return true
	end
	return false

end

local orig_fire_sound = RaycastWeaponBase._fire_sound
function RaycastWeaponBase:_fire_sound(...)
	if self:_soundfix_should_play_normal() then
		return orig_fire_sound(self,...)
	end
end

Hooks:PreHook(RaycastWeaponBase,"fire","autofiresoundfix2_raycastweaponbase_fire",function(self,...)
	if not self:_soundfix_should_play_normal() then
		self._bullets_fired = 0
		self:play_tweak_data_sound(self:weapon_tweak_data().sounds.fire_single,"fire_single")
	end
end)

local orig_stop_shooting = RaycastWeaponBase.stop_shooting
function RaycastWeaponBase:stop_shooting(...)
	if self:_soundfix_should_play_normal() then
		return orig_stop_shooting(self,...)
	end

	self._shooting = nil
	self._kills_without_releasing_trigger = nil
	self._bullets_fired = nil

end
