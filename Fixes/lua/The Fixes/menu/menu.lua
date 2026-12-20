if not MenuHelper then
	return
end

local TF = TheFixes
local MENU_PATH = TF.ModPath .. "menu/"
local LANGUAGES = { "blt", "en", "cn", "de", "it", "ru", "th", "es", "cs" }

local function language_code()
	local code = LANGUAGES[TF.settings.language] or "en"
	if code ~= "blt" then
		return code
	end
	code = "en"
	if BLT then
		if BLT.Localization and BLT.Localization.get_language then
			code = BLT.Localization:get_language().language or "en"
		end
		if BLT.Mods and BLT.Mods.GetMod and BLT.Mods:GetMod("PD2TH") then
			code = "th"
		end
	end
	if code == "cht" or code == "zh-cn" then
		code = "cn"
	end
	return code
end

local function try_load(file)
	local f = io.open(file, "r")
	if not f then
		return false
	end
	f:close()
	LocalizationManager:load_localization_file(file)
	return true
end

local function load_strings()
	if not try_load(MENU_PATH .. "loc/" .. language_code() .. ".json") then
		try_load(MENU_PATH .. "loc/en.json")
	end
	try_load(MENU_PATH .. "loc/lang_names.json")
end

Hooks:Add("LocalizationManagerPostInit", "LocalizationManagerPostInit_TheFixes", load_strings)

local language_ids = {}
for i, code in ipairs(LANGUAGES) do
	language_ids[i] = "the_fixes_lang_name_" .. code
end

local function toggle(key)
	return { id = "the_fixes_" .. key, type = "toggle", key = key, title_id = "TF_" .. key .. "_title", desc_id = "TF_" .. key .. "_desc" }
end

ModKit.menu({
	id = "the_fixes_opt",
	title_id = "the_fixes",
	settings = TF.settings,
	items = {
		{ id = "the_fixes_language", type = "multi", key = "language", title = "LANGUAGE", desc = "Set the preferred mod language", choice_ids = language_ids },
		toggle("fire_dot"),
		toggle("gambler"),
		toggle("instant_quit")
	},
	on_change = function(key)
		if key == "language" then
			load_strings()
			managers.menu:back()
			managers.menu:open_node("the_fixes_opt")
		end
	end
})
