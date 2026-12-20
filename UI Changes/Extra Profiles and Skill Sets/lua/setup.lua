if _G.EPSS then return end

_G.EPSS = {}
EPSS.meta = {
	mod_path = ModPath,
	loc_path = ModPath .. "loc/",
	language = "en",
	menu_id = "epss_options_menu",
	menu_file = ModPath .. "menu/options.json",
	save_file = SavePath .. "extraprofiles_settings.txt",
}

EPSS.settings = {
	total_profiles = 45,
	allow_fewer = false,
	autobind_skillsets = false,
	number_prefix = false,
}
EPSS.save_migration = {
	{
		file = SavePath .. "extraprofiles_settings.txt",
		key_map = {
			autobind_skills_2 = "autobind_skillsets",
		}
	}
}
ncUtils.Settings:load(EPSS)

EPSS._backup_settings = deep_clone(EPSS.settings)

EPSS._session = {}
EPSS._session.total_profiles = EPSS.settings.total_profiles
EPSS._session.autobind_skillsets = EPSS.settings.autobind_skillsets

function EPSS:session_autobind()
	return self._session.autobind_skillsets
end

function EPSS:session_profiles()
	return self._session.total_profiles
end

function EPSS:base_profiles()
	return self._session.base_profiles or 30
end

function EPSS:min_profiles()
	return self.settings.allow_fewer and 1 or self:base_profiles()
end

function EPSS:max_profiles()
	return math.max(120, self:session_profiles(), self:base_profiles() + 5)
end

function EPSS:update_session_profiles(base_num_profiles)
	if self._session.base_profiles then
		log("[EPSS] ERROR: session profiles already initialized, skipping.")
		return
	end
	self._session.base_profiles = base_num_profiles

	local min_profiles = self:min_profiles()
	if self._session.total_profiles < min_profiles then
		self._session.total_profiles = min_profiles
		self.settings.total_profiles = min_profiles
		ncUtils.Settings:save(self)
		self._backup_settings = deep_clone(self.settings)
	end
end

Hooks:Add("LocalizationManagerPostInit", "EPSS-Hooks-LocalizationManagerPostInit", function(loc)
	ncUtils.Localization:load(loc, EPSS)
end)

Hooks:Add("MenuManagerInitialize", "EPSS-Hooks-MenuManagerInitialize", function(menu_manager)
	MenuCallbackHandler.epss_callback_slider_discrete = function(self, item)
		EPSS.settings[item:name()] = math.floor(item:value() + 0.5)
	end

	MenuCallbackHandler.epss_callback_toggle = function(self, item)
		EPSS.settings[item:name()] = item:value() == "on"
		if item:name() == "allow_fewer" then
			EPSS:adjust_slider_range()
			local slider = ncUtils.Menu:get_item("total_profiles", EPSS)
			if slider then

				slider:set_value(slider:value())
				MenuCallbackHandler:epss_callback_slider_discrete(slider)
			end
		end
	end

	MenuCallbackHandler.epss_callback_button = function(self, item)
		EPSS[item:name() .. "_callback"](EPSS)
	end

	MenuCallbackHandler.epss_callback_back = function(self, item)
		EPSS:discard_changes()
	end

	MenuHelper:LoadFromJsonFile(EPSS.meta.menu_file, EPSS, EPSS.settings)
end)

function EPSS:adjust_slider_range()
	local item = ncUtils.Menu:get_item("total_profiles", self)
	if item then
		item:set_min(self:min_profiles())
		item:set_max(self:max_profiles())
	end
end

function EPSS:commit_settings_callback()

	if _G.game_state_machine:current_state_name() ~= "menu_main" then
		self:dialog_not_allowed()
		return
	end

	local settings_changed = false
	for k, _ in pairs(self.settings) do
		if self.settings[k] ~= self._backup_settings[k] then
			settings_changed = true
			break
		end
	end

	if not settings_changed then
		self:dialog_no_changes()
		return
	end

	local profiles_changed = self.settings.total_profiles ~= self:session_profiles()
	local autobind_enabled = self.settings.autobind_skillsets and not self:session_autobind()
	local restart_required = profiles_changed or autobind_enabled

	if not restart_required then
		self:save_changes(false)
		return
	end

	self:commit_settings_confirmation()
end

function EPSS:dialog_not_allowed()
	local menu_title = managers.localization:text("epss_dialog_title")
	local menu_message = managers.localization:text("epss_dialog_save_settings_blocked")
	local menu_options = {{text = managers.localization:text("dialog_ok")}}
	QuickMenu:new(menu_title, menu_message, menu_options, true)
end

function EPSS:dialog_no_changes()
	local menu_title = managers.localization:text("epss_dialog_title")
	local menu_message = managers.localization:text("epss_dialog_unchanged")
	local menu_options = {{text = managers.localization:text("dialog_ok")}}
	QuickMenu:new(menu_title, menu_message, menu_options, true)
end

function EPSS:commit_settings_confirmation()
	local menu_title = managers.localization:text("epss_dialog_title")
	local menu_message = ""

	local new_num = self.settings.total_profiles
	local old_num = self:session_profiles()
	if new_num ~= old_num then
		menu_message = menu_message..managers.localization:text("epss_dialog_number_profiles", {new_num=new_num, old_num=old_num})

		local operation = (new_num > old_num) and "add" or "rem"
		if math.abs(new_num - old_num) == 1 then
			local macros = {
				profile_num = math.max(old_num, new_num),
			}
			menu_message = menu_message.."\n\n"..managers.localization:text("epss_dialog_single_"..operation, macros)
		else
			local macros = {
				profile_min = math.min(old_num, new_num) + 1,
				profile_max = math.max(old_num, new_num),
			}
			menu_message = menu_message.."\n\n"..managers.localization:text("epss_dialog_multiple_"..operation, macros)
		end
	end

	local warn_autobind = self.settings.autobind_skillsets and not self:session_autobind()
	if warn_autobind then
		if menu_message ~= "" then
			menu_message = menu_message .. "\n\n"
		end

		menu_message = menu_message..managers.localization:text("epss_dialog_autobind_enable")
	end

	menu_message = menu_message.."\n\n"..managers.localization:text("epss_dialog_ask_continue")

	local menu_options = {
		{
			text = managers.localization:text("dialog_continue"),
			callback = callback(self, self, "save_changes", true),
			is_focused_button = true,
		},
		{
			text = managers.localization:text("dialog_cancel"),
			is_cancel_button = true,
		}
	}
	QuickMenu:new(menu_title, menu_message, menu_options, true)
end

function EPSS:save_changes(restart)
	ncUtils.Settings:save(self)
	self._backup_settings = deep_clone(self.settings)

	if not self.settings.autobind_skillsets then
		self._session.autobind_skillsets = false
	end

	local menu_title = managers.localization:text("epss_dialog_title")
	local menu_message = managers.localization:text("epss_dialog_saved")
	local menu_options

	if not restart then
		menu_options = {{text = managers.localization:text("dialog_ok")}}
	else
		menu_message = menu_message.."\n\n"..managers.localization:text("epss_dialog_restart")
		menu_options = {
			{
				text = managers.localization:text("dialog_yes"),
				callback = callback(MenuCallbackHandler, MenuCallbackHandler, "_dialog_quit_yes"),
				is_focused_button = true,
			},
			{
				text = managers.localization:text("dialog_no"),
				is_cancel_button = true,
			}
		}
	end
	QuickMenu:new(menu_title, menu_message, menu_options, true)
end

function EPSS:discard_changes()
	self.settings = deep_clone(self._backup_settings)

	self:adjust_slider_range()
	for k, _ in pairs(self.settings) do
		ncUtils.Menu:revert_item_value(k, self)
	end
end

function EPSS:dialog_skill_switch_blocked()
	local menu_title = managers.localization:text("epss_dialog_title")
	local menu_message = managers.localization:text("epss_dialog_skill_switch_blocked")
	local menu_options = {
		{
			text = managers.localization:text("epss_dialog_disable_autobind"),
			callback = function()

				self:discard_changes()
				self.settings.autobind_skillsets = false
				ncUtils.Menu:revert_item_value("autobind_skillsets", self)
				self:save_changes(false)
			end
		},
		{
			text = managers.localization:text("dialog_cancel"),
			is_cancel_button = true,
			is_focused_button = true,
		},
	}
	QuickMenu:new(menu_title, menu_message, menu_options, true)
end

function EPSS:dialog_profile_move_blocked()
	local menu_title = managers.localization:text("epss_dialog_title")
	local menu_message = managers.localization:text("epss_dialog_profile_move_blocked")
	local menu_options = {
		{
			text = managers.localization:text("epss_dialog_disable_autobind"),
			callback = function()

				self:discard_changes()
				self.settings.autobind_skillsets = false
				ncUtils.Menu:revert_item_value("autobind_skillsets", self)
				self:save_changes(false)
			end
		},
		{
			text = managers.localization:text("dialog_cancel"),
			is_cancel_button = true,
			is_focused_button = true,
		},
	}
	QuickMenu:new(menu_title, menu_message, menu_options, true)
end
