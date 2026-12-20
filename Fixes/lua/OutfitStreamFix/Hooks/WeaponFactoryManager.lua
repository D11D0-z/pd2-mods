local orig_clbk = WeaponFactoryManager.clbk_part_unit_loaded

function WeaponFactoryManager:clbk_part_unit_loaded(task_data, status, u_type, u_name, ...)
	if type(task_data) ~= "table" or not self._async_load_tasks then
		return
	end

	if task_data.spawn and self._async_load_tasks[task_data] then

		for part_id, part in pairs(task_data.parts or {}) do
			if part.link_to_unit ~= nil and not alive(part.link_to_unit) then
				OutfitStreamFix:log("Dropped load task: carrier unit for '" ..
					tostring(part_id) .. "' no longer exists")

				self._async_load_tasks[task_data] = nil

				return
			end
		end
	end

	return orig_clbk(self, task_data, status, u_type, u_name, ...)
end

local orig_spawn_link = WeaponFactoryManager._spawn_and_link_unit

function WeaponFactoryManager:_spawn_and_link_unit(u_name, a_obj, third_person, link_to_unit, ...)
	if link_to_unit ~= nil and not alive(link_to_unit) then
		OutfitStreamFix:log("WARNING: _spawn_and_link_unit with a dead carrier unit, '" ..
			tostring(u_name) .. "' is about to crash")
	end

	return orig_spawn_link(self, u_name, a_obj, third_person, link_to_unit, ...)
end

local orig_disassemble = WeaponFactoryManager.disassemble

function WeaponFactoryManager:disassemble(parts, ...)
	local res = orig_disassemble(self, parts, ...)

	if type(parts) == "table" then
		for part_id in pairs(parts) do
			parts[part_id] = nil
		end
	end

	return res
end
