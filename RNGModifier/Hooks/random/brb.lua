local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100619] = "_Pick_Escape",
	[100320] = "_pick_prevault_entry",
	[100162] = "_pick_where_winch_spawns",
	[100592] = "_vault_door_equipment",
	[100173] = "_saw_door",
	[100015] = "_keycard",
	[101952] = "_spawn",
	[101954] = function(self, rand)
		local _laptop = RNGModifier:SafeGetData (_level_id, "_laptop") or 0
		_laptop = _laptop - 1
		if _laptop > 0 then
			_tmp_data[_level_id] = _tmp_data[_level_id] or {}
			_tmp_data[_level_id]["_laptop_step"] = _tmp_data[_level_id]["_laptop_step"] or 0
			_tmp_data[_level_id]["_laptop_step"] = _tmp_data[_level_id]["_laptop_step"] + 1
			local _laptop_step = _tmp_data[_level_id]["_laptop_step"]
			local o_rand
			if _laptop_step == 1 then
				o_rand = 101759
			elseif _laptop_step == 2 then
				o_rand = 101760
			elseif _laptop_step == 3 then
				o_rand = 101772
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
