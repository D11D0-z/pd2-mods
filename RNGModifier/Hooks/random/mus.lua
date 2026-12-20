local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

function RNGModifier._random_level_fn(self, rand)
	local _chamber_controller = RNGModifier:SafeGetData(_level_id, "_chamber_controller") or 0
	_chamber_controller = _chamber_controller - 1
	if _chamber_controller > 0 then
		local _id_fix = self._id - 33575
		if _id_fix == 100001 then
			rand = 3
		elseif _id_fix == 100059 or _id_fix == 100081 or _id_fix == 100097 or _id_fix == 100111 or _id_fix == 100127 or _id_fix == 100143 or _id_fix == 100159 then
			rand = 1
		end
	end
	if self._id == 101437 then
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["pick_boxes"] = _tmp_data[_level_id]["pick_boxes"] or 0
		_tmp_data[_level_id]["pick_boxes"] = _tmp_data[_level_id]["pick_boxes"] + 1
		if _tmp_data[_level_id]["pick_boxes"] == 1 then
			local _spawnboxes_A = RNGModifier:SafeGetData(_level_id, "_spawnboxes_A") or 0
			_spawnboxes_A = _spawnboxes_A - 1
			if _spawnboxes_A > 0 then
				rand = 6
			end
		else
			local _spawnboxes_B = RNGModifier:SafeGetData(_level_id, "_spawnboxes_B") or 0
			_spawnboxes_B = _spawnboxes_B - 1
			local _spawnboxes_C = RNGModifier:SafeGetData(_level_id, "_spawnboxes_C") or 0
			_spawnboxes_C = _spawnboxes_C - 1
			local _spawnboxes_D = RNGModifier:SafeGetData(_level_id, "_spawnboxes_D") or 0
			_spawnboxes_D = _spawnboxes_D - 1
			local _spawnboxes_E = RNGModifier:SafeGetData(_level_id, "_spawnboxes_E") or 0
			_spawnboxes_E = _spawnboxes_E - 1
			if _spawnboxes_B > 0 then
				rand = _spawnboxes_B
			elseif _spawnboxes_C > 0 then
				rand = _spawnboxes_C
			elseif _spawnboxes_D > 0 then
				rand = _spawnboxes_D
			elseif _spawnboxes_E > 0 then
				rand = _spawnboxes_E
			end
		end
	elseif self._id == 100756 then
		rand = self:PickRandomFromList(rand, "_security")
	elseif self._id == 101445 then
		rand = self:PickRandomFromList(rand, "_box_at_end")
	elseif self._id == 101446 then
		rand = self:PickRandomFromList(rand, "_box_at_courtyard")
	elseif self._id == 101448 then
		rand = self:PickRandomFromList(rand, "_box_at_exhibit")
	elseif self._id == 100609 then
		rand = self:PickRandomFromList(rand, "_box_at_left_side")
	elseif self._id == 101689 then
		rand = self:PickRandomFromList(rand, "_box_in_room_right")
	elseif self._id == 102432 then
		rand = self:PickRandomFromList(rand, "_heli_arrival")
	elseif self._id == 101271 then
		local _guard = RNGModifier:SafeGetData(_level_id, "_guard") or 0
		_guard = _guard - 1
		if _guard > 0 then
			local ids_for_1 = {[101271] = 2}
			rand = ids_for_1[self._id] or rand
		end
	end
	return rand
end
