local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[102082] = "_assets",
	[100238] = function(self, rand)
		_tmp_data["moon"] = _tmp_data["moon"] or {}
		_tmp_data["moon"]["_rnd_excursion"] = _tmp_data["moon"]["_rnd_excursion"] or 0
		_tmp_data["moon"]["_rnd_excursion"] = _tmp_data["moon"]["_rnd_excursion"] + 1
		local _rnd_excursion = _tmp_data["moon"]["_rnd_excursion"]
		local _eID = {}
		for _, _name in pairs({"_select_excursion_A", "_select_excursion_B", "_select_excursion_C"}) do
			local _var = RNGModifier:SafeGetData("moon", _name) or 0
			if _var > 1 then
				table.insert(_eID, _var - 1)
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
	[100240] = function(self, rand)
		_tmp_data["moon"] = _tmp_data["moon"] or {}
		_tmp_data["moon"]["_rnd_excursion"] = _tmp_data["moon"]["_rnd_excursion"] or 0
		_tmp_data["moon"]["_rnd_excursion"] = _tmp_data["moon"]["_rnd_excursion"] + 1
		local _rnd_excursion = _tmp_data["moon"]["_rnd_excursion"]
		local _eID = {}
		for _, _name in pairs({"_select_excursion_A", "_select_excursion_B", "_select_excursion_C"}) do
			local _var = RNGModifier:SafeGetData("moon", _name) or 0
			if _var > 1 then
				table.insert(_eID, _var - 1)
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
	end
}
