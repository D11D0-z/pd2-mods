Hooks:PostHook(SkillTreeTweakData, "init", "testing", function(self)
	self.skills.bandoliers[1].cost = self.costs.default
	self.skills.bandoliers[2].cost = self.costs.pro

	self.skills.ammo_reservoir[1].cost = self.costs.hightier
	self.skills.ammo_reservoir[2].cost = self.costs.hightierpro

	for k,tree in pairs(self.trees) do
		if tree.name_id == "st_menu_enforcer_ammo" then
			self.trees[k].tiers = {
				{
					"scavenging"
				},
				{
					"bandoliers",
					"portable_saw"
				},
				{
					"ammo_reservoir",
					"carbon_blade"
				},
				{
					"ammo_2x"
				}
			}
		end
	end
end)
