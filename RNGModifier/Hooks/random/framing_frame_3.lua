local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[105506] = "_chooseServerRoom",
	[104909] = "_escape",
	[105360] = "_1keycard",
	[100609] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawn2keycard"] = _tmp_data[_level_id]["spawn2keycard"] or 0
		_tmp_data[_level_id]["spawn2keycard"] = _tmp_data[_level_id]["spawn2keycard"] + 1
		if _tmp_data[_level_id]["spawn2keycard"] == 1 then
			local _2keycard_A = RNGModifier:SafeGetData(_level_id, "_2keycard_A") or 0
			_2keycard_A = _2keycard_A - 1
			if _2keycard_A > 0 then
				rand = _2keycard_A
			end
		else
			local _2keycard_B = RNGModifier:SafeGetData(_level_id, "_2keycard_B") or 0
			_2keycard_B = _2keycard_B - 1
			if _2keycard_B > 0 then
				rand = _2keycard_B
			end
		end
		return rand
	end,
	[100697] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["RandomHarrdDrive"] = _tmp_data[_level_id]["RandomHarrdDrive"] or 0
		_tmp_data[_level_id]["RandomHarrdDrive"] = _tmp_data[_level_id]["RandomHarrdDrive"] + 1
		if _tmp_data[_level_id]["RandomHarrdDrive"] == 1 then
			local _spawnRandomHarrdDrive_A = RNGModifier:SafeGetData(_level_id, "_spawnRandomHarrdDrive_A") or 0
			_spawnRandomHarrdDrive_A = _spawnRandomHarrdDrive_A - 1
			if _spawnRandomHarrdDrive_A > 0 then
				rand = _spawnRandomHarrdDrive_A
			end
		else
			local _spawnRandomHarrdDrive_B = RNGModifier:SafeGetData(_level_id, "_spawnRandomHarrdDrive_B") or 0
			_spawnRandomHarrdDrive_B = _spawnRandomHarrdDrive_B - 1
			if _spawnRandomHarrdDrive_B > 0 then
				rand = _spawnRandomHarrdDrive_B
			end
		end
		return rand
	end,
	[100714] = "_spawnRandomPhone",
	[100784] = "_spawnRandomPads",
	[104086] = "_spawnRandomLaptop",
	[100461] = function(self, rand)
		rand = self:PickValueFromList(rand, "_spawnRandomVault")
		return rand
	end,
	[102968] = function(self, rand)
		rand = self:PickValueFromList(rand, "_wine")
		return rand
	end,
	[103893] = "_block"
}
