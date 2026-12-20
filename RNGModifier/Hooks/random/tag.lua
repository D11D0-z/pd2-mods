local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

function RNGModifier._random_level_fn(self, rand)
	local _tag_board = RNGModifier:SafeGetData(_level_id, "_tag_board") or 0
	_tag_board = _tag_board - 1
	if _tag_board > 0 then
		local _id_fix = self._id
		if _id_fix == 140671 then
			rand = 2
		elseif _id_fix == 140071 then
			rand = 3
		elseif _id_fix == 140271 then
			rand = 3
		elseif _id_fix == 140871 then
			rand = 3
		end
	end
	local _tag_office = RNGModifier:SafeGetData(_level_id, "_tag_office") or 0
	_tag_office = _tag_office - 1
	if _tag_office > 0 then
		local _id_fix = self._id
		if _id_fix == 134652 then
			rand = 1
		elseif _id_fix == 135552 then
			rand = 1
		end
	end
	if self._id == 100123 then
		rand = self:PickRandomFromList(rand, "_randomize_office")
	elseif self._id == 100829 then
		rand = self:PickRandomFromList(rand, "_pad_code")
	elseif self._id == 101410 then
		rand = self:PickRandomFromList(rand, "_lure")
	elseif self._id == 100968 then
		rand = self:PickRandomFromList(rand, "_whiteboard")
	elseif self._id == 100126 then
		rand = self:PickRandomFromList(rand, "_spawn")
	elseif self._id == 100844 then
		rand = self:PickRandomFromList(rand, "_security_left")
	elseif self._id == 100621 then
		rand = self:PickRandomFromList(rand, "_security_right")
	elseif self._id == 100359 then
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["start_randomization_boxes"] = _tmp_data[_level_id]["start_randomization_boxes"] or 0
		_tmp_data[_level_id]["start_randomization_boxes"] = _tmp_data[_level_id]["start_randomization_boxes"] + 1
		if _tmp_data[_level_id]["start_randomization_boxes"] == 1 then
			local _boxes_A = RNGModifier:SafeGetData(_level_id, "_boxes_A") or 0
			_boxes_A = _boxes_A - 1
			if _boxes_A > 0 then
				rand = _boxes_A
			end
		else
			local _boxes_B = RNGModifier:SafeGetData(_level_id, "_boxes_B") or 0
			_boxes_B = _boxes_B - 1
			local _boxes_C = RNGModifier:SafeGetData(_level_id, "_boxes_C") or 0
			_boxes_C = _boxes_C - 1
			if _boxes_B > 0 then
				rand = _boxes_B
			elseif _boxes_C > 0 then
				rand = _boxes_C
			end
		end
	elseif self._id == 100991 then
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["start_randomization_boxes001"] = _tmp_data[_level_id]["start_randomization_boxes001"] or 0
		_tmp_data[_level_id]["start_randomization_boxes001"] = _tmp_data[_level_id]["start_randomization_boxes001"] + 1
		if _tmp_data[_level_id]["start_randomization_boxes001"] == 1 then
			local _boxes1_A = RNGModifier:SafeGetData(_level_id, "_boxes1_A") or 0
			_boxes1_A = _boxes1_A - 1
			if _boxes1_A > 0 then
				rand = _boxes1_A
			end
		else
			local _boxes1_B = RNGModifier:SafeGetData(_level_id, "_boxes1_B") or 0
			_boxes1_B = _boxes1_B - 1
			local _boxes1_C = RNGModifier:SafeGetData(_level_id, "_boxes1_C") or 0
			_boxes1_C = _boxes1_C - 1
			if _boxes1_B > 0 then
				rand = _boxes1_B
			elseif _boxes1_C > 0 then
				rand = _boxes1_C
			end
		end
	end
	return rand
end
