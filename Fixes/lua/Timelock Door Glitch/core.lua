if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

_G.TimelockDoorGlitch = _G.TimelockDoorGlitch or {}
local TDG = _G.TimelockDoorGlitch
if TDG._core_loaded then
	return
end
TDG._core_loaded = true

TDG.LOG = "[TimelockDoorGlitch] "
TDG.save_path = SavePath .. "timelock_door_glitch.json"
TDG.settings = ModKit.settings(TDG.save_path, { enabled = true })

function TDG:log(s)
	log(self.LOG .. s)
end

function TDG:set_enabled(on)
	self.enabled = on
	self.settings.enabled = on
	ModKit.save(self.settings)
	if self.apply then
		self:apply()
	end
	self:log(on and "on (blockers off)" or "off (blockers restored)")
end

TDG.enabled = TDG.settings.enabled
