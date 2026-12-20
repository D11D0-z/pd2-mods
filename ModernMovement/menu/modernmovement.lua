dofile(ModPath .. "lua/modernmovementcore.lua")

Hooks:Add('LocalizationManagerPostInit', 'ModernMovement_wordswordswords', function(loc)
	ModernMovement:Load()
	if ModernMovement._apply_defaults then
		ModernMovement:_apply_defaults()
	end
	loc:load_localization_file(ModernMovement._path .. 'menu/modernmovement_en.txt', false)
end)

Hooks:Add('MenuManagerInitialize', 'ModernMovement_init', function(menu_manager)

	MenuCallbackHandler.modernmovement_save = function(this, item)
		ModernMovement:Save()
	end

	MenuCallbackHandler.modernmovement_cb_donothing = function(this, item)

	end

	MenuCallbackHandler.modernmovement_cb_slidestealth = function(this, item)
		ModernMovement.settings.slidestealth = tonumber(item:value())
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_slideloud = function(this, item)
		ModernMovement.settings.slideloud = tonumber(item:value())
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_slidebutton = function(this, item)
		ModernMovement.settings.slidebutton = tonumber(item:value())
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_slidekeystand = function(this, item)
		ModernMovement.settings.slidekeystand = item:value() == 'on'
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_slidewpnangle = function(this, item)
		ModernMovement.settings.slidewpnangle = tonumber(item:value())
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_slidescreeneffectalpha = function(this, item)
		ModernMovement.settings.slidescreeneffectalpha = tonumber(item:value())
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_vaulting = function(this, item)
		ModernMovement.settings.vaulting = item:value() == 'on'
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_airvaulting = function(this, item)
		ModernMovement.settings.airvaulting = item:value() == 'on'
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_crouchsprinting = function(this, item)
		ModernMovement.settings.crouchsprinting = item:value() == 'on'
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_nullmovement = function(this, item)
		ModernMovement.settings.nullmovement = item:value() == 'on'
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_airstrafe = function(this, item)
		ModernMovement.settings.airstrafe = item:value() == 'on'
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_airaccel = function(this, item)
		ModernMovement.settings.airaccel = math.floor(tonumber(item:value()) + 0.5)
		ModernMovement:Save()
	end
	MenuCallbackHandler.modernmovement_cb_mantlesound = function(this, item)
		ModernMovement.settings.mantlesound = item:value() == 'on'
		ModernMovement:Save()
	end

	MenuCallbackHandler.modernmovement_cb_vaultdebug = function(this, item)
		ModernMovement.settings.vaultdebug = item:value() == 'on'
		ModernMovement:Save()
	end

	ModernMovement:Load()
	if ModernMovement._apply_defaults then
		ModernMovement:_apply_defaults()
	end
	MenuHelper:LoadFromJsonFile(ModernMovement._path .. 'menu/modernmovement.txt', ModernMovement, ModernMovement.settings)
end)
