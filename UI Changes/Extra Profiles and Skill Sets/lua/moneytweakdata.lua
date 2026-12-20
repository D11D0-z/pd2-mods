_G[ModPath] = _G[ModPath] or {}
if _G[ModPath][RequiredScript] then return end
_G[ModPath][RequiredScript] = true

Hooks:PostHook(MoneyTweakData, "init" , "EPSS-PostHook-MoneyTweakData:init" , function(self, ...)
	local wanted_amount = EPSS:session_profiles()
	if wanted_amount < #self.skill_switch_cost then
		table.crop(self.skill_switch_cost, wanted_amount)
	elseif wanted_amount > #self.skill_switch_cost then
		local start_idx = #self.skill_switch_cost + 1
		for i = start_idx, wanted_amount do
			self.skill_switch_cost[i] = {spending = 0, offshore = 0}
		end
	end
end)
