if UnitNetworkHandler._tdf_hooked then
	return
end
UnitNetworkHandler._tdf_hooked = true

local orig = UnitNetworkHandler.sync_deployable_equipment

if type(orig) ~= "function" then
	return
end

function UnitNetworkHandler:sync_deployable_equipment(deployable, amount, sender, ...)
	local verify_state = self._verify_gamestate
	local filters = self._gamestate_filter

	if type(verify_state) == "function" and filters and filters.any_ingame
		and not verify_state(filters.any_ingame) then

		local peer = type(self._verify_sender) == "function" and self._verify_sender(sender)
		local state = game_state_machine and game_state_machine:current_state_name()

		log("[TeammateDeployableFix] game dropped deployable sync from peer " ..
			tostring(peer and peer:id()) .. " (" .. tostring(deployable) .. " x" .. tostring(amount) ..
			") because the game state was " .. tostring(state))
	end

	return orig(self, deployable, amount, sender, ...)
end
