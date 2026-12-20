Hooks:PostHook(WeaponTweakData, "init", "pelletstack_tweak", function(self)
	local count = 0

	for _, data in pairs(self) do
		if type(data) == "table"
			and type(data.categories) == "table"
			and table.contains(data.categories, "shotgun")
			and data.stack_pellets == nil then
			data.stack_pellets = true
			count = count + 1
		end
	end

	log("[PelletStack] stack_pellets = true set for " .. tostring(count) .. " shotguns")
end)
