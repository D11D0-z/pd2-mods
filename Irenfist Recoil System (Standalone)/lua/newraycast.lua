local MULTS = {
	"recoil_vertical_mult", "recoil_horizontal_mult", "ads_recoil_vertical_mult", "ads_recoil_horizontal_mult",
	"bipod_recoil_vertical_mult", "bipod_recoil_horizontal_mult", "bipod_ads_recoil_vertical_mult", "bipod_ads_recoil_horizontal_mult"
}
local OVERRIDES = { { "rstance", "_rstance" }, { "recoil_table", "_recoil_table" }, { "recoil_loop_point", "_recoil_loop_point" } }
for i, k in ipairs(MULTS) do
	MULTS[i] = "_" .. k
	OVERRIDES[#OVERRIDES + 1] = { k, "_" .. k }
end

Hooks:PostHook(NewRaycastWeaponBase, "_update_stats_values", "recoilonly_newstats", function(self)
	local td = self:weapon_tweak_data()
	self._recoil_table = td.recoil_table
	self._recoil_loop_point = td.recoil_loop_point
	self._recoil_recover_delay = td.recoil_recover_delay
	self._recoil_apply_delay = td.recoil_apply_delay
	self._rstance = nil
	for _, field in ipairs(MULTS) do self[field] = 1 end

	for _, stats in pairs(managers.weapon_factory:get_custom_stats_from_weapon(self._factory_id, self._blueprint)) do
		for _, o in ipairs(OVERRIDES) do
			if stats[o[1]] then self[o[2]] = stats[o[1]] end
		end
	end
end)
