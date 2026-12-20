_G.ce = _G.ce or {}
ce._path = ModPath
ce._data_path = SavePath .. "consistentselfdamage.txt"

ce.settings = ce.settings or {
	mo = -0,
	eo = -0,
	gl = -0,
	pg = -0,
	c4 = -0,
	cp = -0,
	ar = -0,
	bs = -0,
	hr = -0,
	cm = -0,
	pc = -0,
	pb = -0,
	lc = -0,
	ab = -0,
	lb = -0,
	hc = -0,
	sb = -0,
	sg = -0
}

function ce:Load()
	local file = io.open(self._data_path, "r")
	if file then
		local content = file:read("*all")
		file:close()

		local success, data = pcall(json.decode, content or "")
		if success and data then
			for k, v in pairs(data) do
				self.settings[k] = v
			end
		end
	end
end

function ce:Save()
	local file = io.open(self._data_path, "w+")
	if file then
		file:write(json.encode(self.settings))
		file:close()
	end
end

Hooks:Add("LocalizationManagerPostInit", "ce_loc", function(loc)
	loc:load_localization_file(ce._path .. "loc/en.txt", false)
end)

Hooks:Add("MenuManagerInitialize", "menumanager_ce", function(menu_manager)

	MenuCallbackHandler.ce_sm = function(this, item)
		ce.settings.mo = item:value()
		ce:Save()
	end

	MenuCallbackHandler.ce_seo = function(this, item)
		ce.settings.eo = item:value()
		ce:Save()
	end

	for _, k in ipairs({"gl", "pg", "c4", "cp", "ar", "bs", "hr", "cm", "pc", "pb", "lc", "ab", "lb", "hc", "sb", "sg"}) do
		MenuCallbackHandler["ce_s" .. k] = function(this, item)
			ce.settings[k] = item:value()
			ce:Save()
		end
	end

	ce:Load()

	MenuHelper:LoadFromJsonFile(ce._path .. "loc/op.txt", ce, ce.settings)

end)
