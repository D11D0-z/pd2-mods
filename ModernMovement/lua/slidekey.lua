if not PlayerStandard or PlayerStandard._pd3ms_slidekey_installed then
	return
end
PlayerStandard._pd3ms_slidekey_installed = true

local function slide_button_mode()
	local settings = ModernMovement and ModernMovement.settings
	local mode = settings and tonumber(settings.slidebutton) or 1
	if mode ~= 2 and mode ~= 3 then
		mode = 1
	end
	return mode
end

local orig_check_slide = PlayerStandard._check_slide
if orig_check_slide then
	function PlayerStandard:_check_slide(...)
		if slide_button_mode() == 2 and not self._pd3ms_slide_key_request then
			return
		end

		local was_sliding = self._is_sliding
		local result = orig_check_slide(self, ...)

		if self._pd3ms_slide_key_request and self._is_sliding and not was_sliding then
			self._pd3ms_key_slide_active = true
		end

		return result
	end
end

local orig_cancel_slide = PlayerStandard._cancel_slide
if orig_cancel_slide then
	function PlayerStandard:_cancel_slide(...)
		local from_key = self._pd3ms_key_slide_active
		self._pd3ms_key_slide_active = nil

		local result = orig_cancel_slide(self, ...)

		local stand = ModernMovement and ModernMovement.settings and ModernMovement.settings.slidekeystand ~= false
		if from_key and stand and self._state_data and self._state_data.ducking then
			local crouch_held = self._controller and self._controller:get_input_bool("duck")
			if not crouch_held then
				self:_end_action_ducking(self._last_t or 0)
			end
		end

		return result
	end
end

function PlayerStandard:_pd3ms_slide_key_can_slide(t)
	local state = self._state_data
	if not state or state.ducking or state.in_air or self._is_sliding or self._pd3ms_vaulting then
		return false
	end

	if self._pd3ms_crouch_sprint_enabled and self:_pd3ms_crouch_sprint_enabled() then
		return false
	end

	if (self._interacting and self:_interacting()) or (self._on_zipline and self:_on_zipline())
		or (self._is_using_bipod and self:_is_using_bipod())
		or (self._does_deploying_limit_movement and self:_does_deploying_limit_movement()) then
		return false
	end

	local base = self._unit and self._unit:base()
	if base and base.stats_screen_visible and base:stats_screen_visible() then
		return false
	end

	local whisper_mode = managers.groupai and managers.groupai:state() and managers.groupai:state():whisper_mode()
	local settings = ModernMovement.settings
	if (whisper_mode and settings.slidestealth == 1) or (not whisper_mode and settings.slideloud == 1) then
		return false
	end

	if not self._running or not self._last_velocity_xy or (t - (self._start_running_t or 0)) <= 0.25 then
		return false
	end

	if (t - (self._last_slide_time or 0)) <= 1 then
		return false
	end

	local v = self._last_velocity_xy
	local horizontal_speed = math.sqrt(v.x * v.x + v.y * v.y)
	return horizontal_speed > self:_get_modified_move_speed() * 1.1
end

function PlayerStandard:_pd3ms_try_key_slide()
	if slide_button_mode() == 1 then
		return
	end

	local t = self._last_t or (managers.player and managers.player:player_timer():time()) or 0
	if not self:_pd3ms_slide_key_can_slide(t) then
		return
	end

	self._pd3ms_slide_key_request = true
	local ok, err = pcall(self._start_action_ducking, self, t)
	self._pd3ms_slide_key_request = nil

	if not ok then
		log("[Modern Movement] slide key error: " .. tostring(err))
		return
	end

	if not self._is_sliding and self._state_data.ducking then
		self:_end_action_ducking(t)
	end
end
