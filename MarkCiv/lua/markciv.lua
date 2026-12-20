local mark_lines = { "g10", "g15", "g27" }
local default_color = Color(0, 1, 1)

local function marker_color()
	local mod = _G.MarkCiv
	local options = mod and mod.Options
	return (options and options:GetValue("Color")) or default_color
end

if RequiredScript == "lib/units/beings/player/states/playerstandard" then
	local _get_interaction_target_original = PlayerStandard._get_interaction_target
	local _get_intimidation_action_original = PlayerStandard._get_intimidation_action

	function PlayerStandard:_get_interaction_target(char_table, my_head_pos, cam_fwd, ...)
		local player = managers.player
		local range = tweak_data.player.long_dis_interaction.highlight_range
			* player:upgrade_value("player", "intimidate_range_mul", 1)
			* player:upgrade_value("player", "passive_intimidate_range_mul", 1)
			* player:upgrade_value("player", "high_value_target", 1)

		for _, u_data in pairs(managers.enemy:all_civilians()) do
			local unit = u_data.unit
			if alive(unit) and unit:movement() and unit:movement():cool() then
				self:_add_unit_to_char_table(char_table, unit, 1, range, false, false, 0.001, my_head_pos, cam_fwd)
			end
		end

		return _get_interaction_target_original(self, char_table, my_head_pos, cam_fwd, ...)
	end

	function PlayerStandard:_get_intimidation_action(prime_target, ...)
		local player = managers.player
		local player_unit = player:player_unit()
		if not alive(player_unit) then
			return _get_intimidation_action_original(self, prime_target, ...)
		end

		local is_masked = player_unit:inventory() and player_unit:inventory():mask_visibility()
		if not is_masked and not player:has_category_upgrade("player", "sec_camera_highlight_mask_off") then
			return _get_intimidation_action_original(self, prime_target, ...)
		end

		local state = player_unit:movement() and player_unit:movement():current_state_name()
		if state == "bleed_out" or state == "tased" or state == "arrested" or state == "incapacitated" then
			return _get_intimidation_action_original(self, prime_target, ...)
		end

		if prime_target
			and prime_target.unit_type == 1
			and alive(prime_target.unit)
			and prime_target.unit:movement()
			and prime_target.unit:movement():cool()
			and managers.groupai:state():whisper_mode() then

			local contour_type = player:get_contour_for_marked_enemy()
			local contour_time = player:upgrade_value("player", "mark_enemy_time_multiplier", 1)
			prime_target.unit:contour():add(contour_type, true, contour_time)

			if is_masked then
				self:_do_action_intimidate(player:player_timer():time(), "cmd_point", "f00a_any", true)
			end

			player_unit:sound():say(mark_lines[math.random(#mark_lines)], true)
			return nil
		end

		return _get_intimidation_action_original(self, prime_target, ...)
	end

	local _update_fwd_ray_original = PlayerStandard._update_fwd_ray

	function PlayerStandard:_update_fwd_ray(...)
		_update_fwd_ray_original(self, ...)

		local ray = self._fwd_ray
		if not (self._state_data.in_steelsight and ray and ray.unit) then
			return
		end

		if not managers.player:has_category_upgrade("weapon", "steelsight_highlight_specials")
			or not managers.groupai:state():whisper_mode() then
			return
		end

		local unit = ray.unit
		if unit:in_slot(8) and alive(unit:parent()) then
			unit = unit:parent()
		end

		if alive(unit)
			and managers.enemy:is_civilian(unit)
			and unit:movement()
			and unit:movement():cool() then
			managers.game_play_central:auto_highlight_enemy(unit, true)
		end
	end

elseif RequiredScript == "lib/units/contourext" then
	local _add_original = ContourExt.add

	function ContourExt:add(type, sync, multiplier, override_color, add_as_child)
		if type and type:sub(1, 5) == "mark_" and managers.enemy and managers.enemy:is_civilian(self._unit) then
			override_color = marker_color()
		end
		return _add_original(self, type, sync, multiplier, override_color, add_as_child)
	end
end
