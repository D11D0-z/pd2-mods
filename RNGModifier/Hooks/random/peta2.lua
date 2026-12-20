local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100014] = "_drop",
	[100033] = function(self, rand)
		rand = self:PickValueFromList(rand, "_cage")
		return rand
	end
}
