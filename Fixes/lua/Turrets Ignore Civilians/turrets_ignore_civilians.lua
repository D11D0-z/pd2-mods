_G.TurretsIgnoreCivilians = _G.TurretsIgnoreCivilians or { in_sentry_detection = false }
local TIC = TurretsIgnoreCivilians

local function is_civilian_key(u_key, attention_info)
	local civilians = managers.enemy and managers.enemy.all_civilians and managers.enemy:all_civilians()
	if civilians and civilians[u_key] then
		return true
	end

	local unit = attention_info and attention_info.unit
	if unit and alive(unit) and managers.enemy and managers.enemy.is_civilian then
		return managers.enemy:is_civilian(unit) and true or false
	end

	return false
end

local function check_dominated(unit)
	local brain = unit.brain and unit:brain()

	if brain then

		if type(brain.surrendered) == "function" and brain:surrendered() then
			return true
		end

		if type(brain.is_hostage) == "function" and brain:is_hostage() then
			return true
		end
	end

	local anim = unit.anim_data and unit:anim_data()

	return anim and (anim.surrender or anim.hands_tied or anim.hands_back) and true or false
end

local function is_dominated(attention_info)
	local unit = attention_info and attention_info.unit

	if not unit or not alive(unit) then
		return false
	end

	local ok, dominated = pcall(check_dominated, unit)

	return ok and dominated or false
end

TIC.is_dominated = is_dominated

local function ignored(u_key, attention_info)
	return is_civilian_key(u_key, attention_info) or is_dominated(attention_info)
end

if RequiredScript == "lib/units/equipment/sentry_gun/sentrygunbrain" and FixesMerge.once(SentryGunBrain, "tic") then

	local function forget_ignored(brain)
		local detected = brain._detected_attention_objects

		if type(detected) ~= "table" or type(brain._destroy_detected_attention_object_data) ~= "function" then
			return
		end

		local drop

		for u_key, attention_info in pairs(detected) do
			if ignored(u_key, attention_info) then
				drop = drop or {}
				drop[#drop + 1] = attention_info
			end
		end

		if drop then
			for _, attention_info in ipairs(drop) do
				brain:_destroy_detected_attention_object_data(attention_info)
			end
		end
	end

	local original_upd_detection = SentryGunBrain._upd_detection

	local function finish(ok, ...)
		TIC.in_sentry_detection = false
		return FixesMerge.rethrow(ok, ...)
	end

	function SentryGunBrain:_upd_detection(t, ...)
		if self._next_detection_upd_t and t < self._next_detection_upd_t then
			return original_upd_detection(self, t, ...)
		end

		forget_ignored(self)

		TIC.in_sentry_detection = true
		return finish(pcall(original_upd_detection, self, t, ...))
	end
end

if RequiredScript == "lib/managers/group_ai_states/groupaistatebase" and FixesMerge.once(GroupAIStateBase, "tic") then

	local original_get_by_filter = GroupAIStateBase.get_AI_attention_objects_by_filter
	function GroupAIStateBase:get_AI_attention_objects_by_filter(...)
		local objects = original_get_by_filter(self, ...)

		if not TIC.in_sentry_detection or type(objects) ~= "table" then
			return objects
		end

		local filtered = {}
		for u_key, attention_info in pairs(objects) do
			if not ignored(u_key, attention_info) then
				filtered[u_key] = attention_info
			end
		end

		return filtered
	end
end
