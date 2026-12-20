_G[ModPath] = _G[ModPath] or {}
if _G[ModPath][RequiredScript] then return end
_G[ModPath][RequiredScript] = true

local function switch_blocked()
	local profile_idx = managers.multi_profile:current_profile_index()
	if not profile_idx then
		return false
	end

	local skt = managers and managers.skilltree
	if not skt then
		return false
	end

	local switch_data = skt._global.skill_switches[profile_idx]
	if not switch_data then
		return false
	end

	if not switch_data.unlocked or skt:is_skill_switch_suspended(switch_data) then
		return false
	end

	return true
end

local orig_PlayerInventoryGui_previous_skilltree = PlayerInventoryGui.previous_skilltree
function PlayerInventoryGui:previous_skilltree(...)
	if EPSS:session_autobind() and switch_blocked() then
		EPSS:dialog_skill_switch_blocked()
		return
	end
	orig_PlayerInventoryGui_previous_skilltree(self, ...)
end

local orig_PlayerInventoryGui_next_skilltree = PlayerInventoryGui.next_skilltree
function PlayerInventoryGui:next_skilltree(...)
	if EPSS:session_autobind() and switch_blocked() then
		EPSS:dialog_skill_switch_blocked()
		return
	end
	orig_PlayerInventoryGui_next_skilltree(self, ...)
end
