local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101365] = "_rnd_storage_unit_location",
	[100903] = "_rnd_left_briefcase_pos",
	[101076] = "_rnd_mid_briefcase_pos",
	[101316] = "_rnd_back_briefcase_pos",
	[100294] = function(self, rand)

		rand = self:PickValueFromList(rand, "_random_escape_position")
		return rand
	end,
	[100424] = "_saw",
	[100300] = "_cop",
	[100730] = function(self, rand)

		rand = self:PickValueFromList(rand, "_car_crash_drive_in")
		return rand
	end,
	[100962] = "_assets",
	[101237] = "_middle_gate"
}
