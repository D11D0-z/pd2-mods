local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[104518] = function(self, rand)
		_tmp_data["hox_2"] = _tmp_data["hox_2"] or {}
		_tmp_data["hox_2"]["_rnd_excursion"] = _tmp_data["hox_2"]["_rnd_excursion"] or 0
		_tmp_data["hox_2"]["_rnd_excursion"] = _tmp_data["hox_2"]["_rnd_excursion"] + 1
		local _rnd_excursion = _tmp_data["hox_2"]["_rnd_excursion"]
		local _eID = {}
		for _, _name in pairs({"_select_excursion_A", "_select_excursion_B", "_select_excursion_C"}) do
			local _var = RNGModifier:SafeGetData("hox_2", _name) or 0
			if _var > 1 then
				table.insert(_eID, (RNGModifier:SafeGetData("hox_2", _name) - 1))
			end
		end
		_rnd_excursion = _eID[_rnd_excursion]
		if type(_rnd_excursion) == 'number' and _rnd_excursion > 0 then
			_rnd_excursion = table.index_of(self._unused_randoms, _rnd_excursion)
			if _rnd_excursion > 0 then
				rand = _rnd_excursion
			end
		end
		return rand
	end,
	[104578] = "_request_wait_time",
	[101837] = "_select_it_location",
	[101325] = "_select_sec_location",
	[104419] = "_select_random_powerbox"
}
