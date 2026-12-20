local LSD = rawget(_G, "LoadoutSwitchDebounce")
if not LSD then
	LSD = {
		WINDOW = 0.35,
		last_t = -math.huge,
		widgets = setmetatable({}, { __mode = "k" }),
	}
	rawset(_G, "LoadoutSwitchDebounce", LSD)
end

local script = RequiredScript and RequiredScript:lower()

local function now()
	return Application:time()
end

if script == "lib/managers/multiprofilemanager" then
	if not FixesMerge.once(MultiProfileManager, "lsd") then
		return
	end

	local orig_next = MultiProfileManager.next_profile
	local orig_previous = MultiProfileManager.previous_profile
	local orig_set = MultiProfileManager.set_current_profile

	local function show_name(mpm, index)
		for widget in pairs(LSD.widgets) do
			local text = widget._name_text
			if alive(text) and not widget._editing then
				text:set_text(mpm:profile_name(index))
			end
		end
	end

	local function switcher_open()
		local mcm = managers.menu_component
		return mcm and (mcm._player_inventory_gui or mcm._mission_briefing_gui) and true or false
	end

	function LSD.apply()
		local target = LSD.pending
		local mpm = managers.multi_profile
		LSD.pending = nil
		if not (target and mpm) or LSD.applying then
			return
		end
		if not switcher_open() or target == mpm:current_profile_index() or target > mpm:profile_count() then
			return
		end
		LSD.applying = true
		mpm:set_current_profile(target)
		LSD.applying = false
	end

	local function step(self, dir, orig)
		local current = self._global._current_profile
		local target = (LSD.pending or current) + dir
		if target < 1 or target > self:profile_count() then
			return
		end

		local t = now()
		local quick = LSD.pending ~= nil or t - LSD.last_t < LSD.WINDOW
		LSD.last_t = t

		if not quick then
			return orig(self)
		end

		LSD.pending = target ~= current and target or nil
		show_name(self, target)
	end

	function MultiProfileManager:next_profile(...)
		return step(self, 1, orig_next)
	end

	function MultiProfileManager:previous_profile(...)
		return step(self, -1, orig_previous)
	end

	function MultiProfileManager:has_next()
		return (LSD.pending or self._global._current_profile) < self:profile_count()
	end

	function MultiProfileManager:has_previous()
		return (LSD.pending or self._global._current_profile) > 1
	end

	function MultiProfileManager:set_current_profile(...)
		if not LSD.applying then
			LSD.pending = nil
		end
		return orig_set(self, ...)
	end

	local function tick()
		if LSD.pending and not LSD.applying and now() - LSD.last_t >= LSD.WINDOW then
			LSD.apply()
		end
	end

	ModKit.every("LoadoutSwitchDebounce", 0, tick)

elseif script == "lib/managers/menu/multiprofileitemgui" then
	Hooks:PostHook(MultiProfileItemGui, "init", "LoadoutSwitchDebounce_track", function(self)

		if getmetatable(self) == MultiProfileItemGui then
			LSD.widgets[self] = true
		end
	end)

	Hooks:PreHook(MultiProfileItemGui, "set_editing", "LoadoutSwitchDebounce_rename", function(self, editing)
		if editing and LSD.pending and getmetatable(self) == MultiProfileItemGui then
			LSD.pending = nil
		end
	end)

elseif script == "lib/managers/menu/menucomponentmanager" then

	for _, method in ipairs({ "close_inventory_gui", "close_mission_briefing_gui" }) do
		Hooks:PreHook(MenuComponentManager, method, "LoadoutSwitchDebounce_" .. method, function()
			if LSD.pending and not LSD.applying and LSD.apply then
				LSD.apply()
			end
		end)
	end
end
