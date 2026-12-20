if not DynamicSuspicionIndicatorsManager then return end
local DI = DynamicSuspicionIndicatorsManager
DI.HudView = DI.HudView or {}
local V = DI.HudView
local P = DI.Phase

function V.fill_color(phase, p)
	local C = DI.Color
	if phase == P.SUSPICION then return C.lerp_suspicion(p) end
	if phase == P.ALERTED then return C.ALERTED end
	return C.lerp(p)
end

local pct_cache = {}
function V.pct_str(phase, p)
	local pn = math.clamp(p, 0, 1)
	local n = phase == P.SUSPICION and math.floor((pn - 1) * 100 + 0.5) or math.floor(pn * 100 + 0.5)
	local s = pct_cache[n]
	if not s then
		s = n .. "%"
		pct_cache[n] = s
	end
	return s
end
