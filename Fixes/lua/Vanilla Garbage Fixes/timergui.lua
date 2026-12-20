if not TimerGui or TimerGui._tsgf_installed then
	return
end
TimerGui._tsgf_installed = true

local math_floor = math.floor
local math_max = math.max
local math_sin = math.sin
local timer_gui_ids = Idstring("timer_gui")

function TimerGui:update(unit, t, dt)
	local gs = self._gui_script

	if self._jammed then
		local alpha = 0.5 + (math_sin(t * 750) + 1) / 4

		gs.drill_screen_background:set_color(gs.drill_screen_background:color():with_alpha(alpha))
		gs.bg_rect:set_color(gs.bg_rect:color():with_alpha(alpha))

		return
	end

	if not self._powered then
		return
	end

	local dt_mod = self:get_timer_multiplier()
	local timer_dt = dt / dt_mod

	if self._current_jam_timer then
		self._current_jam_timer = self._current_jam_timer - timer_dt

		if self._current_jam_timer <= 0 then
			self:set_jammed(true)
			self:get_next_jamming_interval()

			return
		end
	end

	self._current_timer = math_max(0, self._current_timer - timer_dt)
	self._time_left = self._current_timer * dt_mod

	local shown = math_floor(self._time_left)
	local suffix = self._show_seconds_text
	if shown ~= self._tsgf_shown or suffix ~= self._tsgf_suffix then
		self._tsgf_shown = shown
		self._tsgf_suffix = suffix
		gs.time_text:set_text(shown .. suffix)
	end

	gs.timer:set_w(self._timer_lenght * (1 - self._current_timer / self._timer))

	if self._current_timer == 0 then
		self._unit:set_extension_update_enabled(timer_gui_ids, false)

		self._update_enabled = false

		self:done()
	else
		gs.working_text:set_color(gs.working_text:color():with_alpha(0.5 + (math_sin(t * 750) + 1) / 4))
	end
end

local function forget(self)
	self._tsgf_shown = nil
end
for _, name in ipairs({ "_start", "_set_jammed", "_set_powered", "_set_done", "reset", "stop_and_reset", "load", "setup_gui", "set_background_icons" }) do
	if TimerGui[name] then
		Hooks:PostHook(TimerGui, name, "TimerScreenGarbageFix_" .. name, forget)
	end
end
