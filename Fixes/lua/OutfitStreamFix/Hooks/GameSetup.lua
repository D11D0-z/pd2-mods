local OutfitStreamFix = _G.OutfitStreamFix

if not OutfitStreamFix._gamesetup_hooked then
	OutfitStreamFix._gamesetup_hooked = true

	local orig_init_game = GameSetup.init_game

	function GameSetup:init_game(...)
		OutfitStreamFix:load_step("init_game: level " .. tostring(Global.level_data and Global.level_data.level))

		local gsm = orig_init_game(self, ...)

		OutfitStreamFix:load_step("init_game done")

		return gsm
	end

	local orig_init_finalize = GameSetup.init_finalize

	function GameSetup:init_finalize(...)
		OutfitStreamFix:load_step("init_finalize")

		local result = orig_init_finalize(self, ...)

		OutfitStreamFix:load_step("init_finalize done")

		return result
	end
end
