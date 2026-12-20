TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.tank_remove_recoil_anim then

	local origfunc = CopActionShoot.update
	function CopActionShoot:update(...)
		if self._unit:base():has_tag('tank') and self._ext_anim then
			self._ext_anim.base_no_recoil = true
		end
		if self._weapon_base then
			origfunc(self, ...)
		end
	end
else
	local origfunc = CopActionShoot.update
	function CopActionShoot:update(...)
		if self._weapon_base then
			origfunc(self, ...)
		end
	end
end
