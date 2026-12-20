local clock = os.clock

local function weapon_base(self)
	local pu = self._parent_unit
	local inv = pu and pu:inventory()
	local unit = inv and inv:equipped_unit()
	return unit and unit:base()
end

function FPCameraPlayerBase:enter_shotgun_reload_loop(unit, state, ...)
	if alive(self._parent_unit) then
		local equipped_unit = self._parent_unit:inventory():equipped_unit()
		local base = alive(equipped_unit) and equipped_unit:base()
		local speed = base and base:reload_speed_multiplier() * (base:weapon_tweak_data().shell_by_shell_loop_speed_mult or 1) or 1
		self._unit:anim_state_machine():set_speed(Idstring(state), speed)
	end
end

Hooks:PostHook(FPCameraPlayerBase, "init", "kickaccum_init", function(self)
	self._accumulated_recoil = 0
	self._last_shot_time = 0
	self._current_wpn = ""
	self._last_recover_time = 0
	self._recoil_apply_delay = 0
	self._last_unapplied_recoil_time = nil
end)

Hooks:PostHook(FPCameraPlayerBase, "update", "kickaccum_decrement", function(self)
	local base = weapon_base(self)
	local recover_delay, factory_id = 0.25, ""
	if base then
		recover_delay = base._recoil_recover_delay or recover_delay
		self._recoil_apply_delay = base._recoil_apply_delay or self._recoil_apply_delay
		factory_id = base._factory_id
	end
	if self._current_wpn ~= factory_id then
		self._current_wpn = factory_id
		self._accumulated_recoil = 0
	elseif self._accumulated_recoil > 0 then
		local now = clock()
		if now - self._last_shot_time > recover_delay and now - self._last_recover_time > 0.03 then
			self._accumulated_recoil = math.clamp(self._accumulated_recoil - 1, 0, 2000)
			self._last_recover_time = now
		end
	end
end)

if not _G.IS_VR then
	local function start_shooting(self)
		local k = self._recoil_kick
		k.current = k.current or k.accumulated or 0
		k.h.current = k.h.current or k.h.accumulated or 0
	end
	local function stop_shooting(self)
		local k = self._recoil_kick
		k.to_reduce = k.accumulated or 0
		k.h.to_reduce = k.h.accumulated or 0
		self._recoil_wait = 0
	end
	FPCameraPlayerBase.start_shooting = start_shooting
	FPCameraPlayerBase.stop_shooting = stop_shooting
	DelayedCalls:Add("recoilonly_reassert_shooting", 2, function()
		FPCameraPlayerBase.start_shooting = start_shooting
		FPCameraPlayerBase.stop_shooting = stop_shooting
	end)
end

local DEFAULT_TABLE = { { -1, -1, 0, 0 } }

local function recoil_kick(self, up, down, left, right)
	local base = weapon_base(self)
	local rtable, loop = DEFAULT_TABLE, 999
	if base and base._recoil_table then
		rtable, loop = base._recoil_table, base._recoil_loop_point or 999
	end

	local n = #rtable
	local index = self._accumulated_recoil + 1
	if index > n then
		if loop > n then
			index = n
		else
			index = loop
			self._accumulated_recoil = loop - 1
		end
	end

	local row, k = rtable[index], self._recoil_kick
	k.accumulated = (k.accumulated or 0) + math.lerp(up * row[1], down * row[2], math.random())
	k.h.accumulated = (k.h.accumulated or 0) + math.lerp(left * row[3], right * row[4], math.random())

	self._last_shot_time = clock()
	self._last_unapplied_recoil_time = self._last_unapplied_recoil_time or self._last_shot_time
	self._current_wpn = base and base._factory_id
	self._accumulated_recoil = self._accumulated_recoil + 1
end
FPCameraPlayerBase.recoil_kick = recoil_kick

if not _G.IS_VR then
	local function kick_mult(self)
		local mul = 1
		local mov = self._parent_unit and self._parent_unit:movement()
		if mov and mov:tased() then mul = 0.5 end
		if managers.player:current_state() == "bipod" then mul = mul * 0.3 end
		return mul
	end

	local function ready(self)
		return (self._last_unapplied_recoil_time or 18000000) + self._recoil_apply_delay < clock()
	end

	function FPCameraPlayerBase:_vertical_recoil_kick()
		local k, value = self._recoil_kick, 0
		if k.accumulated and ready(self) then
			value = k.accumulated
			k.accumulated = nil
			self._last_unapplied_recoil_time = nil
		end
		return value ~= 0 and value * kick_mult(self) or 0
	end

	function FPCameraPlayerBase:_horizonatal_recoil_kick()
		local h, value = self._recoil_kick.h, 0
		if h.accumulated and ready(self) then
			value = h.accumulated
			h.accumulated = nil
		end
		return value ~= 0 and value * kick_mult(self) or 0
	end
end

DelayedCalls:Add("recoilonly_reassert_kick", 2, function()
	FPCameraPlayerBase.recoil_kick = recoil_kick
end)
