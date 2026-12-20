if HUDManager._tdf_hooked then
	return
end
HUDManager._tdf_hooked = true

local FALLBACK_MAX_HEIST_TIME = 60

local function tdf_log(msg)
	log("[TeammateDeployableFix] " .. msg)
end

Hooks:PostHook(HUDManager, "add_teammate_panel", "TeammateDeployableFix_seed", function(self, character_name, player_name, ai, peer_id)
	if ai or not peer_id then
		return
	end

	local i = Hooks:GetReturn()
	if not i or not self._teammate_panels or not self._teammate_panels[i] then
		return
	end

	if managers.player:get_synced_deployable_equipment(peer_id) then
		return
	end

	local gpc = managers.game_play_central
	local heist_t = gpc and gpc.get_heist_timer and gpc:get_heist_timer() or 0
	if heist_t > FALLBACK_MAX_HEIST_TIME then
		tdf_log("no synced deployable for peer " .. tostring(peer_id) .. " at " .. math.floor(heist_t) .. "s (drop-in), left empty")
		return
	end

	local session = managers.network:session()
	local peer = session and session:peer(peer_id)
	if not peer or peer == session:local_peer() then
		return
	end

	local outfit = peer:blackmarket_outfit()
	local deployable = outfit and outfit.deployable
	local equipment = deployable and tweak_data.equipments[deployable]
	if not equipment or not equipment.icon then
		return
	end

	local amount = outfit.deployable_amount
	if type(amount) == "table" then
		amount = amount[1]
	end
	amount = tonumber(amount)
	if not amount or amount <= 0 then
		return
	end

	self:set_deployable_equipment(i, { icon = equipment.icon, amount = amount })

	tdf_log("peer " .. tostring(peer_id) .. " had no synced deployable, showing loadout count: " .. tostring(deployable) .. " x" .. tostring(amount))
end)
