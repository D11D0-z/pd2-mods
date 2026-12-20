local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[104539] = "_randServerRoom",
	[102508] = "_computer",
	[102748] = function(self, rand)
		local _loot = RNGModifier:SafeGetData(_level_id, "_loot") or 0
		_loot = _loot - 1
		if _loot <= 0 or _loot > 4 then

		else
			local _loot_list = {
				1
			}
			rand = _loot_list[_loot]
		end
		return rand
	end,
	[102749] = function(self, rand)
		local _loot = RNGModifier:SafeGetData(_level_id, "_loot") or 0
		_loot = _loot - 1
		if _loot <= 0 or _loot > 4 then

		else
			local _loot_list = {
				1
			}
			rand = _loot_list[_loot]
		end
		return rand
	end,
	[102750] = function(self, rand)
		local _loot = RNGModifier:SafeGetData(_level_id, "_loot") or 0
		_loot = _loot - 1
		if _loot <= 0 or _loot > 4 then

		else
			local _loot_list = {
				1
			}
			rand = _loot_list[_loot]
		end
		return rand
	end,
	[102751] = function(self, rand)
		local _loot = RNGModifier:SafeGetData(_level_id, "_loot") or 0
		_loot = _loot - 1
		if _loot <= 0 or _loot > 4 then

		else
			local _loot_list = {
				1
			}
			rand = _loot_list[_loot]
		end
		return rand
	end
}
