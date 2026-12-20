local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100190] = "_truck",
	[100126] = "_spawn",
	[105635] = "_fan_or_scaffold",
	[105636] = function(self, rand)
		rand = self:PickValueFromList(rand, "_pick_fan")
		return rand
	end,
	[105640] = "_drill_or_streetlight",
	[105639] = "_pick_drill",
	[105638] = "_pick_streetlight",
	[105670] = "_corret_powerbox",
	[105720] = "_corret_powerbox",
	[105721] = "_corret_powerbox",
	[105669] = "_corret_powerbox"
}
