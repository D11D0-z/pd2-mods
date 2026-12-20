local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101384] = "_call_blackhawk",
	[100950] = "_loot",
	[100944] = "_loot",
	[100946] = "_loot",
	[100941] = "_loot",
	[100949] = "_loot",
	[100947] = "_loot",
	[100943] = "_loot",
	[100942] = "_loot",
	[100945] = "_loot",
	[102821] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["random_paintings"] = _tmp_data[_level_id]["random_paintings"] or 0
		_tmp_data[_level_id]["random_paintings"] = _tmp_data[_level_id]["random_paintings"] + 1
		if _tmp_data[_level_id]["random_paintings"] == 1 then
			local _painting_A = RNGModifier:SafeGetData(_level_id, "_painting_A") or 0
			_painting_A = _painting_A - 1
			if _painting_A > 0 then
				rand = _painting_A
			end
		else
			local _painting_B = RNGModifier:SafeGetData(_level_id, "_painting_B") or 0
			_painting_B = _painting_B - 1
			if _painting_B > 0 then
				rand = _painting_B
			end
		end
		return rand
	end,
	[104031] = "_paintingDW",
	[103199] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["random_moneystacks"] = _tmp_data[_level_id]["random_moneystacks"] or 0
		_tmp_data[_level_id]["random_moneystacks"] = _tmp_data[_level_id]["random_moneystacks"] + 1
		if _tmp_data[_level_id]["random_moneystacks"] == 1 then
			local _money_A = RNGModifier:SafeGetData(_level_id, "_money_A") or 0
			_money_A = _money_A - 1
			if _money_A > 0 then
				rand = _money_A
			end
		else
			local _money_B = RNGModifier:SafeGetData(_level_id, "_money_B") or 0
			_money_B = _money_B - 1
			if _money_B > 0 then
				rand = _money_B
			end
		end
		return rand
	end,
	[100849] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["random_cocaine"] = _tmp_data[_level_id]["random_cocaine"] or 0
		_tmp_data[_level_id]["random_cocaine"] = _tmp_data[_level_id]["random_cocaine"] + 1
		if _tmp_data[_level_id]["random_cocaine"] == 1 then
			local _cocaine_A = RNGModifier:SafeGetData(_level_id, "_cocaine_A") or 0
			_cocaine_A = _cocaine_A - 1
			if _cocaine_A > 0 then
				rand = _cocaine_A
			end
		else
			local _cocaine_B = RNGModifier:SafeGetData(_level_id, "_cocaine_B") or 0
			_cocaine_B = _cocaine_B - 1
			if _cocaine_B > 0 then
				rand = _cocaine_B
			end
		end
		return rand
	end,
	[100896] = "_server",
	[101070] = "_gate",
	[100126] = "_spawn",
	[100875] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["random_weapon_crates"] = _tmp_data[_level_id]["random_weapon_crates"] or 0
		_tmp_data[_level_id]["random_weapon_crates"] = _tmp_data[_level_id]["random_weapon_crates"] + 1
		if _tmp_data[_level_id]["random_weapon_crates"] == 1 then
			local _weapon_A = RNGModifier:SafeGetData(_level_id, "_weapon_A") or 0
			_weapon_A = _weapon_A - 1
			if _weapon_A > 0 then
				rand = _weapon_A
			end
		else
			local _weapon_B = RNGModifier:SafeGetData(_level_id, "_weapon_B") or 0
			_weapon_B = _weapon_B - 1
			if _weapon_B > 0 then
				rand = _weapon_B
			end
		end
		return rand
	end,
	[104030] = "_weaponDW",
	[102358] = function(self, rand)
		local _money_container = RNGModifier:SafeGetData (_level_id, "_money_container") or 0
		_money_container = _money_container - 1
		if _money_container > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_money_container_step"] = _tmp_data[_level_id]["_money_container_step"] or 0
			_tmp_data[_level_id]["_money_container_step"] = _tmp_data[_level_id]["_money_container_step"] + 1
			local _money_container_step = _tmp_data[_level_id]["_money_container_step"]
			local o_rand
			if _money_container_step == 1 then
				o_rand = 102361
			elseif _money_container_step == 2 then
				o_rand = 102362
			elseif _money_container_step == 3 then
				o_rand = 101422
			elseif _money_container_step == 4 then
				o_rand = 102673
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
