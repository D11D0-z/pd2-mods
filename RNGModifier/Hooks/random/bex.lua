local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

function RNGModifier._random_level_fn(self, rand)
	local _code = RNGModifier:SafeGetData(_level_id, "_code") or 0
	_code = _code - 1
	if _code > 0 then
		local _id_fix = self._id
		if _id_fix == 137302 then
			rand = 1
		elseif _id_fix == 137343 or _id_fix == 137344 or _id_fix == 137345 or _id_fix == 139102 or _id_fix == 139143 or _id_fix == 139144 or _id_fix == 139145 then
			rand = 1
		end
	end
	local _computer1 = RNGModifier:SafeGetData(_level_id, "_computer1") or 0
	_computer1 = _computer1 - 1
	if _computer1 == 1 then
		local _id_fix = self._id
		if _id_fix == 101314 then
			rand = 1
		elseif _id_fix == 101315 or _id_fix == 101316 or _id_fix == 101317 or _id_fix == 101318 or _id_fix == 101319 or _id_fix == 101320 or _id_fix == 101321 or _id_fix == 101322 or _id_fix == 101323 or _id_fix == 101324 or _id_fix == 101325 or _id_fix == 101326 then
			rand = 1
		end
	else
		local _id_fix = self._id
		if _id_fix == 101314 then
			rand = 13
		elseif _id_fix == 101315 or _id_fix == 101316 or _id_fix == 101317 or _id_fix == 101318 or _id_fix == 101319 or _id_fix == 101320 or _id_fix == 101321 or _id_fix == 101322 or _id_fix == 101323 or _id_fix == 101324 or _id_fix == 101325 or _id_fix == 101326 then
			rand = 13
		end
	end
	if self._id == 100126 then
		rand = self:PickRandomFromList(rand, "_spawn")
	elseif self._id == 100317 then
		rand = self:PickRandomFromList(rand, "_blue")
	elseif self._id == 100962 then
		rand = self:PickRandomFromList(rand, "_green")
	elseif self._id == 100963 then
		rand = self:PickRandomFromList(rand, "_red")
	elseif self._id == 100964 then
		rand = self:PickRandomFromList(rand, "_yellow")
	elseif self._id == 103650 or self._id == 103648 then
		rand = self:PickRandomFromList(rand, "_tape")
	elseif self._id == 101911 then
		rand = self:PickRandomFromList(rand, "_safe")
	elseif self._id == 103578 then
		rand = self:PickRandomFromList(rand, "_safe1")
	elseif self._id == 103579 then
		rand = self:PickRandomFromList(rand, "_safe2")
	elseif self._id == 101754 then
		rand = self:PickRandomFromList(rand, "_manager")
	elseif self._id == 101091 then
		rand = self:PickRandomFromList(rand, "_manual")
	elseif self._id == 100697 then
		rand = self:PickRandomFromList(rand, "_security")
	elseif self._id == 101757 then
		rand = self:PickRandomFromList(rand, "_server")
	elseif self._id == 102296 then
		rand = self:PickRandomFromList(rand, "_it")
	end
	if self._id == 100308 then
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["randomize_colours"] = _tmp_data[_level_id]["randomize_colours"] or 0
		_tmp_data[_level_id]["randomize_colours"] = _tmp_data[_level_id]["randomize_colours"] + 1
		if _tmp_data[_level_id]["randomize_colours"] == 1 then
			local _color_A = RNGModifier:SafeGetData(_level_id, "_color_A") or 0
			_color_A = _color_A - 1
			if _color_A > 0 then
				rand = _color_A
			end
		else
			local _color_B = RNGModifier:SafeGetData(_level_id, "_color_B") or 0
			_color_B = _color_B - 1
			if _color_B > 0 then
				rand = _color_B
			end
		end
	end
	return rand
end
