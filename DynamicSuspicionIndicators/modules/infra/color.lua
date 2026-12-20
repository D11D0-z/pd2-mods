if not DynamicSuspicionIndicatorsManager then return end
local DI = DynamicSuspicionIndicatorsManager
DI.Color = DI.Color or {}
local C = DI.Color

local DEFAULT = {
	early_sus = { 1, 1, 1 },
	curious   = { 0, 0.65, 1 },
	midway    = { 1, 1, 0 },
	critical  = { 1, 0.2, 0 },
	alerted   = { 1, 0.2, 0 },
}

local function _settings()
	return _G.DP and _G.DP.settings or {}
end

function C.from_settings(key, overrides)
	if overrides and overrides[key] then return overrides[key] end
	local st = _settings()
	local d = DEFAULT[key] or { 0, 0, 0 }
	return Color(
		st["color_" .. key .. "_r"] or d[1],
		st["color_" .. key .. "_g"] or d[2],
		st["color_" .. key .. "_b"] or d[3]
	)
end

function C.lerp_color(a, b, t)
	return Color(math.lerp(a.r, b.r, t), math.lerp(a.g, b.g, t), math.lerp(a.b, b.b, t))
end

function C.fill_for_key(key, progress, overrides)
	progress = math.clamp(progress or 0, 0, 1)
	if key == "early_sus" then
		return C.lerp_color(
			C.from_settings("early_sus", overrides),
			C.from_settings("curious", overrides),
			progress
		)
	elseif key == "alerted" then
		return C.from_settings("alerted", overrides)
	end

	local curious = C.from_settings("curious", overrides)
	local midway = C.from_settings("midway", overrides)
	local critical = C.from_settings("critical", overrides)
	if progress < 0.5 then
		return C.lerp_color(curious, midway, progress * 2)
	end
	return C.lerp_color(midway, critical, (progress - 0.5) * 2)
end

function C.refresh_from_settings()
	local st = _settings()
	C.EARLY_SUS = C.from_settings("early_sus")
	C.CURIOUS   = C.from_settings("curious")
	C.MIDWAY    = C.from_settings("midway")
	C.CRITICAL  = C.from_settings("critical")
	C.ALERTED   = C.from_settings("alerted")
	if not st.separate_alerted_color then C.ALERTED = Color(C.CRITICAL.r, C.CRITICAL.g, C.CRITICAL.b) end
end
C.UNKNOWN  = Color(0.6,  0.6,  0.6)
C.refresh_from_settings()

local STEPS = 1024
local suspicion_cache, lerp_cache = {}, {}

local function _step(p)
	return math.floor(math.clamp(p, 0, 1) * STEPS + 0.5)
end

function C.lerp_suspicion(p)
	local i = _step(p)
	local c = suspicion_cache[i]
	if not c then
		c = C.lerp_color(C.EARLY_SUS, C.CURIOUS, i / STEPS)
		suspicion_cache[i] = c
	end
	return c
end

function C.lerp(p)
	local i = _step(p)
	local c = lerp_cache[i]
	if not c then
		p = i / STEPS
		if p < 0.5 then
			c = C.lerp_color(C.CURIOUS, C.MIDWAY, p * 2)
		else
			c = C.lerp_color(C.MIDWAY, C.CRITICAL, (p - 0.5) * 2)
		end
		lerp_cache[i] = c
	end
	return c
end

local refresh = C.refresh_from_settings
function C.refresh_from_settings(...)
	suspicion_cache, lerp_cache = {}, {}
	return refresh(...)
end
