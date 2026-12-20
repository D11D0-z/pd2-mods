local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[102026] = "_roof_boxes",
	[103696] = "_building_boxes",
	[100055] = "_spawn",
	[101786] = "_limo",
	[103130] = "_ammo_bag",
	[103132] = "_grenade_case",
	[103128] = "_doctor_bag",
	[101586] = "_timer",
	[101647] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["random_crowbar"] = _tmp_data[_level_id]["random_crowbar"] or 0
		_tmp_data[_level_id]["random_crowbar"] = _tmp_data[_level_id]["random_crowbar"] + 1
		if _tmp_data[_level_id]["random_crowbar"] == 1 then
			local _crowbar_A = RNGModifier:SafeGetData(_level_id, "_crowbar_A") or 0
			_crowbar_A = _crowbar_A - 1
			if _crowbar_A > 0 then
				rand = _crowbar_A
			end
		else
			local _crowbar_B = RNGModifier:SafeGetData(_level_id, "_crowbar_B") or 0
			_crowbar_B = _crowbar_B - 1
			if _crowbar_B > 0 then
				rand = _crowbar_B
			end
		end
		return rand
	end
}
