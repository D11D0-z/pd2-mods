Hooks:PostHook(WeaponFactoryTweakData, "init", "recoilonly_bipod_stats", function(self, params)
	if self.parts and self.parts.wpn_fps_upg_bp_lmg_lionbipod then
		self.parts.wpn_fps_upg_bp_lmg_lionbipod.custom_stats = self.parts.wpn_fps_upg_bp_lmg_lionbipod.custom_stats or {}
		self.parts.wpn_fps_upg_bp_lmg_lionbipod.custom_stats.recoil_horizontal_mult = 2
	end
end)
