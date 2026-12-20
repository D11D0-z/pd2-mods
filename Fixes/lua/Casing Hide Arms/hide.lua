local cls = RequiredScript == "lib/units/beings/player/states/playermaskoff" and PlayerMaskOff
	or RequiredScript == "lib/units/beings/player/states/playercivilian" and PlayerCivilian
if not cls or cls._cha_hooked then return end
cls._cha_hooked = true

local function set_hidden(state, hidden)
	if (state._cha_hidden or false) == hidden then return end
	local cam = state._ext_camera
	local unit = cam and cam:camera_unit()
	local base = alive(unit) and unit:base()
	if not (base and base.set_visible) then return end
	base:set_visible(not hidden)
	local inv = state._unit:inventory()
	if hidden then inv:hide_equipped_unit() else inv:show_equipped_unit() end
	state._cha_hidden = hidden
end

local function keep_laser_off(state)
	local unit = state._unit:inventory():equipped_unit()
	local base = alive(unit) and unit:base()
	local on = base and base._gadget_on
	if on and on > 0 then
		base._last_gadget_idx = on
		base:set_gadget_on(0, false)
	end
end

local orig_update = cls.update
function cls:update(t, dt, ...)
	orig_update(self, t, dt, ...)
	if self._ext_movement:current_state() ~= self then return end
	if self._cha_hidden then
		if t >= (self._cha_check_t or 0) then
			self._cha_check_t = t + 0.5
			keep_laser_off(self)
		end
	else
		local cam = self._ext_camera
		local anim = cam and cam:anim_data()
		if anim and not anim.equipped then set_hidden(self, true) end
	end
end

local orig_exit = cls.exit
function cls:exit(...)
	set_hidden(self, false)
	return orig_exit(self, ...)
end
