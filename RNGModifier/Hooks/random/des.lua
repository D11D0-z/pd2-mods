local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101956] = "_symbol_1",
	[101957] = "_symbol_2",
	[101958] = "_symbol_3",
	[100723] = function(self, rand)
		_tmp_data["des"] = _tmp_data["des"] or {}
		_tmp_data["des"]["_rnd_excursion"] = _tmp_data["des"]["_rnd_excursion"] or 0
		_tmp_data["des"]["_rnd_excursion"] = _tmp_data["des"]["_rnd_excursion"] + 1
		local _rnd_excursion = _tmp_data["des"]["_rnd_excursion"]
		local _eID = {}
		for _, _name in pairs({"room1", "room2"}) do
			local _var = RNGModifier:SafeGetData("des", _name) or 0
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
