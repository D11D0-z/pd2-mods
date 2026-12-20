_G[ModPath] = _G[ModPath] or {}
if _G[ModPath][RequiredScript] then return end
_G[ModPath][RequiredScript] = true

Hooks:PostHook(SkillTreeTweakData, "init", "EPSS-PostHook-SkillTreeTweakData:init", function(self, ...)

	local base_num_profiles = #self.skill_switches
	EPSS:update_session_profiles(base_num_profiles)

	local wanted_amount = EPSS:session_profiles()
	if wanted_amount < #self.skill_switches then
		table.crop(self.skill_switches, wanted_amount)
	elseif wanted_amount > #self.skill_switches then
		local start_idx = #self.skill_switches + 1
		for i = start_idx, wanted_amount do
			self.skill_switches[i] = {}
		end
	end
end)
