Hooks:PostHook(PlayerManager,"check_skills","ach_init_pm",function(self)
	if not AdvancedCrosshair:UseCompatibility_PlayerManagerCheckSkill() then
		AdvancedCrosshair:OnPlayerManagerCheckSkills(self)
	end
end)

Hooks:PostHook(PlayerManager,"spawned_player","ach_respawn_pm",function(self,id,unit)

	if id == 1 then
		AdvancedCrosshair:RemoveAllCrosshairs(true)
	end
end)
