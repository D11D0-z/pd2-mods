Hooks:PreHook(ElementExperience, "on_executed", "xp_notifier_on_executed", function(self)
	if XPNotifier then
		XPNotifier.source_name = self._editor_name
	end
end)
