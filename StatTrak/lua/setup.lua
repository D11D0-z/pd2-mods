-- Saves unsaved kill counts before the game throws the Lua state away
-- (heist restart, quit to menu, level change, quitting the game). The 5 s
-- save timer in core.lua would otherwise lose the last few kills.
-- GameSetup:destroy and MenuSetup:destroy both call Setup.destroy.
-- This file runs before core.lua is loaded, so StatTrak is looked up when
-- the hook fires.
if not Setup or rawget(_G, 'StatTrak_setup_hooked') then return end
StatTrak_setup_hooked = true

local function save_now()
	local ST = rawget(_G, 'StatTrak')
	if ST and ST._dirty then
		local ok, err = pcall(ST.save_kills, ST)
		if not ok then log('[StatTrak] could not save kills: ' .. tostring(err)) end
	end
end

for _, name in ipairs({ 'load_level', 'quit', 'destroy' }) do
	if Setup[name] then
		Hooks:PreHook(Setup, name, 'StatTrak_save_on_' .. name, save_now)
	end
end
