local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100321] = "_spawn",
	[102888] = "_table_1",
	[102938] = function(self, rand)
		rand = self:PickValueFromList(rand, "_table_2")
		return rand
	end,
	[102970] = function(self, rand)
		rand = self:PickValueFromList(rand, "_table_3")
		return rand
	end,
	[101333] = "_safe1",
	[100735] = "_safe_amount",
	[103217] = { flag = "_weapons", rand = 5 }
}
