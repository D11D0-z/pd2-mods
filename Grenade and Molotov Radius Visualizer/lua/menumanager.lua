_G.MolotovVisualizer = {}
MolotovVisualizer._mod_path = ModPath
MolotovVisualizer._settings_name = "molotov_visualizer_settings.json"
MolotovVisualizer._settings_path = SavePath .. MolotovVisualizer._settings_name

MolotovVisualizer.default_settings = {
	molotov_color_str = "ff0000",
	molotov_color_alpha = 0.2,
	molotov_shape_draw_mode = 2,

	grenade_color_str = "f1f10d",
	grenade_color_alpha = 0.15,
	grenade_shape_draw_mode = 3,

	smokein_color_str = "5cd678",
	smokein_color_alpha = 0.05,
	smokein_shape_draw_mode = 3,

	smokeout_color_str = "bd5cd6",
	smokeout_color_alpha = 0.2,
	smokeout_shape_draw_mode = 3,

	palettes = {
		"ff0000", "ffff00", "00ff00", "00ffff", "0000ff", "880000", "888800", "008800", "008888", "000088",
		"ff8800", "88ff00", "00ff88", "0088ff", "8800ff", "884400", "448800", "008844", "004488", "440088",
		"ffffff", "bbbbbb", "888888", "444444",
		"000000"
	}
}
MolotovVisualizer.settings = table.deep_map_copy(MolotovVisualizer.default_settings)
MolotovVisualizer._COLORPICKER_URL = "https://modworkshop.net/mod/29641"
MolotovVisualizer._colorpicker = nil

Hooks:Add("LocalizationManagerPostInit", "LocalizationManagerPostInit_MolotovVisualizer",function(loc_mgr)
	if not BeardLib then
		loc_mgr:load_localization_file(MolotovVisualizer._mod_path .. "localization/english.json")
	end
end)

function MolotovVisualizer:callback_colorpicker_confirm_molotov(color,palettes,success)
	if success then
		self.settings.molotov_color_str = ColorPicker.color_to_hex(color)
		self:Save()
	end

	if palettes then
		self:SetPaletteCodes(palettes)
	end
	Hooks:Call("Callback_MolotovVisualizer_OnMolotovSettingsChanged",self.settings,color:with_alpha(self.settings.molotov_color_alpha))
end

function MolotovVisualizer:callback_colorpicker_confirm_grenade(color,palettes,success)
	if success then
		self.settings.grenade_color_str = ColorPicker.color_to_hex(color)
		self:Save()
	end

	if palettes then
		self:SetPaletteCodes(palettes)
	end
	Hooks:Call("Callback_MolotovVisualizer_OnGrenadeSettingsChanged",self.settings,color:with_alpha(self.settings.grenade_color_alpha))
end

function MolotovVisualizer:callback_colorpicker_confirm_smokein(color,palettes,success)
	if success then
		self.settings.smokein_color_str = ColorPicker.color_to_hex(color)
		self:Save()
	end

	if palettes then
		self:SetPaletteCodes(palettes)
	end
	Hooks:Call("Callback_MolotovVisualizer_OnGrenadeSettingsChanged",self.settings,color:with_alpha(self.settings.smokein_color_alpha))
end

function MolotovVisualizer:callback_colorpicker_confirm_smokeout(color,palettes,success)
	if success then
		self.settings.smokeout_color_str = ColorPicker.color_to_hex(color)
		self:Save()
	end

	if palettes then
		self:SetPaletteCodes(palettes)
	end
	Hooks:Call("Callback_MolotovVisualizer_OnGrenadeSettingsChanged",self.settings,color:with_alpha(self.settings.smokeout_color_alpha))
end

function MolotovVisualizer:GetPaletteColors()
	local result = {}
	for i,hex in ipairs(self.settings.palettes) do
		result[i] = Color(hex)
	end
	return result
end

function MolotovVisualizer:SetPaletteCodes(tbl)
	if type(tbl) == "table" then
		for i,color in ipairs(tbl) do
			self.settings.palettes[i] = ColorPicker.color_to_hex(color)
		end
	else
		log("Error: SetPaletteCodes(" .. tostring(tbl) .. ") Bad palettes table from ColorPicker callback")
	end
end

function MolotovVisualizer:ShowColorpickerMissingDialog()
	QuickMenu:new(
		managers.localization:text("menu_molvis_prompt_missing_colorpicker_title"),string.gsub(managers.localization:text("menu_molvis_prompt_missing_colorpicker_desc"),"$URL",self._COLORPICKER_URL),{
			{
				text = managers.localization:text("menu_ok"),
				is_cancel_button = true,
				is_focused_button = true
			}
		}
	,true)
end

function MolotovVisualizer:GetMolotovPreviewColor(skip_alpha)
	if skip_alpha then
		return Color(self.settings.molotov_color_str)
	else
		return Color(self.settings.molotov_color_str):with_alpha(self.settings.molotov_color_alpha)
	end
end

function MolotovVisualizer:GetGrenadePreviewColor(skip_alpha)
	if skip_alpha then
		return Color(self.settings.grenade_color_str)
	else
		return Color(self.settings.grenade_color_str):with_alpha(self.settings.grenade_color_alpha)
	end
end

function MolotovVisualizer:GetSmokeinPreviewColor(skip_alpha)
	if skip_alpha then
		return Color(self.settings.smokein_color_str)
	else
		return Color(self.settings.smokein_color_str):with_alpha(self.settings.smokein_color_alpha)
	end
end

function MolotovVisualizer:GetSmokeoutPreviewColor(skip_alpha)
	if skip_alpha then
		return Color(self.settings.smokeout_color_str)
	else
		return Color(self.settings.smokeout_color_str):with_alpha(self.settings.smokeout_color_alpha)
	end
end

function MolotovVisualizer:Save()
	local file = io.open(self._settings_path,"w+")
	if file then
		file:write(json.encode(self.settings))
		file:close()
	end
end

function MolotovVisualizer:Load()
	local file = io.open(self._settings_path, "r")
	if file then
		for k, v in pairs(json.decode(file:read("*all"))) do
			self.settings[k] = v
		end
	else
		self:Save()
	end
	Hooks:Call("Callback_MolotovVisualizer_OnMolotovSettingsChanged",self.settings,(self:GetMolotovPreviewColor()))
	Hooks:Call("Callback_MolotovVisualizer_OnGrenadeSettingsChanged",self.settings,(self:GetGrenadePreviewColor()))
end

Hooks:Add( "MenuManagerInitialize", "MenuManagerInitialize_MolotovVisualizer", function(menu_manager)

	MenuCallbackHandler.callback_molvis_set_molotov_color_alpha = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.molotov_color_alpha = value
		Hooks:Call("Callback_MolotovVisualizer_OnMolotovSettingsChanged",MolotovVisualizer.settings,MolotovVisualizer:GetMolotovPreviewColor())

		MolotovVisualizer:Save()
	end
	MenuCallbackHandler.callback_molvis_set_molotov_shape_draw_mode = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.molotov_shape_draw_mode = value
		Hooks:Call("Callback_MolotovVisualizer_OnMolotovSettingsChanged",MolotovVisualizer.settings,nil)

		MolotovVisualizer:Save()
	end

	MenuCallbackHandler.callback_molvis_set_grenade_color_alpha = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.grenade_color_alpha = value
		Hooks:Call("Callback_GrenadeVisualizer_OnSettingsChanged",MolotovVisualizer.settings,MolotovVisualizer:GetGrenadePreviewColor())

		MolotovVisualizer:Save()
	end
	MenuCallbackHandler.callback_molvis_set_grenade_shape_draw_mode = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.grenade_shape_draw_mode = value
		Hooks:Call("Callback_GrenadeVisualizer_OnSettingsChanged",MolotovVisualizer.settings,nil)

		MolotovVisualizer:Save()
	end

	MenuCallbackHandler.callback_molvis_colorpicker_set_molotov_color = function(self)
		local colorpicker_clbk_molotov = callback(MolotovVisualizer,MolotovVisualizer,"callback_colorpicker_confirm_molotov")
		if _G.ColorPicker then
			local color = MolotovVisualizer:GetMolotovPreviewColor(true)
			if not MolotovVisualizer._colorpicker then
				log("[MolotovVisualizer] Creating colorpicker instance (molotov)...")
				local palettes = MolotovVisualizer:GetPaletteColors()
				MolotovVisualizer._colorpicker = ColorPicker:new("molotovvisualizer",{
					color = color,
					palettes = palettes,
					done_callback = colorpicker_clbk_molotov,
					changed_callback = nil
				})
			end
			MolotovVisualizer._colorpicker:Show({
				color = color,
				palettes = palettes,
				done_callback = colorpicker_clbk_molotov,
				changed_callback = nil
			})
		else
			MolotovVisualizer:ShowColorpickerMissingDialog()
		end
	end
	MenuCallbackHandler.callback_molvis_colorpicker_set_grenade_color = function(self)
		local colorpicker_clbk_grenade = callback(MolotovVisualizer,MolotovVisualizer,"callback_colorpicker_confirm_grenade")
		if _G.ColorPicker then
			local color = MolotovVisualizer:GetGrenadePreviewColor(true)
			if not MolotovVisualizer._colorpicker then
				log("[MolotovVisualizer] Creating colorpicker instance (grenade)...")
				local palettes = MolotovVisualizer:GetPaletteColors()
				MolotovVisualizer._colorpicker = ColorPicker:new("molotovvisualizer",{
					color = color,
					palettes = palettes,
					done_callback = colorpicker_clbk_grenade,
					changed_callback = nil
				})
			end
			MolotovVisualizer._colorpicker:Show({
				color = color,
				palettes = palettes,
				done_callback = colorpicker_clbk_grenade,
				changed_callback = nil
			})
		else
			MolotovVisualizer:ShowColorpickerMissingDialog()
		end
	end

	MenuCallbackHandler.callback_molvis_colorpicker_set_smokein_color = function(self)
		local colorpicker_clbk_smokein = callback(MolotovVisualizer,MolotovVisualizer,"callback_colorpicker_confirm_smokein")
		if _G.ColorPicker then
			local color = MolotovVisualizer:GetSmokeinPreviewColor(true)
			if not MolotovVisualizer._colorpicker then
				log("[MolotovVisualizer] Creating colorpicker instance (smokein)...")
				local palettes = MolotovVisualizer:GetPaletteColors()
				MolotovVisualizer._colorpicker = ColorPicker:new("molotovvisualizer",{
					color = color,
					palettes = palettes,
					done_callback = colorpicker_clbk_smokein,
					changed_callback = nil
				})
			end
			MolotovVisualizer._colorpicker:Show({
				color = color,
				palettes = palettes,
				done_callback = colorpicker_clbk_smokein,
				changed_callback = nil
			})
		else
			MolotovVisualizer:ShowColorpickerMissingDialog()
		end
	end
	MenuCallbackHandler.callback_molvis_colorpicker_set_smokeout_color = function(self)
		local colorpicker_clbk_smokeout = callback(MolotovVisualizer,MolotovVisualizer,"callback_colorpicker_confirm_smokeout")
		if _G.ColorPicker then
			local color = MolotovVisualizer:GetSmokeoutPreviewColor(true)
			if not MolotovVisualizer._colorpicker then
				log("[MolotovVisualizer] Creating colorpicker instance (smokeout)...")
				local palettes = MolotovVisualizer:GetPaletteColors()
				MolotovVisualizer._colorpicker = ColorPicker:new("molotovvisualizer",{
					color = color,
					palettes = palettes,
					done_callback = colorpicker_clbk_smokeout,
					changed_callback = nil
				})
			end
			MolotovVisualizer._colorpicker:Show({
				color = color,
				palettes = palettes,
				done_callback = colorpicker_clbk_smokeout,
				changed_callback = nil
			})
		else
			MolotovVisualizer:ShowColorpickerMissingDialog()
		end
	end

	MenuCallbackHandler.callback_molvis_set_smokein_color_alpha = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.smokein_color_alpha = value
		Hooks:Call("Callback_MolotovVisualizer_OnSmokeinSettingsChanged",MolotovVisualizer.settings,MolotovVisualizer:GetSmokeinPreviewColor())

		MolotovVisualizer:Save()
	end
	MenuCallbackHandler.callback_molvis_set_smokein_shape_draw_mode = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.smokein_shape_draw_mode = value
		Hooks:Call("Callback_MolotovVisualizer_OnSmokeinSettingsChanged",MolotovVisualizer.settings,nil)

		MolotovVisualizer:Save()
	end
	MenuCallbackHandler.callback_molvis_set_smokeout_color_alpha = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.smokeout_color_alpha = value
		Hooks:Call("Callback_MolotovVisualizer_OnsmokeoutSettingsChanged",MolotovVisualizer.settings,MolotovVisualizer:GetSmokeoutPreviewColor())

		MolotovVisualizer:Save()
	end
	MenuCallbackHandler.callback_molvis_set_smokeout_shape_draw_mode = function(self,item)
		local value = tonumber(item:value())
		MolotovVisualizer.settings.smokeout_shape_draw_mode = value
		Hooks:Call("Callback_MolotovVisualizer_OnsmokeoutSettingsChanged",MolotovVisualizer.settings,nil)

		MolotovVisualizer:Save()
	end

	MolotovVisualizer:Load()
	MenuHelper:LoadFromJsonFile(MolotovVisualizer._mod_path .. "menu/options.json", MolotovVisualizer, MolotovVisualizer.settings)
end)
