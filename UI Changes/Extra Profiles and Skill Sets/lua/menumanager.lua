_G[ModPath] = _G[ModPath] or {}
if _G[ModPath][RequiredScript] then return end
_G[ModPath][RequiredScript] = true

Hooks:PostHook(MenuManager, "init", "EPSS-PostHook-MenuManager:init", function(...)

	EPSS:adjust_slider_range()
	ncUtils.Menu:revert_item_value("total_profiles", EPSS)

	local menu_item_ids = {
		"total_profiles", "allow_fewer", "autobind_skillsets", "number_prefix",
		"commit_settings"
	}
	for _, item_id in ipairs(menu_item_ids) do
		ncUtils.Menu:disable_item(item_id, EPSS)
	end
end)

local orig_MenuCallbackHandler_set_active_skill_switch = MenuCallbackHandler.set_active_skill_switch
function MenuCallbackHandler:set_active_skill_switch(item)
	if EPSS:session_autobind() then
		local profile_idx = managers.multi_profile:current_profile_index()
		local switch_data = managers.skilltree._global.skill_switches[profile_idx]
		if switch_data and switch_data.unlocked and not managers.skilltree:is_skill_switch_suspended(switch_data) then
			EPSS:dialog_skill_switch_blocked()
			return
		end
	end
	orig_MenuCallbackHandler_set_active_skill_switch(self, item)
end

local orig_MenuCallbackHandler_unsuspend_skill_switch_dialog_yes = MenuCallbackHandler.unsuspend_skill_switch_dialog_yes
function MenuCallbackHandler:unsuspend_skill_switch_dialog_yes(skill_switch)
	orig_MenuCallbackHandler_unsuspend_skill_switch_dialog_yes(self, skill_switch)

	if EPSS:session_autobind() and managers.multi_profile:profile(skill_switch) then
		managers.multi_profile:epss_bind_skillset(skill_switch)
	end
end
