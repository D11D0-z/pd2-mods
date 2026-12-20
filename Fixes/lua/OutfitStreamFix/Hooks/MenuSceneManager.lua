local orig_clbk_mask_loaded = MenuSceneManager.clbk_mask_loaded

function MenuSceneManager:clbk_mask_loaded(data, mask_unit, ...)

	if not alive(mask_unit) then
		OutfitStreamFix:log("Skipped mask setup, the mask unit no longer exists")

		return
	end

	if data and data.character_unit ~= nil and not alive(data.character_unit) then
		OutfitStreamFix:log("Skipped mask setup, the character wearing it no longer exists")

		return
	end

	return orig_clbk_mask_loaded(self, data, mask_unit, ...)
end
