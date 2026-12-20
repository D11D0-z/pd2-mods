dofile(ModPath .. "lua/restoration_detector.lua")

if ModernMovementCompat:is_restoration_installed() then
	dofile(ModPath .. "lua/advmov_core.lua")
	dofile(ModPath .. "lua/advmov_playerstandard.lua")
	dofile(ModPath .. "lua/advmov_restoration_pd3_layer.lua")
else
	dofile(ModPath .. "lua/playerstandard.lua")
	dofile(ModPath .. "lua/slidekey.lua")

	dofile(ModPath .. "lua/slide_stance_fix.lua")
end

if ModernMovement and ModernMovement.Load and not (ModernMovement.settings and ModernMovement.settings.airaccel) then
	ModernMovement:Load()
end
dofile(ModPath .. "lua/airstrafe.lua")
