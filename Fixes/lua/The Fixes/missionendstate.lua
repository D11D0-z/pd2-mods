TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.end_screen_continue_button then
	Hooks:PostHook(MissionEndState, "at_enter", "TF_MissionEndState_at_enter", function(self, ...)
		if not managers.crime_spree:is_active() then
			self:set_completion_bonus_done(true)
		end
	end)
end
