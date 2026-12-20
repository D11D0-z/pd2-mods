local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100026] = "_spawn",
	[100931] = "_garden_hoe",
	[102887] = "_bile",
	[101152] = "_valve",
	[101325] = "_manhole",
	[102111] = "_ammo_bag",
	[102249] = "_grenade_case",
	[101871] = "_doctor_bag",
	[101943] = "_ink_crate",
	[101958] = "_paper_crate_A",
	[101967] = "_paper_crate_B",
	[101968] = "_paper_crate_C",
	[101969] = "_paper_crate_D",
	[101970] = "_paper_crate_E",
	[100127] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["crowbar_street"] = _tmp_data[_level_id]["crowbar_street"] or 0
		_tmp_data[_level_id]["crowbar_street"] = _tmp_data[_level_id]["crowbar_street"] + 1
		if _tmp_data[_level_id]["crowbar_street"] == 1 then
			local _crowbar_A = RNGModifier:SafeGetData(_level_id, "_crowbar_A") or 0
			_crowbar_A = _crowbar_A - 1
			if _crowbar_A > 0 then
				rand = _crowbar_A
			end
		else
			local _crowbar_B = RNGModifier:SafeGetData(_level_id, "_crowbar_B") or 0
			_crowbar_B = _crowbar_B - 1
			local _crowbar_C = RNGModifier:SafeGetData(_level_id, "_crowbar_C") or 0
			_crowbar_C = _crowbar_C - 1
			if _crowbar_B > 0 then
				rand = _crowbar_B
			elseif _crowbar_C > 0 then
				rand = _crowbar_C
			end
		end
		return rand
	end
}
