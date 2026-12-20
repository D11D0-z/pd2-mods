if not (StutterProfiler and StutterProfiler.loaded) then
	dofile(ModPath .. "lua/profiler.lua")
end

local SP = rawget(_G, "StutterProfiler")

if not SP or SP.menu_hooked then
	return
end

SP.menu_hooked = true

ModKit.menu({
	id = "stutter_profiler_menu",
	title = "Frame Profiler",
	desc = "Measure every frame: frame time, Lua, engine, garbage and each mod's time, plus stutter analysis.",
	settings = SP.settings,
	save = false,
	items = {
		{
			type = "toggle",
			id = "sp_enabled",
			title = "Profiling",
			desc = "Measures every frame and every per-frame Lua update (game code and each mod). Stays on across heists until you turn it off. Costs a little FPS while on.",
			get = function()
				return SP.settings.enabled
			end,
			set = SP.set_enabled
		},
		{
			type = "toggle",
			id = "sp_track_menu",
			title = "Track menu",
			desc = "Also measures frames while you are in the menus. Off: only heists are profiled and menu frames are skipped.",
			get = function()
				return SP.settings.track_menu
			end,
			set = function(enabled)
				SP.settings.track_menu = enabled and true or false
				ModKit.save(SP.settings)
			end
		},
		{
			type = "toggle",
			id = "sp_framelog",
			title = "Per-frame log (CSV)",
			desc = "Writes one row per frame with each mod's time in that frame to one file per game launch, mods/logs/stutter_profiler/<date>_frames.csv, for every heist, and for the menus when Track menu is on. Each row says which heist it was in, or which menu screen. A new _partN file starts every 100 MB.",
			get = function()
				return SP.settings.frame_log
			end,
			set = SP.set_frame_log
		},
		{
			type = "toggle",
			id = "sp_load_timer",
			title = "Mod load timer",
			desc = "Times how long each mod's scripts take to load and writes the list to mods/logs/stutter_profiler/load_times.txt after every load. Applies from the next game restart or Lua reload.",
			get = function()
				return SP.settings.load_timer
			end,
			set = function(enabled)
				SP.settings.load_timer = enabled and true or false
				ModKit.save(SP.settings)
			end
		},
		{
			type = "button",
			id = "sp_report",
			title = "Save report now",
			desc = "Writes the report to mods/logs/stutter_profiler/ and shows a short summary. Reports are also written every 30 seconds and when profiling stops.",
			callback = SP.report_now
		}
	}
})
