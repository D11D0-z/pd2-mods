local GIVE_UP_MISSION_T = 5
local GIVE_UP_REAL_T = 8

if not IngameWaitingForPlayersState or IngameWaitingForPlayersState._black_cat_start_fix then
	return
end

IngameWaitingForPlayersState._black_cat_start_fix = true

local F = rawget(_G, "BlackCatStartFix") or {}
rawset(_G, "BlackCatStartFix", F)
F.executed = F.executed or {}
F.present = F.present or {}

local unpack = unpack or table.unpack

local function log_line(text)
	if log then
		log("[Black Cat Start Fix] " .. tostring(text))
	end
end

local function dependencies()
	local level = FixesMerge.level_id()
	local listed = F.DEPENDENCIES and F.DEPENDENCIES[level]
	local deps

	for id, name in pairs(listed or {}) do
		if F.present[id] then
			deps = deps or {}
			deps[id] = name
		end
	end

	return deps
end

local function all_done(deps)
	for id in pairs(deps) do
		if not F.executed[id] then
			return false
		end
	end

	return true
end

local function missing_text(deps)
	local list = {}

	for id, name in pairs(deps) do
		if not F.executed[id] then
			list[#list + 1] = string.format("%s [%d]", name, id)
		end
	end

	table.sort(list)

	return table.concat(list, ", ")
end

local function mission_clock()
	local scripts = managers.mission and managers.mission.scripts and managers.mission:scripts()

	for _, script in pairs(scripts or {}) do
		local t = type(script) == "table" and rawget(script, "_t")

		if t then
			return t
		end
	end

	return 0
end

local function pack(...)
	return { n = select("#", ...), ... }
end

local function start_deferring(state, start_original, ...)
	local deferred = {}
	local replaced = {}

	local function defer(manager, method, name, only_type)
		local fn = manager and manager[method]

		if type(fn) ~= "function" then
			return
		end

		replaced[#replaced + 1] = { manager = manager, method = method, own = rawget(manager, method) }
		manager[method] = function(self, ...)
			if only_type and (...) ~= only_type then
				return fn(self, ...)
			end

			deferred[#deferred + 1] = { name = name, fn = fn, self = self, args = pack(...) }
		end
	end

	defer(managers.preplanning, "execute_reserved_mission_elements", "preplanning")
	defer(managers.assets, "check_triggers", "asset triggers", "asset")
	defer(managers.preplanning, "on_execute_preplanning", "preplanning bookkeeping")

	local ok, err = pcall(start_original, state, ...)

	for i = #replaced, 1, -1 do
		local r = replaced[i]

		r.manager[r.method] = r.own
	end

	FixesMerge.rethrow(ok, err)

	return deferred
end

local function replay(calls)
	for _, call in ipairs(calls) do
		local ok, err = pcall(call.fn, call.self, unpack(call.args, 1, call.args.n))

		if not ok then
			log_line("error running the deferred " .. call.name .. ": " .. tostring(err))
		end
	end
end

local function run_deferred(state, reason)
	local pending = state._bcsf_deferred

	if not pending then
		return
	end

	state._bcsf_deferred = nil
	log_line(reason)
	replay(pending.calls)
end

local start_original = IngameWaitingForPlayersState._start

function IngameWaitingForPlayersState:_start(...)
	local host = Network and Network:is_server()
	local deps = not self._bcsf_handled and host and dependencies()

	if not deps then
		self._bcsf_handled = self._bcsf_handled or host or nil

		return start_original(self, ...)
	end

	self._bcsf_handled = true

	local done = all_done(deps)

	if done then
		return start_original(self, ...)
	end

	local calls = start_deferring(self, start_original, ...)
	local holds = false

	for _, call in ipairs(calls) do
		holds = holds or call.name ~= "preplanning bookkeeping"
	end

	if not holds then
		replay(calls)
		return
	end

	self._bcsf_deferred = { calls = calls, deps = deps, since = Application:time() }
	log_line(string.format("readied up %.1f s after loading; preplanning will run right after the level's own setup of: %s",
		mission_clock(), missing_text(deps)))
end

Hooks:PreHook(IngameWaitingForPlayersState, "at_exit", "BlackCatStartFix_at_exit", function(self)
	run_deferred(self, "leaving the briefing; running preplanning now")
end)

Hooks:PreHook(IngameWaitingForPlayersState, "update", "BlackCatStartFix_deferred_preplanning", function(self)
	local pending = self._bcsf_deferred

	if not pending then
		return
	end

	local now = Application:time()

	if all_done(pending.deps) then
		run_deferred(self, string.format("the level finished setting up the doors; running preplanning (%.1f s after loading)", mission_clock()))
	elseif mission_clock() > GIVE_UP_MISSION_T or now - pending.since > GIVE_UP_REAL_T then
		run_deferred(self, "running preplanning anyway; still not run: " .. missing_text(pending.deps))
	elseif self._delay_spawn_t then

		self._delay_spawn_t = math.max(self._delay_spawn_t, now + 0.2)
	end
end)
