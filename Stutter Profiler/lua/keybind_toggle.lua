if StutterProfiler and StutterProfiler.set_enabled then
	local enable = not StutterProfiler.is_active()

	StutterProfiler.set_enabled(enable)
	StutterProfiler.notify(enable and "Profiling started. Play normally; reports go to mods/logs/stutter_profiler/."
		or ("Profiling stopped. " .. StutterProfiler.summary()))
end
