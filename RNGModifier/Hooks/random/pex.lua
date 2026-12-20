local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

function RNGModifier._random_level_fn(self, rand)
	if self._id == 100126 then
		rand = self:PickRandomFromList(rand, "_spawn")
	elseif self._id == 101297 then
		rand = self:PickRandomFromList(rand, "_pc")
	elseif self._id == 101800 then
		rand = self:PickRandomFromList(rand, "_it")
	elseif self._id == 100879 then
		rand = self:PickRandomFromList(rand, "_tag")
	elseif self._id == 103840 then
		rand = self:PickRandomFromList(rand, "_hide")
	elseif self._id == 100781 then
		rand = self:PickRandomFromList(rand, "_prisoner")
	elseif self._id == 100702 then
		rand = self:PickRandomFromList(rand, "_armory")
	elseif self._id == 102359 then
		rand = self:PickRandomFromList(rand, "_sm_suit")
	elseif self._id == 102370 then
		rand = self:PickRandomFromList(rand, "_parking")
	elseif self._id == 100912 then
		rand = self:PickRandomFromList(rand, "_ms_locker")
	elseif self._id == 100766 then
		rand = self:PickRandomFromList(rand, "_ml_locker")
	elseif self._id == 100905 then
		rand = self:PickRandomFromList(rand, "_ls_locker")
	end
	local _evidence = RNGModifier:SafeGetData(_level_id,"_evidence") or 0
	_evidence = _evidence - 1
	if _evidence > 0 then
		local _id_fix = self._id
		if _id_fix == 144416 then
			rand = 11
		elseif _id_fix == 143419 then
			rand = 10
		end
	end
	return rand
end
