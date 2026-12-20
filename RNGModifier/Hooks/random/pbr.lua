local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100002] = "_entrance",
	[101482] = "_tools",
	[100013] = { flag = "_gate", rand = 5 },
	[100165] = { flag = "_gate", rand = 5 },
	[100170] = { flag = "_gate", rand = 5 },
	[100357] = "_control_room1",
	[100353] = "_control_room2",
	[100012] = "_control_room3",
	[101060] = { flag = "_vault", rand = 1 },
	[101061] = { flag = "_vault", rand = 1 },
	[101062] = { flag = "_vault", rand = 2 },
	[101690] = { flag = "_vault", rand = 3 },
	[101350] = "_deny",
	[101367] = "_helipad",
	[102318] = "_big_satellite",
	[101386] = "_roof_satellite",
	[101387] = "_behind_satellite",
	[101389] = "_lockers_satellite",
	[101436] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["select_two_bomb_crates"] = _tmp_data[_level_id]["select_two_bomb_crates"] or 0
		_tmp_data[_level_id]["select_two_bomb_crates"] = _tmp_data[_level_id]["select_two_bomb_crates"] + 1
		if _tmp_data[_level_id]["select_two_bomb_crates"] == 1 then
			local _bomb_crate_A = RNGModifier:SafeGetData(_level_id, "_bomb_crate_A") or 0
			_bomb_crate_A = _bomb_crate_A - 1
			if _bomb_crate_A > 0 then
				rand = _bomb_crate_A
			end
		else
			local _bomb_crate_B = RNGModifier:SafeGetData(_level_id, "_bomb_crate_B") or 0
			_bomb_crate_B = _bomb_crate_B - 1
			if _bomb_crate_B > 0 then
				rand = _bomb_crate_B
			end
		end
		return rand
	end,
	[101374] = function(self, rand)
		_tmp_data["pbr"] = _tmp_data["pbr"] or {}
		_tmp_data["pbr"]["_three_rnd_satellites"] = _tmp_data["pbr"]["_three_rnd_satellites"] or 0
		_tmp_data["pbr"]["_three_rnd_satellites"] = _tmp_data["pbr"]["_three_rnd_satellites"] + 1
		local _three_rnd_satellites = _tmp_data["pbr"]["_three_rnd_satellites"]
		local _eID = {}
		for _, _name in pairs({"_three_satellites_A", "_three_satellites_B", "_three_satellites_C"}) do
			local _var = RNGModifier:SafeGetData("pbr", _name) or 0
			if _var > 1 then
				table.insert(_eID, _var - 1)
			end
		end
		_three_rnd_satellites = _eID[_three_rnd_satellites]
		if type(_three_rnd_satellites) == 'number' and _three_rnd_satellites > 0 then
			_three_rnd_satellites = table.index_of(self._unused_randoms, _three_rnd_satellites)
			if _three_rnd_satellites > 0 then
				rand = _three_rnd_satellites
			end
		end
		return rand
	end,
	[102314] = function(self, rand)
		_tmp_data["pbr"] = _tmp_data["pbr"] or {}
		_tmp_data["pbr"]["_three_rnd_satellites"] = _tmp_data["pbr"]["_three_rnd_satellites"] or 0
		_tmp_data["pbr"]["_three_rnd_satellites"] = _tmp_data["pbr"]["_three_rnd_satellites"] + 1
		local _three_rnd_satellites = _tmp_data["pbr"]["_three_rnd_satellites"]
		local _eID = {}
		for _, _name in pairs({"_three_satellites_A", "_three_satellites_B", "_three_satellites_C"}) do
			local _var = RNGModifier:SafeGetData("pbr", _name) or 0
			if _var > 1 then
				table.insert(_eID, _var - 1)
			end
		end
		_three_rnd_satellites = _eID[_three_rnd_satellites]
		if type(_three_rnd_satellites) == 'number' and _three_rnd_satellites > 0 then
			_three_rnd_satellites = table.index_of(self._unused_randoms, _three_rnd_satellites)
			if _three_rnd_satellites > 0 then
				rand = _three_rnd_satellites
			end
		end
		return rand
	end,
	[102207] = function(self, rand)
		local _loot = RNGModifier:SafeGetData (_level_id, "_loot") or 0
		_loot = _loot - 1
		if _loot > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_loot_step"] = _tmp_data[_level_id]["_loot_step"] or 0
			_tmp_data[_level_id]["_loot_step"] = _tmp_data[_level_id]["_loot_step"] + 1
			local _loot_step = _tmp_data[_level_id]["_loot_step"]
			local o_rand
			if _loot_step == 1 then
				o_rand = 102224
			elseif _loot_step == 2 then
				o_rand = 102225
			elseif _loot_step == 3 then
				o_rand = 102219
			elseif _loot_step == 4 then
				o_rand = 102218
			elseif _loot_step == 5 then
				o_rand = 102216
			elseif _loot_step == 6 then
				o_rand = 102217
			end
			if o_rand then
				for __r, __ele in pairs(self._original_on_executed) do
					if __ele.id == o_rand then
						local p_rand = table.index_of(self._unused_randoms, __r)
						if p_rand >= 1 then
							rand = p_rand
						end
						break
					end
				end
			end
		end
		return rand
	end
}
