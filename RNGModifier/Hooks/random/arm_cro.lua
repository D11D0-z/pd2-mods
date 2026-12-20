local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100028] = function(self, rand)
		local _rand_truck_amount = RNGModifier:SafeGetData(_level_id, "_rand_truck_amount") or 0
		_rand_truck_amount = _rand_truck_amount - 1
		if _rand_truck_amount <= 0 or _rand_truck_amount > 4 then

		else
			local _truck_list = {
				3, 2, 1,
				4
			}
			rand = _truck_list[_rand_truck_amount]
		end
		return rand
	end,
	[101625] = "_spawn",
	[100126] = "_escape",
	[102196] = "_ammo_bag",
	[102202] = "_doctor_bag",
	[100920] = "_escape_day"
}
