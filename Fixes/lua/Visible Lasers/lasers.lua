VisibleLasers = VisibleLasers or {
	ALPHA_MULT = 4,
	ALPHA_MIN = 0.4,
	RADIUS_MULT = 2
}

local VL = VisibleLasers

if not VL.methods then
	local M = setmetatable({}, {
		__index = function(m, k)
			local f = function(self, ...)
				local b = self._b
				return b[k](b, ...)
			end
			rawset(m, k, f)
			return f
		end
	})

	function M:set_color(c)
		local a = math.min(1, math.max(c.alpha * VL.ALPHA_MULT, VL.ALPHA_MIN))
		return self._b:set_color(c:with_alpha(a))
	end

	function M:cylinder(from, to, r, ...)
		return self._b:cylinder(from, to, r * VL.RADIUS_MULT, ...)
	end

	VL.methods = M
	VL.mt = { __index = M }
end

function VL.wrap(obj, color)
	local b = obj._brush
	if not b or getmetatable(b) == VL.mt then
		return
	end
	obj._brush = setmetatable({ _b = b }, VL.mt)
	if color then
		pcall(VL.methods.set_color, obj._brush, color)
	end
end

local function laser_color(self)
	if self._brush_color or self._color then
		return self._brush_color or self._color
	end
	local theme = self._themes and (self._themes[self._theme_type] or self._themes.default)
	return theme and theme.brush
end

local script = RequiredScript and RequiredScript:lower()

if script == "lib/units/weapons/weaponlaser" then
	Hooks:PostHook(WeaponLaser, "init", "VisibleLasers_init", function(self)
		VL.wrap(self, laser_color(self))
	end)
	Hooks:PostHook(WeaponMultiLaser, "init", "VisibleLasers_multi_init", function(self)
		VL.wrap(self, laser_color(self))
	end)
elseif script == "lib/managers/mission/elementlasertrigger" then
	Hooks:PostHook(ElementLaserTrigger, "init", "VisibleLasers_trigger_init", function(self)
		local rgb = self.COLORS and self._values and self.COLORS[self._values.color]
		VL.wrap(self, rgb and Color(0.15, unpack(rgb)))
	end)
end
