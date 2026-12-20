if not _G.ECMRush then
	dofile(ModPath .. "lua/core.lua")
end

Hooks:PostHook(Setup, "init_managers", "ECMRushAnnouncerListen", function()
	ECMRush:listen()
end)
