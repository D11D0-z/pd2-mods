local HEARD_AGGRESSION_COUNTS = false

local DEBUG = false
local DEBUG_MAX_LINES = 400

local PGA = rawget(_G, "PerGuardArrest")
if not PGA then
	PGA = {
		stack = {},
		write_stack = {},
		depth = 0,
		state = setmetatable({}, { __mode = "k" }),
		is_wrapper = setmetatable({}, { __mode = "k" }),
	}
	rawset(_G, "PerGuardArrest", PGA)
end
PGA.write_stack = PGA.write_stack or {}

local FIELDS = {
	arrest_timeout = { default = -100, outside_write = "global", outside_read = "global" },
	assault_t = { default = nil, outside_write = "untargeted", outside_read = "latest" },
}

local function current_cop()
	local d = PGA.depth
	return d > 0 and PGA.stack[d] or nil
end

local function current_writer()
	local d = PGA.depth
	return d > 0 and PGA.write_stack[d] or nil
end

local debug_lines = 0
local function dlog(fmt, ...)
	if DEBUG and debug_lines < DEBUG_MAX_LINES then
		debug_lines = debug_lines + 1
		log(string.format("[Per-Guard Arrest Cooldown] " .. fmt, ...))
	end
end
PGA.dlog = dlog

local function field_state(record, k)
	local st = PGA.state[record]
	return st and st[k]
end

local record_mt = {
	__index = function(record, k)
		local spec = FIELDS[k]
		if not spec then
			return nil
		end
		local fs = field_state(record, k)
		if not fs then
			return spec.default
		end
		local cop = current_cop()
		if cop then
			local v = fs.per_cop[cop]
			if v ~= nil then
				return v
			end
			return fs.global
		end
		if spec.outside_read == "latest" then
			return fs.latest
		end
		return fs.global
	end,

	__newindex = function(record, k, v)
		local spec = FIELDS[k]
		local fs = spec and field_state(record, k)
		if not fs then
			rawset(record, k, v)
			return
		end
		fs.latest = v
		local writer = current_writer()
		if writer then
			fs.per_cop[writer] = v
			dlog("%s = %s for guard %s", k, tostring(v), tostring(writer))
			return
		end

		local cop = current_cop()
		if cop then

			local arrested_by = rawget(record, "being_arrested")
			if arrested_by and arrested_by[cop] then
				fs.per_cop[cop] = v
				dlog("%s = %s for guard %s (heard it while arresting)", k, tostring(v), tostring(cop))
			else
				dlog("%s = %s heard by guard %s: ignored", k, tostring(v), tostring(cop))
			end
		elseif spec.outside_write == "global" then
			fs.global = v
			fs.per_cop = {}
			dlog("%s = %s for every guard", k, tostring(v))
		end
	end,
}

function PGA.forget(cop_key)
	if cop_key == nil then
		return
	end
	for _, st in pairs(PGA.state) do
		for _, fs in pairs(st) do
			fs.per_cop[cop_key] = nil
		end
	end
end

function PGA.adopt(record)
	if type(record) ~= "table" or PGA.state[record] then
		return
	end
	if getmetatable(record) ~= nil then
		log("[Per-Guard Arrest Cooldown] a criminal record already has a metatable; leaving it alone")
		return
	end
	local st = {}
	for k, spec in pairs(FIELDS) do
		local value = rawget(record, k)
		if value == nil then
			value = spec.default
		end
		st[k] = { global = value, latest = value, per_cop = {} }
		rawset(record, k, nil)
	end
	PGA.state[record] = st
	setmetatable(record, record_mt)
end

local function pop(d, ok, ...)
	PGA.stack[d] = nil
	PGA.write_stack[d] = nil
	PGA.depth = d - 1
	return FixesMerge.rethrow(ok, ...)
end

local function pop_forget(key, d, ok, ...)
	PGA.forget(key)
	return pop(d, ok, ...)
end

local function with_cop(fn, mode)
	return function(data, ...)
		local key = type(data) == "table" and data.key
		if not key then
			return fn(data, ...)
		end
		local d = PGA.depth + 1
		PGA.depth = d
		PGA.stack[d] = key
		PGA.write_stack[d] = mode ~= "heard" and key or false

		if mode == "dying" then
			return pop_forget(key, d, pcall(fn, data, ...))
		end
		return pop(d, pcall(fn, data, ...))
	end
end

local function as_global(fn)
	return function(...)
		local d = PGA.depth + 1
		PGA.depth = d
		PGA.stack[d] = false
		PGA.write_stack[d] = false
		return pop(d, pcall(fn, ...))
	end
end

local function wrap(class, name, mode, wrapper)
	local fn = type(class) == "table" and rawget(class, name)
	if type(fn) ~= "function" or PGA.is_wrapper[fn] then
		return
	end
	local w = (wrapper or with_cop)(fn, mode)
	PGA.is_wrapper[w] = true
	class[name] = w
end

local function wrap_logic(class)
	if type(class) ~= "table" then
		return
	end
	wrap(class, "_chk_reaction_to_attention_object")
	wrap(class, "_verify_arrest_targets")
	wrap(class, "_upd_enemy_detection")
	wrap(class, "damage_clbk")
	wrap(class, "death_clbk", "dying")

	wrap(class, "on_alert", not HEARD_AGGRESSION_COUNTS and "heard" or nil)
end

local LOGICS = {
	["lib/units/enemies/cop/logics/coplogicidle"] = "CopLogicIdle",
	["lib/units/enemies/cop/logics/coplogicarrest"] = "CopLogicArrest",
	["lib/units/enemies/cop/logics/coplogicsniper"] = "CopLogicSniper",
	["lib/units/enemies/cop/logics/coplogicattack"] = "CopLogicAttack",
	["lib/units/enemies/cop/logics/coplogictravel"] = "CopLogicTravel",
	["lib/units/enemies/cop/logics/coplogicguard"] = "CopLogicGuard",
	["lib/units/enemies/cop/logics/coplogicintimidated"] = "CopLogicIntimidated",
	["lib/units/enemies/cop/logics/coplogicflee"] = "CopLogicFlee",
	["lib/units/enemies/cop/logics/coplogicinactive"] = "CopLogicInactive",
	["lib/units/enemies/cop/logics/coplogictrade"] = "CopLogicTrade",
}

local script = RequiredScript

if script == "lib/managers/group_ai_states/groupaistatebase" and GroupAIStateBase then
	if FixesMerge.once(GroupAIStateBase, "pga") then
		Hooks:PostHook(GroupAIStateBase, "register_criminal", "PerGuardArrest_register_criminal", function(self, unit)
			local record = alive(unit) and self._criminals and self._criminals[unit:key()]
			if record then
				PGA.adopt(record)
			end
		end)

		wrap(GroupAIStateBase, "on_criminal_neutralized", nil, as_global)
	end
elseif script == "lib/managers/enemymanager" and EnemyManager then
	if FixesMerge.once(EnemyManager, "pga") then
		Hooks:PostHook(EnemyManager, "on_enemy_died", "PerGuardArrest_on_enemy_died", function(self, dead_unit)
			if alive(dead_unit) then
				PGA.forget(dead_unit:key())
			end
		end)
	end
elseif LOGICS[script] then
	wrap_logic(rawget(_G, LOGICS[script]))
end
