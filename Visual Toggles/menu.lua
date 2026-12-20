dofile(ModPath .. "core.lua")

local VT = VisualToggles

if VT.menu_hooked then
	return
end

VT.menu_hooked = true

local ITEMS = {
	{ "shadows", "No Shadows", "Turns off the sun's shadows." },
	{ "skybox", "No Skybox", "Stops the sky from being drawn and turns the fog black." },
	{ "lights", "No Lights", "Switches off lamps and bloom. Lamp-only props come back on the next level load, lamp glow textures after a game restart." },
	{ "glass", "No Glass Shards", "Breaking glass just disappears, with no shards or dust." },
	{ "reflections", "No Reflections", "Removes all reflections. Fully changes after a game restart." },
	{ "fullbright", "Fullbright", "Lights every surface evenly at full brightness." }
}

local items = {}

for i, entry in ipairs(ITEMS) do
	local name = entry[1]
	items[i] = {
		type = "toggle",
		id = "vt_" .. name,
		title = entry[2],
		desc = entry[3],
		get = function()
			return VT.settings[name]
		end,
		set = function(value)
			VT.set(name, value)
		end
	}
end

ModKit.menu({ id = VT.MENU_ID, title = "Visual Toggles", items = items })
