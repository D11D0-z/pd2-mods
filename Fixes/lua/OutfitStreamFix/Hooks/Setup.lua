local OutfitStreamFix = _G.OutfitStreamFix

local function block_exec_reason(setup)
	if not setup._main_thread_loading_screen_gui_visible then
		return "loading screen not shown yet"
	end

	if setup._packages_to_unload then
		return "packages still unloading"
	end

	local network = managers.network

	if network and not network:is_ready_to_load() then
		if network._stop_next_frame or network._stop_network then
			return "network stopping"
		end

		if network.account and not network.account:is_ready_to_close() then
			return "network account not ready to close"
		end

		return "network session: " .. OutfitStreamFix:peer_states()
	end

	if not managers.dyn_resource:is_ready_to_close() then
		return "dyn_resource: " .. OutfitStreamFix:dyn_resource_state()
	end

	if managers.system_menu:block_exec() then
		return "system menu"
	end

	if managers.savefile:is_active() then
		return "savefile active"
	end

	return "nothing found, VR or a mod"
end

if not OutfitStreamFix._setup_hooked then
	OutfitStreamFix._setup_hooked = true

	local orig_block_exec = Setup.block_exec

	function Setup:block_exec(...)
		local blocked = orig_block_exec(self, ...)

		OutfitStreamFix:watch("state change", blocked, function()
			return block_exec_reason(self)
		end)

		return blocked
	end
end
