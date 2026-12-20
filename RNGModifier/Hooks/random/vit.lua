local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[151398] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[150598] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[148798] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[151098] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[147898] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[151698] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[150298] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[148498] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[149698] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[149998] = function(self, rand)
		local _vit_bookshelf = RNGModifier:SafeGetData(_level_id, "_vit_bookshelf") or 0
		_vit_bookshelf = _vit_bookshelf - 1
		if _vit_bookshelf > 0 then
			rand = 1
		end
		return rand
	end,
	[101264] = "_vault_location",
	[101042] = "_laptop_room",
	[101023] = "_laptop_location1",
	[101027] = "_laptop_location2",
	[101040] = "_usb",
	[102621] = "_first_number",
	[102622] = "_second_number",
	[102663] = "_third_number",
	[102664] = "_fourth_number",
	[100786] = "_wirebox_location1",
	[100910] = "_wirebox_location2",
	[100911] = "_wirebox_location3",
	[100912] = "_wirebox_location4",
	[102359] = "_thermite_room",
	[100206] = function(self, rand)
		_tmp_data["vit"] = _tmp_data["vit"] or {}
		_tmp_data["vit"]["_rnd_wirebox"] = _tmp_data["vit"]["_rnd_wirebox"] or 0
		_tmp_data["vit"]["_rnd_wirebox"] = _tmp_data["vit"]["_rnd_wirebox"] + 1
		local _rnd_wirebox = _tmp_data["vit"]["_rnd_wirebox"]
		local _eID = {}
		for _, _name in pairs({"_wirebox_A", "_wirebox_B"}) do
			local _var = RNGModifier:SafeGetData("vit", _name) or 0
			if _var > 1 then
				table.insert(_eID, _var - 1)
			end
		end
		_rnd_wirebox = _eID[_rnd_wirebox]
		if type(_rnd_wirebox) == 'number' and _rnd_wirebox > 0 then
			_rnd_wirebox = table.index_of(self._unused_randoms, _rnd_wirebox)
			if _rnd_wirebox > 0 then
				rand = _rnd_wirebox
			end
		end
		return rand
	end
}
