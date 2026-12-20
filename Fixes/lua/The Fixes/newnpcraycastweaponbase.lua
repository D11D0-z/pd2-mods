TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.crash_get_spread_newnpcraycast then

	local orig = NewNPCRaycastWeaponBase.init
	function NewNPCRaycastWeaponBase:init(...)
        orig(self, ...)
        local name_id = self:non_npc_name_id()
        local weapon_tweak = tweak_data.weapon[name_id]
        if weapon_tweak and not weapon_tweak.spread then
            tweak_data.weapon[name_id].spread = {}
        end
    end
end
