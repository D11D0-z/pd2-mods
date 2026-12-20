local AFFECTED_TREES = {
	st_menu_enforcer_ammo = true
}

local function fix_switch(manager, trees, skills)
	if type(trees) ~= "table" or type(skills) ~= "table" then
		return
	end

	for tree_idx, tree_data in ipairs(tweak_data.skilltree.trees) do
		local saved_tree = trees[tree_idx]
		if AFFECTED_TREES[tree_data.name_id] and saved_tree then
			local spent = 0
			for tier, tier_skills in ipairs(tree_data.tiers) do
				for _, skill_id in ipairs(tier_skills) do
					local skill = skills[skill_id]
					local steps = skill and tonumber(skill.unlocked) or 0
					for step = 1, steps do
						spent = spent + (manager:skill_cost(tier, step) or 0)
					end
				end
			end
			saved_tree.points_spent = Application:digest_value(spent, true)
		end
	end
end

Hooks:PreHook(SkillTreeManager, "_verify_loaded_data", "MoreSensibleAmmo_FixPointsSpent", function(self)
	local ok, err = pcall(function()
		local global = self._global
		if not global then
			return
		end

		for _, switch_data in ipairs(global.skill_switches or {}) do
			fix_switch(self, switch_data.trees, switch_data.skills)
		end

		fix_switch(self, global.trees, global.skills)
	end)

	if not ok then
		log("[More sensible ammo skill tree] points fix failed: " .. tostring(err))
	end
end)
