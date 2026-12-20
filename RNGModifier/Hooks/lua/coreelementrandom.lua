local RNGModifier = rawget(_G, "RNGModifier")
if RNGModifier._hooks.ElementRandom then
	return
else
	RNGModifier._hooks.ElementRandom = true
end
local _tmp_data = {}
local _level_id = tostring(Global.game_settings.level_id)
RNGModifier._random_tmp = _tmp_data
RNGModifier._random_level = _level_id
RNGModifier._random_ids = nil
RNGModifier._random_level_fn = nil
local _random_file = RNGModifier._path .. "Hooks/random/" .. _level_id .. ".lua"
local _random_probe = io.open(_random_file, "r")
if _random_probe then
	_random_probe:close()
	dofile(_random_file)
end
local _random_ids = RNGModifier._random_ids
local _random_level_fn = RNGModifier._random_level_fn
core:module("CoreElementRandom")

function ElementRandom:PickRandomFromList(r, na)
	local pr = RNGModifier:SafeGetData(_level_id, na) or 0
	pr = pr - 1
	if pr > 0 then
		return pr
	end
	return r
end

function ElementRandom:PickValueFromList(r, na)
	local _var = RNGModifier:SafeGetData(_level_id, na) or 0
	_var = _var - 1
	if _var > 0 then
		local rnd = table.index_of(self._unused_randoms, _var)
		if rnd > 0 then
			return rnd
		end
	end
	return r
end

function ElementRandom:_get_random_elements()
	local rand = math.random(#self._unused_randoms)
	if Global.game_settings then
		local _randomchange = RNGModifier:SafeGetData("all_of_all", "_randomchange") or 0
		_randomchange = _randomchange - 1
		if _randomchange > 0 then
			if _randomchange == 1 then
				rand = 1
			elseif _randomchange == 2 then
				rand = #self._unused_randoms
			elseif _randomchange == 3 then
				rand = math.round((#self._unused_randoms)/2)+1
			elseif _randomchange == 4 then
				_tmp_data.all_of_all = _tmp_data.all_of_all or {}
				_tmp_data.all_of_all._randomchange = _tmp_data.all_of_all._randomchange or 0
				_tmp_data.all_of_all._randomchange = _tmp_data.all_of_all._randomchange + 1
				rand = (_tmp_data.all_of_all._randomchange)%(#self._unused_randoms) + 1
			end
		elseif _random_level_fn then
			rand = _random_level_fn(self, rand)
		elseif _random_ids then
			local entry = _random_ids[self._id]
			local kind = type(entry)
			if kind == "string" then
				rand = self:PickRandomFromList(rand, entry)
			elseif kind == "function" then
				rand = entry(self, rand)
			elseif kind == "table" then
				if entry.flag then
					if (RNGModifier:SafeGetData(_level_id, entry.flag) or 0) > 1 then
						rand = entry.rand
					end
				else
					rand = entry[RNGModifier:SafeGetData(_level_id, entry.key) or 1] or rand
				end
			end
		end
	end
	return table.remove(self._unused_randoms, rand)
end
