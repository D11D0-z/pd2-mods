local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[105496] = "_vault_gate",
	[106428] = "_manager",
	[105760] = "_camera_room",
	[105575] = "_server_room",
	[106497] = "_keycard",
	[105709] = "_ammo_bag",
	[105763] = "_body_bag",
	[105725] = "_grenade_case",
	[105724] = "_doctor_bag",
	[101415] = "_hack_pc",
	[106985] = "_titan_safe",
	[100053] = function(self, rand)
		_tmp_data["red2"] = _tmp_data["red2"] or {}
		_tmp_data["red2"]["_power_boxes"] = _tmp_data["red2"]["_power_boxes"] or 0
		_tmp_data["red2"]["_power_boxes"] = _tmp_data["red2"]["_power_boxes"] + 1
		local _power_boxes = _tmp_data["red2"]["_power_boxes"]
		local _eID = {}
		for _, _name in pairs({"_power_boxes_A", "_power_boxes_B"}) do
			local _var = RNGModifier:SafeGetData("red2", _name) or 0
			if _var > 1 then
				table.insert(_eID, (RNGModifier:SafeGetData("red2", _name) - 1))
			end
		end
		_power_boxes = _eID[_power_boxes]
		if type(_power_boxes) == 'number' and _power_boxes > 0 then
			_power_boxes = table.index_of(self._unused_randoms, _power_boxes)
			if _power_boxes > 0 then
				rand = _power_boxes
			end
		end
		return rand
	end
}
