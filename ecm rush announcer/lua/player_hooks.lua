if not _G.ECMRush then
	dofile(ModPath .. "lua/core.lua")
end

Hooks:PostHook(PlayerManager, "set_synced_deployable_equipment", "ECMRushAnnouncerDeployableSync", function(self, peer, deployable, amount)
	ECMRush:on_deployable_sync(peer, deployable, amount)
end)
