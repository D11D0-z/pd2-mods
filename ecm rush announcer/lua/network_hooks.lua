if not _G.ECMRush then
	dofile(ModPath .. "lua/core.lua")
end

Hooks:PreHook(UnitNetworkHandler, "sync_upgrade", "ECMRushAnnouncerSyncUpgrade", function(self, category, upgrade, level, sender)
	ECMRush:on_upgrade_sync(self._verify_sender(sender), category, upgrade)
end)
