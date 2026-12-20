_G[ModPath] = _G[ModPath] or {}
if _G[ModPath][RequiredScript] then return end
_G[ModPath][RequiredScript] = true

Hooks:PostHook(MenuMainState, "at_enter", "EPSS-PostHook-MenuMainState:at_enter", function(...)

	local menu_item_ids = {
		"total_profiles", "allow_fewer", "autobind_skillsets", "number_prefix",
		"commit_settings"
	}
	for _, item_id in ipairs(menu_item_ids) do
		ncUtils.Menu:enable_item(item_id, EPSS)
	end

	if EPSS:session_autobind() then
		managers.multi_profile:epss_bind_all_skillsets()
	end
end)
