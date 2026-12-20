if TheFixes then
	return
end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

TheFixes = {
	ModPath = ModPath,
	settings = ModKit.settings(SavePath .. "The Fixes.txt", {
		fire_dot = true,
		gambler = true,
		instant_quit = true,
		language = 1,
		override = {}
	}),
	_hooks = {},
	_cache = {}
}

function TheFixes:CheckHook(hook)
	if self._hooks[hook] then
		return true
	end
	self._hooks[hook] = true
	return false
end

function TheFixes:CheckLoadHook(hook)
	if self._hooks[hook] or not Global.load_level then
		return true
	end
	self._hooks[hook] = true
	return false
end

TheFixesPreventer = TheFixesPreventer or {}
TheFixesPreventerOverride = TheFixesPreventerOverride or {}
for k, v in pairs(TheFixes.settings.override) do
	TheFixesPreventer[k] = v or nil
	TheFixesPreventerOverride[k] = v
end
