local norecoil_blacklist = {

	["flamethrower_mk2"] = true,
	["system"] = true,
	["china"] = true,
	["money"] = true,

	["r870_shotgun"] = true,
	["ksg"] = true,
	["boot"] = true,
	["m37"] = true,
	["m1897"] = true,
	["m590"] = true,
	["supernova"] = true,

	["winchester1874"] = true,
	["mosin"] = true,
	["m95"] = true,
	["r93"] = true,
	["msr"] = true,
	["model70"] = true,
	["r700"] = true,
	["sbl"] = true,
	["desertfox"] = true,
	["scout"] = true,
	["awp"] = true,

	["peacemaker"] = true,
	["model3"] = true
}

local function eligible(self)
	local unit = self._equipped_unit
	local weap_base = alive(unit) and unit:base()
	if not weap_base or weap_base.akimbo then
		return false
	end

	local weap_hold = weap_base.weapon_hold and weap_base:weapon_hold() or weap_base:get_name_id()
	if norecoil_blacklist[weap_hold] then
		return false
	end

	local tweak = weap_base:weapon_tweak_data()
	return not (tweak and tweak.categories and table.contains(tweak.categories, "bow"))
end

Hooks:PostHook(PlayerStandard, "_check_action_primary_attack", "norecoil_shooting", function(self)
	if self._shooting and self._state_data.in_steelsight and eligible(self) then
		self._ext_camera:play_redirect(self:get_animation("idle"))
	end
end)

Hooks:PostHook(PlayerStandard, "_check_stop_shooting", "norecoil_stop_shooting", function(self)
	if self._state_data.in_steelsight and eligible(self) then
		self._ext_camera:play_redirect(self:get_animation("idle"))
	end
end)
