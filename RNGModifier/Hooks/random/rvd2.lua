local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100442] = "_hack",
	[100581] = "_vehicle",
	[101114] = "_gensec",
	[101115] = function(self, rand)
		local _vault = RNGModifier:SafeGetData(_level_id, "_vault") or 0
		_vault = _vault - 1
		if _vault > 0 then
			if _vault == 1 then
				rand = 4
			elseif _vault == 2 then
				rand = 1
			elseif _vault == 3 then
				rand = 2
			elseif _vault == 4 then
				rand = 3
			end
		end
		return rand
	end
}
