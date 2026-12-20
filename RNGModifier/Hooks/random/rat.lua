local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101127] = "_escape_position",
	[100337] = "_chose_methlab_position",
	[102311] = "_ammo_bag",
	[102403] = "_grenade_case",
	[102408] = "_doctor_bag",
	[101581] = function(self, rand)
		local _circuit = RNGModifier:SafeGetData(_level_id, "_circuit") or 0
		_circuit = _circuit - 1
		if _circuit > 0 then
			rand = 9
		end
		return rand
	end
}
