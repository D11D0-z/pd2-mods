local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101572] = "_pick_1",
	[102251] = "_pick_1",
	[102261] = "_pick_1",
	[104132] = "_van",
	[101882] = "_chavez",
	[102715] = "_door",
	[102307] = "_ammo_bag",
	[102202] = "_grenade_case",
	[102767] = "_doctor_bag",
	[100900] = "_basement_ambush_2",
	[104741] = "_toothbrush",
	[103090] = function(self, rand)
		local _easy_loot = RNGModifier:SafeGetData (_level_id, "_easy_loot") or 0
		_easy_loot = _easy_loot - 1
		if _easy_loot > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_loot_step"] = _tmp_data[_level_id]["_easy_loot_step"] or 0
			_tmp_data[_level_id]["_easy_loot_step"] = _tmp_data[_level_id]["_easy_loot_step"] + 1
			local _easy_loot_step = _tmp_data[_level_id]["_easy_loot_step"]
			local o_rand
			if _easy_loot_step == 1 then
				o_rand = 103715
			elseif _easy_loot_step == 2 then
				o_rand = 103726
			elseif _easy_loot_step == 3 then
				o_rand = 103728
			elseif _easy_loot_step == 4 then
				o_rand = 103714
			elseif _easy_loot_step == 5 then
				o_rand = 103093
			elseif _easy_loot_step == 6 then
				o_rand = 103091
			elseif _easy_loot_step == 7 then
				o_rand = 103708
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
