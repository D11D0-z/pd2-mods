if PlayerStandard._mm_slide_stance_fix then
	return
end
PlayerStandard._mm_slide_stance_fix = true

local MM = _G.ModernMovement or {}
_G.ModernMovement = MM

local function restore_data_list(data)
	for _, d in ipairs(data or {}) do
		if d.shoulders then
			d.shoulders.translation = d.translation
			d.shoulders.rotation = d.rotation
		end
	end
end

local orig_apply = PlayerStandard._modernmovement_apply_slide_viewmodel_stance
if orig_apply then
	function PlayerStandard:_modernmovement_apply_slide_viewmodel_stance(...)
		local r = orig_apply(self, ...)
		MM._slide_stance_patch = self._modernmovement_slide_viewmodel_restore
		return r
	end
end

local orig_restore = PlayerStandard._modernmovement_restore_slide_viewmodel_stance
if orig_restore then
	function PlayerStandard:_modernmovement_restore_slide_viewmodel_stance(...)
		if self._modernmovement_slide_viewmodel_restore and MM._slide_stance_patch == self._modernmovement_slide_viewmodel_restore then
			MM._slide_stance_patch = nil
		end
		return orig_restore(self, ...)
	end
end

function MM.undo_slide_stance_patch()
	if MM._slide_stance_patch then
		restore_data_list(MM._slide_stance_patch)
		MM._slide_stance_patch = nil
	end
end

Hooks:PreHook(PlayerStandard, "exit", "mm_slide_stance_exit_cleanup", function(self)
	if self._is_sliding and self._cancel_slide then
		self:_cancel_slide(1)
	elseif self._modernmovement_slide_viewmodel_restore then
		self:_modernmovement_restore_slide_viewmodel_stance()
	end
	MM.undo_slide_stance_patch()
end)

Hooks:PreHook(PlayerStandard, "enter", "mm_slide_stance_enter_cleanup", function(self)
	if not self._is_sliding then
		MM.undo_slide_stance_patch()
	end
end)
