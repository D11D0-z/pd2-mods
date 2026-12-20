local N = NoECMFix or {}
NoECMFix = N
N.done = N.done or {}
N.ecm_depth = N.ecm_depth or 0
N.ecm_clock = N.ecm_clock or -100

local pcall, error, clock, getinfo, find = pcall, error, os.clock, debug.getinfo, string.find
local WINDOW = 0.5

local function in_window()
	if N.ecm_depth > 0 then return true end
	local c = N.ecm_clock
	return c >= 0 and clock() - c < WINDOW
end

local function stack_has(a, b, max)
	local fa, fb = false, b == nil
	for level = 2, max do
		local info = getinfo(level, "S")
		if not info then break end
		local src = info.short_src
		if src then
			fa = fa or find(src, a, 1, true) ~= nil
			fb = fb or find(src, b, 1, true) ~= nil
			if fa and fb then return true end
		end
	end
	return false
end

local function patch(cls, cname, m, make)
	local key = cname .. ":" .. m
	local orig = cls and cls[m]
	if type(orig) ~= "function" or N.done[key] then return end
	N.done[key] = true
	cls[m] = make(orig)
end

local rs = RequiredScript

if rs == "lib/units/props/timergui" then
	for _, m in ipairs({ "set_powered", "_set_powered" }) do
		patch(TimerGui, "TimerGui", m, function(orig)
			return function(self, ...)
				if in_window() or stack_has("ecmjammerbase", nil, 40) then
					return
				end
				return orig(self, ...)
			end
		end)
	end

elseif rs == "lib/units/equipment/ecm_jammer/ecmjammerbase" then
	local function ecm_finish(ok, ...)
		N.ecm_depth = N.ecm_depth - 1
		N.ecm_clock = clock()
		return FixesMerge.rethrow(ok, ...)
	end
	for _, m in ipairs({ "set_active", "_set_feedback_active", "_set_battery_empty", "set_battery_empty" }) do
		patch(ECMJammerBase, "ECMJammerBase", m, function(orig)
			return function(...)
				N.ecm_depth = N.ecm_depth + 1
				N.ecm_clock = clock()
				return ecm_finish(pcall(orig, ...))
			end
		end)
	end

elseif rs == "core/lib/units/coreunitdamage" then
	patch(rawget(_G, "CoreUnitDamage"), "CoreUnitDamage", "run_sequence_simple", function(orig)
		return function(self, name, ...)
			if in_window() and stack_has("coreelementunitsequ", "coreelementglobalev", 100) then
				return
			end
			return orig(self, name, ...)
		end
	end)
end
