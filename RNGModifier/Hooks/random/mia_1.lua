local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100126] = "_spawn",
	[106522] = "_barcode",
	[101242] = "_hatch",
	[106138] = "_bile_location",
	[100040] = "_meth_lab",
	[100526] = { flag = "_trunk_money", rand = 1 },
	[100914] = { flag = "_trunk_money", rand = 2 },
	[100871] = { flag = "_trunk_money", rand = 2 },
	[100867] = { flag = "_trunk_money", rand = 2 },
	[101721] = { flag = "_basement_loot", rand = 2 },
	[104508] = { flag = "_basement_loot", rand = 1 },
	[101547] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["random-gascan_positions"] = _tmp_data[_level_id]["random-gascan_positions"] or 0
		_tmp_data[_level_id]["random-gascan_positions"] = _tmp_data[_level_id]["random-gascan_positions"] + 1
		local gascan_index = _tmp_data[_level_id]["random-gascan_positions"]
		local gascan = "_gascan_" .. string.char(string.byte("A") - 1 + gascan_index)
		rand = self:PickValueFromList(rand, gascan)
		return rand
	end,
	[106391] = function(self, rand)
		local _easy_money = RNGModifier:SafeGetData (_level_id, "_easy_money") or 0
		_easy_money = _easy_money - 1
		if _easy_money > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] or 0
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] + 1
			local _easy_money_step = _tmp_data[_level_id]["_easy_money_step"]
			local o_rand
			if _easy_money_step == 1 then
				o_rand = 106433
			elseif _easy_money_step == 2 then
				o_rand = 106435
			elseif _easy_money_step == 3 then
				o_rand = 106431
			elseif _easy_money_step == 4 then
				o_rand = 106432
			elseif _easy_money_step == 5 then
				o_rand = 106449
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
	end,
	[106396] = function(self, rand)
		local _easy_money = RNGModifier:SafeGetData (_level_id, "_easy_money") or 0
		_easy_money = _easy_money - 1
		if _easy_money > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] or 0
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] + 1
			local _easy_money_step = _tmp_data[_level_id]["_easy_money_step"]
			local o_rand
			if _easy_money_step == 1 then
				o_rand = 106433
			elseif _easy_money_step == 2 then
				o_rand = 106435
			elseif _easy_money_step == 3 then
				o_rand = 106431
			elseif _easy_money_step == 4 then
				o_rand = 106432
			elseif _easy_money_step == 5 then
				o_rand = 106449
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
	end,
	[106397] = function(self, rand)
		local _easy_money = RNGModifier:SafeGetData (_level_id, "_easy_money") or 0
		_easy_money = _easy_money - 1
		if _easy_money > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] or 0
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] + 1
			local _easy_money_step = _tmp_data[_level_id]["_easy_money_step"]
			local o_rand
			if _easy_money_step == 1 then
				o_rand = 106433
			elseif _easy_money_step == 2 then
				o_rand = 106435
			elseif _easy_money_step == 3 then
				o_rand = 106431
			elseif _easy_money_step == 4 then
				o_rand = 106432
			elseif _easy_money_step == 5 then
				o_rand = 106449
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
	end,
	[106398] = function(self, rand)
		local _easy_money = RNGModifier:SafeGetData (_level_id, "_easy_money") or 0
		_easy_money = _easy_money - 1
		if _easy_money > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] or 0
			_tmp_data[_level_id]["_easy_money_step"] = _tmp_data[_level_id]["_easy_money_step"] + 1
			local _easy_money_step = _tmp_data[_level_id]["_easy_money_step"]
			local o_rand
			if _easy_money_step == 1 then
				o_rand = 106433
			elseif _easy_money_step == 2 then
				o_rand = 106435
			elseif _easy_money_step == 3 then
				o_rand = 106431
			elseif _easy_money_step == 4 then
				o_rand = 106432
			elseif _easy_money_step == 5 then
				o_rand = 106449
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
