if not MenuArmourBase or MenuArmourBase._fs_destroy_hooked then
	return
end

MenuArmourBase._fs_destroy_hooked = true

local function skip_visuals() end

local orig_destroy = MenuArmourBase.destroy

function MenuArmourBase:destroy(...)

	self.update_character_visuals = skip_visuals

	return orig_destroy(self, ...)
end
