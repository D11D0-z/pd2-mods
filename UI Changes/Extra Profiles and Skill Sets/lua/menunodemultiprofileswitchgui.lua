_G[ModPath] = _G[ModPath] or {}
if _G[ModPath][RequiredScript] then return end
_G[ModPath][RequiredScript] = true

local orig_MenuNodeMultiProfileSwitchGui__start_profile_move = MenuNodeMultiProfileSwitchGui._start_profile_move
function MenuNodeMultiProfileSwitchGui:_start_profile_move(...)
	if EPSS:session_autobind() then
		local skill_switches = managers.skilltree and managers.skilltree._global and managers.skilltree._global.skill_switches
		if skill_switches and #skill_switches ~= EPSS:session_profiles() then
			EPSS:dialog_profile_move_blocked()
			return
		end
	end

	orig_MenuNodeMultiProfileSwitchGui__start_profile_move(self, ...)
end
