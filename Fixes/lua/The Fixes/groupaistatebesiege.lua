TheFixesPreventer = TheFixesPreventer or {}
local check_unit_types = not TheFixesPreventer.crash_no_unit_type_aistatebesiege
local perf_gr_spwn_orig = GroupAIStateBesiege._perform_group_spawning
function GroupAIStateBesiege:_perform_group_spawning(spawn_task, ...)
	local spawn_points = spawn_task.spawn_group.spawn_pts
	for i = #spawn_points, 1, -1 do
		local sp_data = spawn_points[i]
		local data = sp_data and sp_data.mission_element
		if not (data and data.produce) then
			table.remove(spawn_points, i)
		end
	end

	if check_unit_types then
		for u_type_name, spawn_info in pairs(spawn_task.units_remaining) do
			local category = tweak_data.group_ai.unit_categories[u_type_name]
			if category and category.unit_types then
				local u = category.unit_types[tweak_data.levels:get_ai_group_type()]
				if not u then
					spawn_task.units_remaining[u_type_name] = nil
				end
			else
				spawn_task.units_remaining[u_type_name] = nil
			end
		end
	end

	return perf_gr_spwn_orig(self, spawn_task, ...)
end
