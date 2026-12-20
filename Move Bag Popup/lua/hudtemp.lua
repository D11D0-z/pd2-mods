dofile(ModPath .. "lua/core.lua")

if HUDTemp and not MoveBagPopup.hooked then
	MoveBagPopup.hooked = true

	Hooks:PostHook(HUDTemp, "init", "MoveBagPopup_HUDTemp_init", function(self)
		MoveBagPopup.hudtemp = self
		self._mbp_base_x = nil
		self._mbp_base_y = nil
		self._mbp_applied_x = nil
		self._mbp_applied_y = nil
		MoveBagPopup:Apply(self)
	end)

	if HUDTemp._animate_show_bag_panel and not HUDTemp._mbp_instant_wrapped then
		HUDTemp._mbp_instant_wrapped = true
		local orig_show_anim = HUDTemp._animate_show_bag_panel

		function HUDTemp:_animate_show_bag_panel(bag_panel, ...)
			if not MoveBagPopup.settings.instant then
				return orig_show_anim(self, bag_panel, ...)
			end

			local args = { ... }
			local co = coroutine.create(function()
				return orig_show_anim(self, bag_panel, unpack(args))
			end)

			local STEP, MAX_STEPS = 0.005, 4000
			local ok, err = coroutine.resume(co)
			local steps = 0
			while ok and coroutine.status(co) ~= "dead" and steps < MAX_STEPS do
				ok, err = coroutine.resume(co, STEP)
				steps = steps + 1
			end
			if not ok then
				log("[Move Bag Popup] show animation error: " .. tostring(err))
				return
			end

			while coroutine.status(co) ~= "dead" do
				local dt = coroutine.yield()
				ok, err = coroutine.resume(co, dt)
				if not ok then
					break
				end
			end
		end
	elseif not HUDTemp._animate_show_bag_panel then
		log("[Move Bag Popup] HUDTemp:_animate_show_bag_panel not found; the fly-in can't be skipped on this game version")
	end

	if HUDTemp.show_carry_bag then
		Hooks:PostHook(HUDTemp, "show_carry_bag", "MoveBagPopup_HUDTemp_show_carry_bag", function(self)
			MoveBagPopup.hudtemp = self
			MoveBagPopup:Apply(self)
		end)
	end
end
