_G.SafeLevelLoad = _G.SafeLevelLoad or {}
local SLL = _G.SafeLevelLoad

SLL.SETTLE_TIME = 1.5
SLL.MAX_WAIT = 8

local function clock()
	return os.clock()
end

local function log_line(text)
	if log then
		log("[SafeLevelLoad] " .. tostring(text))
	end
end

function SLL.mark_change()
	Global.safe_level_load_last_change = clock()
end

if RequiredScript == "lib/managers/multiprofilemanager" then
	if FixesMerge.once(MultiProfileManager, "sll") then
		Hooks:PostHook(MultiProfileManager, "load_current", "SafeLevelLoad_profile", SLL.mark_change)
	end
	return
end

if RequiredScript == "lib/managers/blackmarketmanager" then
	if FixesMerge.once(BlackMarketManager, "sll") then
		for _, method in ipairs({ "equip_weapon", "equip_mask", "equip_armor", "set_equipped_player_style", "set_equipped_glove_id", "on_equip_weapon_color", "_set_weapon_cosmetics" }) do
			if BlackMarketManager[method] then
				Hooks:PostHook(BlackMarketManager, method, "SafeLevelLoad_" .. method, SLL.mark_change)
			end
		end
	end
	return
end

if not FixesMerge.once(Setup, "sll") then
	return
end

local orig_block_exec = Setup.block_exec

function Setup:block_exec(...)
	if orig_block_exec(self, ...) then
		return true
	end

	local now = clock()

	self._sll_wait_start = self._sll_wait_start or now

	local waited = now - self._sll_wait_start

	if waited >= SLL.MAX_WAIT then
		if not self._sll_gave_up then
			self._sll_gave_up = true
			log_line(string.format("waited %.1f s, continuing anyway", waited))
		end
		return false
	end

	local reason

	local streamer = Application and Application.file_streamer_workload and Application:file_streamer_workload() or 0
	if streamer > 0 then
		reason = "file streamer busy (" .. tostring(streamer) .. " tasks)"
	end

	local last = Global.safe_level_load_last_change
	if not reason and last and now - last < SLL.SETTLE_TIME and now >= last then
		reason = string.format("loadout changed %.2f s ago", now - last)
	end

	if reason then
		if not self._sll_logged then
			self._sll_logged = true
			log_line("holding the level change: " .. reason)
		end
		return true
	end

	if self._sll_logged and not self._sll_done_logged then
		self._sll_done_logged = true
		log_line(string.format("level change continues after %.2f s", waited))
	end

	return false
end
