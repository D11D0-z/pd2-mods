local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100825] = "_pick_rand_escape_vehicle",
	[102772] = "_random_phone_location",
	[100331] = "_laptop_location",
	[100326] = "_usb_boss",
	[102517] = "_coke",
	[102725] = "_coke_mic",
	[102049] = "_button",
	[101390] = "_ammo_bag",
	[101393] = "_body_bag",
	[101392] = "_grenade_case",
	[101391] = "_doctor_bag",
	[100796] = function(self, rand)
		local _gas = RNGModifier:SafeGetData(_level_id, "_gas") or 0
		_gas = _gas - 1
		if _gas > 0 then
			rand = 3
		end
		return rand
	end,
	[102406] = { flag = "_camera", rand = 3 },
	[102891] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["select_two_money_bundles"] = _tmp_data[_level_id]["select_two_money_bundles"] or 0
		_tmp_data[_level_id]["select_two_money_bundles"] = _tmp_data[_level_id]["select_two_money_bundles"] + 1
		if _tmp_data[_level_id]["select_two_money_bundles"] == 1 then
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
	end
}
