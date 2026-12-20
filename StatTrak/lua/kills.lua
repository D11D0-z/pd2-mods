dofile(ModPath .. 'lua/core.lua')

-- The game calls StatisticsManager:killed once for every kill the local
-- player makes, whatever was killed and however (bullet, explosion, fire,
-- poison, tase...). PreHook so a new counter is seeded before the game
-- counts this kill in its own stats.
Hooks:PreHook(StatisticsManager, 'killed', 'StatTrak_killed', function(self, data)
	local ok, err = pcall(StatTrak.on_local_kill, StatTrak, data)
	if not ok then StatTrak:log('kill hook error:', err) end
end)
