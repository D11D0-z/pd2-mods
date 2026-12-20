if not _G.WolfHUDPrePlan then
	WolfHUDPrePlan = { mod_path = ModPath }
	WolfHUDPrePlan.hook_files = {
		["lib/managers/menumanager"] = { "PrePlanManager.lua" },
		["lib/managers/preplanningmanager"] = { "PrePlanManager.lua" },
		["lib/managers/menu/preplanningmapgui"] = { "PrePlanManager.lua" },
		["lib/entry"] = { "Utils/QuickInputMenu.lua", "Utils/InputDialog.lua" },
		["lib/managers/systemmenumanager"] = { "Utils/InputDialog.lua" },
		["lib/managers/dialogs/specializationdialog"] = { "Utils/InputDialog.lua" },
		["lib/managers/menu/specializationboxgui"] = { "Utils/InputDialog.lua" }
	}

	function WolfHUDPrePlan:DirectoryExists(path)
		if SystemFS and SystemFS.exists then
			return SystemFS:exists(path)
		elseif file and file.DirectoryExists then
			log("")
			return file.DirectoryExists(path)
		end
	end

	function WolfHUDPrePlan:createDirectory(path)
		local current = ""
		path = Application:nice_path(path, true):gsub("\\", "/")
		for folder in path:gmatch("([^/]*)/") do
			current = Application:nice_path(current .. folder, true)
			if not self:DirectoryExists(current) then
				if SystemFS and SystemFS.make_dir then
					SystemFS:make_dir(current)
				elseif file and file.CreateDirectory then
					file.CreateDirectory(current)
				end
			end
		end
		return self:DirectoryExists(path)
	end

	Hooks:Add("LocalizationManagerPostInit", "PrePlanManagerAutoLoaded_LocalizationManagerPostInit", function(loc)
		local loc_path = WolfHUDPrePlan.mod_path .. "Loc/"
		if not file.DirectoryExists(loc_path) then
			log("Localization folder seems to be missing!")
			return
		end
		local lang = BLT.Localization._current
		if lang == "cht" or lang == "zh-cn" then
			loc:load_localization_file(loc_path .. "schinese.json")
		else
			local key = SystemInfo:language():key()
			for _, filename in pairs(file.GetFiles(loc_path)) do
				local str = filename:match("^(.*).json$")
				if str and Idstring(str):key() == key then
					loc:load_localization_file(loc_path .. filename)
					break
				end
			end
		end
		loc:load_localization_file(loc_path .. "english.json", false)
	end)
end

local files = RequiredScript and WolfHUDPrePlan.hook_files[RequiredScript:lower()]
for _, name in ipairs(files or {}) do
	dofile(WolfHUDPrePlan.mod_path .. "Lua/" .. name)
end
