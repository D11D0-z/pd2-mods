// Mental Breakdown: Pattern + glow shaders, loaded when the game starts.
//
// Render templates added while the game runs crashed its renderer every time
// (2026-12-04), so this hands the game merged copies of its main shader and
// render template files when it loads them at startup: the game's own
// shaders/base plus the skin + glow shaders (built by
// tools/build_boot_shaders.py). Only when Mod Options > Pattern + glow is on.
//
// Each time the game opens one of the two files, a "[MentalBreakdown] boot:"
// line goes to the BLT log. src/custom-shaders.lua checks for both lines
// before it uses the new templates.
//
// If the game will not start: set "skin_glow" to false in
// mods/saves/mental_breakdown.json, or delete this mod's supermod.xml.

import "base/native" for Logger, IO
import "base/native/DB_001" for DBManager, DBForeignFile

class MentalBreakdownBoot {
	// true when Mod Options > Pattern + glow is on.
	// SuperBLT does not let mods import its JSON module (base/private/json:
	// "Could not resolve module", 2026-12-04), so this looks for
	// "skin_glow":true in the settings text, ignoring whitespace. Anything
	// else, or a file that cannot be read, counts as off.
	static skin_glow_on(path) {
		if (IO.info(path) != "file") return false

		// A one-line block would return the file text from try(), so the
		// read sits on its own line and the error comes from reader.error.
		var text = null
		var reader = Fiber.new {
			text = IO.read(path)
		}
		reader.try()
		if (reader.error != null || !(text is String)) {
			Logger.log("[MentalBreakdown] boot: could not read %(path): %(reader.error)")
			return false
		}

		var compact = ""
		for (c in text) {
			if (c != " " && c != "\t" && c != "\r" && c != "\n") compact = compact + c
		}
		return compact.contains("\"skin_glow\":true")
	}
}

// Serves one plain file in place of a game asset, and logs each time.
class MentalBreakdownLoader {
	construct new(path, label) {
		_path = path
		_label = label
	}

	load_file(name, ext) {
		Logger.log("[MentalBreakdown] boot: served %(_label)")
		return DBForeignFile.of_file(_path)
	}
}

var mb_settings = "mods/saves/mental_breakdown.json"
var mb_shaders = "mods/mental-breakdown/shaders/base_skin_glow.shaders"
var mb_templates = "mods/mental-breakdown/shaders/base_skin_glow.render_template_database"

if (!MentalBreakdownBoot.skin_glow_on(mb_settings)) {
	Logger.log("[MentalBreakdown] boot: Pattern + glow is off, game shaders untouched")
} else if (IO.info(mb_shaders) != "file" || IO.info(mb_templates) != "file") {
	Logger.log("[MentalBreakdown] boot: merged shader files missing, game shaders untouched")
} else {
	var shader_hook = DBManager.register_asset_hook("shaders/base", "shaders")
	shader_hook.wren_loader = MentalBreakdownLoader.new(mb_shaders, "shaders/base.shaders")

	var template_hook = DBManager.register_asset_hook("shaders/base", "render_template_database")
	template_hook.wren_loader = MentalBreakdownLoader.new(mb_templates, "shaders/base.render_template_database")

	Logger.log("[MentalBreakdown] boot: hooked shaders/base (shaders and render templates)")
}
