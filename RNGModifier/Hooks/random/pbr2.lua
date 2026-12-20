local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[102072] = "_ammo_bag",
	[102073] = "_grenade_case",
	[102071] = "_doctor_bag",
	[101157] = "_sewer",
	[100060] = "_ladder_gas",
	[102086] = "_ladder_car",
	[102087] = "_ladder_wh",
	[101183] = "_cpt",
	[103247] = function(self, rand)
		local _easy_rings = RNGModifier:SafeGetData (_level_id, "_easy_rings") or 0
		_easy_rings = _easy_rings - 1
		if _easy_rings > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_easy_rings_step"] = _tmp_data[_level_id]["_easy_rings_step"] or 0
			_tmp_data[_level_id]["_easy_rings_step"] = _tmp_data[_level_id]["_easy_rings_step"] + 1
			local _easy_rings_step = _tmp_data[_level_id]["_easy_rings_step"]
			local o_rand
			if _easy_rings_step == 1 then
				o_rand = 103311
			elseif _easy_rings_step == 2 then
				o_rand = 103314
			elseif _easy_rings_step == 3 then
				o_rand = 103317
			elseif _easy_rings_step == 4 then
				o_rand = 103320
			elseif _easy_rings_step == 5 then
				o_rand = 103323
			elseif _easy_rings_step == 6 then
				o_rand = 103326
			elseif _easy_rings_step == 7 then
				o_rand = 103332
			elseif _easy_rings_step == 8 then
				o_rand = 103335
			elseif _easy_rings_step == 9 then
				o_rand = 103338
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
