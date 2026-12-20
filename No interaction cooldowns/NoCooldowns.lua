if PlayerManager then
	function PlayerManager:carry_blocked_by_cooldown()
		return false
	end
end

local check_use_item = PlayerStandard._check_use_item

function PlayerStandard:_check_use_item(t, input, ...)
	if input.btn_use_item_release and self._throw_time and t and t < self._throw_time
		and managers.player:is_carrying() and not self:_on_zipline() and not self._ext_movement:has_carry_restriction() then
		managers.player:drop_carry()

		return true
	end

	return check_use_item(self, t, input, ...)
end
