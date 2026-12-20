Hooks:Add('LocalizationManagerPostInit', 'LocalizationManagerPostInit_Iter', function(loc)
	local language_filename

	local modname_to_language = {
		['PAYDAY 2 THAI LANGUAGE Mod'] = 'thai.txt',
	}
	for _, mod in pairs(BLT and BLT.Mods:Mods() or {}) do
		language_filename = mod:IsEnabled() and modname_to_language[mod:GetName()]
		if language_filename then
			break
		end
	end

	if not language_filename then
		for _, filename in pairs(file.GetFiles(Iter._path .. 'loc/')) do
			local str = filename:match('^(.*).txt$')
			if str and Idstring(str) and Idstring(str):key() == SystemInfo:language():key() then
				language_filename = filename
				break
			end
		end
	end

	if language_filename then
		loc:load_localization_file(Iter._path .. 'loc/' .. language_filename)
	end
	loc:load_localization_file(Iter._path .. 'loc/english.txt', false)
end)

local function toggle(key, desc)
	return { id = "itr_" .. key, type = "toggle", key = key, title_id = "itr_options_" .. key .. "_title", desc_id = desc or ("itr_options_" .. key .. "_desc") }
end

ModKit.menu({
	id = "itr_options_menu",
	title_id = "itr_options_menu_title",
	desc_id = "itr_options_menu_desc",
	settings = Iter.settings,
	items = function()
		local maps = {}
		for key in pairs(Iter.settings) do
			if key:find("^map_change_") then
				maps[#maps + 1] = toggle(key, "itr_options_map_change_generic_desc")
			end
		end
		table.sort(maps, function(a, b)
			return managers.localization:text(a.title_id) < managers.localization:text(b.title_id)
		end)
		local items = { toggle("streamline_path"), toggle("rebuild_navlinks"), { type = "divider", id = "itr_div" } }
		for _, item in ipairs(maps) do
			items[#items + 1] = item
		end
		return items
	end
})
