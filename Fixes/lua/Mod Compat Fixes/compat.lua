local function from(fn, needle)
	local info = type(fn) == "function" and debug.getinfo(fn, "S")
	return info and info.source and info.source:gsub("\\", "/"):find(needle, 1, true) ~= nil
end

if RequiredScript == "lib/units/enemies/cop/actions/lower_body/copactionwalk" then
	local current = CopActionWalk._init
	if CopActionWalk.itr_prepare_for_upcoming_navlink and current and not from(current, "/Iter/lua/") and not CopActionWalk._compat_iter_init then
		CopActionWalk._compat_iter_init = true
		function CopActionWalk:_init()
			local nav_path = self._nav_path
			if nav_path and not nav_path[2] then
				local desc = self._action_desc
				if (desc.path_simplified and desc.persistent) or not managers.groupai:state():enemy_weapons_hot() then
					table.insert(nav_path, 1, mvector3.copy(self._common_data.pos))
				end
			end
			local result = current(self)
			if result and self._sync then
				self:itr_prepare_for_upcoming_navlink()
			end
			return result
		end
		log("[ModCompat] re-applied Iter's CopActionWalk:_init over " .. tostring(debug.getinfo(current, "S").short_src))
	end

elseif RequiredScript == "lib/units/beings/player/states/playerstandard" then
	local current = PlayerStandard._check_action_melee
	local mm = PlayerStandard._pd3ms_wrapped_vault_blocks_melee or PlayerStandard._advmov_pd3_wrapped_vault_blocks_melee
	if mm and current and not from(current, "ModernMovement") and not PlayerStandard._compat_mm_melee then
		PlayerStandard._compat_mm_melee = true
		PlayerStandard._check_action_melee = function(self, t, input, ...)
			if self._pd3ms_vaulting then
				return input and (input.btn_melee_press or input.btn_melee_state or input.btn_melee_release) and true or false
			end
			return current(self, t, input, ...)
		end
		log("[ModCompat] re-applied ModernMovement's no-melee-while-vaulting over " .. tostring(debug.getinfo(current, "S").short_src))
	end
end
