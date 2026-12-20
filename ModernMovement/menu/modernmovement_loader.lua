dofile(ModPath .. "lua/restoration_detector.lua")

if ModernMovementCompat:is_restoration_installed() then
	dofile(ModPath .. "lua/advmov_core.lua")
	dofile(ModPath .. "menu/AdvMov.lua")
else
	dofile(ModPath .. "menu/modernmovement.lua")
end
