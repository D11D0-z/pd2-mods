local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[103966] = "_doors",
	[105101] = "_pilot_time",
	[100203] = "_loot_time",
	[100026] = "_heli_pilot",
	[105098] = "_heli_loot",
	[105050] = function(self, rand)
		local _easy_gifts = RNGModifier:SafeGetData (_level_id, "_easy_gifts") or 0
		_easy_gifts = _easy_gifts - 1
		if _easy_gifts > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_gifts_step"] = _tmp_data[_level_id]["_easy_gifts_step"] or 0
			_tmp_data[_level_id]["_easy_gifts_step"] = _tmp_data[_level_id]["_easy_gifts_step"] + 1
			local _easy_gifts_step = _tmp_data[_level_id]["_easy_gifts_step"]
			local o_rand
			if _easy_gifts_step == 1 then
				o_rand = 102809
			elseif _easy_gifts_step == 2 then
				o_rand = 100481
			elseif _easy_gifts_step == 3 then
				o_rand = 100464
			elseif _easy_gifts_step == 4 then
				o_rand = 100486
			elseif _easy_gifts_step == 5 then
				o_rand = 102805
			elseif _easy_gifts_step == 6 then
				o_rand = 100465
			elseif _easy_gifts_step == 7 then
				o_rand = 100483
			elseif _easy_gifts_step == 8 then
				o_rand = 100484
			elseif _easy_gifts_step == 9 then
				o_rand = 100444
			elseif _easy_gifts_step == 10 then
				o_rand = 100469
			elseif _easy_gifts_step == 11 then
				o_rand = 100485
			elseif _easy_gifts_step == 12 then
				o_rand = 100460
			elseif _easy_gifts_step == 13 then
				o_rand = 102804
			elseif _easy_gifts_step == 14 then
				o_rand = 102806
			elseif _easy_gifts_step == 15 then
				o_rand = 100482
			elseif _easy_gifts_step == 16 then
				o_rand = 100459
			elseif _easy_gifts_step == 17 then
				o_rand = 100443
			elseif _easy_gifts_step == 18 then
				o_rand = 102803
			elseif _easy_gifts_step == 19 then
				o_rand = 100461
			elseif _easy_gifts_step == 20 then
				o_rand = 102807
			elseif _easy_gifts_step == 21 then
				o_rand = 100450
			elseif _easy_gifts_step == 22 then
				o_rand = 100756
			elseif _easy_gifts_step == 23 then
				o_rand = 100457
			elseif _easy_gifts_step == 24 then
				o_rand = 100759
			elseif _easy_gifts_step == 25 then
				o_rand = 100760
			elseif _easy_gifts_step == 26 then
				o_rand = 100758
			elseif _easy_gifts_step == 27 then
				o_rand = 102808
			elseif _easy_gifts_step == 28 then
				o_rand = 102419
			elseif _easy_gifts_step == 29 then
				o_rand = 100466
			elseif _easy_gifts_step == 30 then
				o_rand = 102420
			elseif _easy_gifts_step == 31 then
				o_rand = 100761
			elseif _easy_gifts_step == 32 then
				o_rand = 102797
			elseif _easy_gifts_step == 33 then
				o_rand = 100757
			elseif _easy_gifts_step == 34 then
				o_rand = 100478
			elseif _easy_gifts_step == 35 then
				o_rand = 100458
			elseif _easy_gifts_step == 36 then
				o_rand = 100463
			elseif _easy_gifts_step == 37 then
				o_rand = 102802
			elseif _easy_gifts_step == 38 then
				o_rand = 102798
			elseif _easy_gifts_step == 39 then
				o_rand = 102810
			elseif _easy_gifts_step == 40 then
				o_rand = 100472
			elseif _easy_gifts_step == 41 then
				o_rand = 100448
			elseif _easy_gifts_step == 42 then
				o_rand = 102425
			elseif _easy_gifts_step == 43 then
				o_rand = 100445
			elseif _easy_gifts_step == 44 then
				o_rand = 100468
			elseif _easy_gifts_step == 45 then
				o_rand = 100467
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
