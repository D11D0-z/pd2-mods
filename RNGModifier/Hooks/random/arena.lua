local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101971] = "_ammo_bag",
	[101974] = "_body_bag",
	[101977] = "_grenade_case",
	[101980] = "_doctor_bag",
	[103685] = "_vent",
	[103714] = function(self, rand)
		local _easy_c4 = RNGModifier:SafeGetData(_level_id, "_easy_c4") or 0
		_easy_c4 = _easy_c4 - 1
		if _easy_c4 > 0 then
			rand = 1
		end

		return rand
	end,
	[101311] = function(self, rand)
		local _select_security_room = RNGModifier:SafeGetData(_level_id, "_select_security_room") or 0
		_select_security_room = _select_security_room - 1
		if _select_security_room <= 0 then
		elseif _select_security_room == 1 then
			rand = math.random(2,4)
		else
			rand = _select_security_room - 1
		end
		return rand
	end
}
