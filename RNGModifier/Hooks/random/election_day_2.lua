local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101027] = "_door",
	[100697] = "_camera",
	[101156] = "_crowbar",
	[103873] = "_jackpot",
	[102527] = "_keycard",
	[103903] = "_enable_crate",
	[103908] = "_enable_crate2",
	[103895] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["select_two"] = _tmp_data[_level_id]["select_two"] or 0
		_tmp_data[_level_id]["select_two"] = _tmp_data[_level_id]["select_two"] + 1
		if _tmp_data[_level_id]["select_two"] == 1 then
			local _create_crate_A = RNGModifier:SafeGetData(_level_id, "_create_crate_A") or 0
			_create_crate_A = _create_crate_A - 1
			if _create_crate_A > 0 then
				rand = _create_crate_A
			end
		else
			local _create_crate_B = RNGModifier:SafeGetData(_level_id, "_create_crate_B") or 0
			_create_crate_B = _create_crate_B - 1
			if _create_crate_B > 0 then
				rand = _create_crate_B
			end
		end
		return rand
	end,
	[103907] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["select_two"] = _tmp_data[_level_id]["select_two"] or 0
		_tmp_data[_level_id]["select_two"] = _tmp_data[_level_id]["select_two"] + 1
		if _tmp_data[_level_id]["select_two"] == 1 then
			local _create_crateC = RNGModifier:SafeGetData(_level_id, "_create_crateC") or 0
			_create_crateC = _create_crateC - 1
			if _create_crateC > 0 then
				rand = _create_crateC
			end
		else
			local _create_crateD = RNGModifier:SafeGetData(_level_id, "_create_crateD") or 0
			_create_crateD = _create_crateD - 1
			if _create_crateD > 0 then
				rand = _create_crateD
			end
		end
		return rand
	end,
	[103927] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["make_six_crates_in_open"] = _tmp_data[_level_id]["make_six_crates_in_open"] or 0
		_tmp_data[_level_id]["make_six_crates_in_open"] = _tmp_data[_level_id]["make_six_crates_in_open"] + 1
		if _tmp_data[_level_id]["make_six_crates_in_open"] == 1 then
			local _spawncrate_A = RNGModifier:SafeGetData(_level_id, "_spawncrate_A") or 0
			_spawncrate_A = _spawncrate_A - 1
			if _spawncrate_A > 0 then
				rand = _spawncrate_A
			end
		else
			local _spawncrate_B = RNGModifier:SafeGetData(_level_id, "_spawncrate_B") or 0
			_spawncrate_B = _spawncrate_B - 1
			local _spawncrate_C = RNGModifier:SafeGetData(_level_id, "_spawncrate_C") or 0
			_spawncrate_C = _spawncrate_C - 1
			local _spawncrate_D = RNGModifier:SafeGetData(_level_id, "_spawncrate_D") or 0
			_spawncrate_D = _spawncrate_D - 1
			if _spawncrate_B > 0 then
				rand = _spawncrate_B
			elseif _spawncrate_C > 0 then
				rand = _spawncrate_C
			elseif _spawncrate_D > 0 then
				rand = _spawncrate_D
			end
		end
		return rand
	end,
	[103928] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["make_two_crates_sealed"] = _tmp_data[_level_id]["make_two_crates_sealed"] or 0
		_tmp_data[_level_id]["make_two_crates_sealed"] = _tmp_data[_level_id]["make_two_crates_sealed"] + 1
		if _tmp_data[_level_id]["make_two_crates_sealed"] == 1 then
			local _spawncrate_E = RNGModifier:SafeGetData(_level_id, "_spawncrate_E") or 0
			_spawncrate_E = _spawncrate_E - 1
			if _spawncrate_E > 0 then
				rand = _spawncrate_E
			end
		else
			local _spawncrate_F = RNGModifier:SafeGetData(_level_id, "_spawncrate_F") or 0
			_spawncrate_F = _spawncrate_F - 1
			if _spawncrate_F > 0 then
				rand = _spawncrate_F
			end
		end
		return rand
	end,
	[103336] = function(self, rand)
		local _easy_money = RNGModifier:SafeGetData (_level_id, "_easy_money") or 0
		_easy_money = _easy_money - 1
		if _easy_money > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] or 0
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] + 1
			local _easy_money_step = _tmp_data[_level_id]["_easy_money_step"]
			local o_rand
			if _easy_money_step == 1 then
				o_rand = 103329
			elseif _easy_money_step == 2 then
				o_rand = 103330
			elseif _easy_money_step == 3 then
				o_rand = 103331
			elseif _easy_money_step == 4 then
				o_rand = 103332
			elseif _easy_money_step == 5 then
				o_rand = 103333
			elseif _easy_money_step == 6 then
				o_rand = 103334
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
