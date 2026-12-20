local run_on_spawn = true
Hooks:PostHook(GameStateMachine, "change_state_by_name", "fix_blackscreeen_auto_run", function(self, state_name, params)
    if run_on_spawn and Utils:IsInHeist() then
        DelayedCalls:Add("auto_run_blackscreen_fix", 3, function()
            managers.overlay_effect:stop_effect()
            run_on_spawn = false
        end)
    end
end)
