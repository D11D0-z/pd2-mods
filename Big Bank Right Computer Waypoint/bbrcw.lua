BBRCW = BBRCW or {}
local M = BBRCW

if not M.PC_POSITIONS then
	M.WAYPOINT = "CorrectPCWaypoint"
	M.VANILLA_WAYPOINTS = { [104653] = true, [101674] = true }
	M.RANDOM_ID = 103246
	M.PC_POSITIONS = {
		staff_computer_the_one001 = Vector3(2725.0, 1439.0, -923.0),
		staff_computer_the_one002 = Vector3(2072.0, 1443.0, -922.772),
		staff_computer_the_one003 = Vector3(1966.0, 1343.0, -922.772),
		staff_computer_the_one004 = Vector3(1575.0, 1450.0, -923.0),
		staff_computer_the_one005 = Vector3(2532.0, 1817.0, -922.772),
		staff_computer_the_one006 = Vector3(2471.0, 1847.0, -923.0),
		staff_computer_the_one007 = Vector3(1840.0, 1796.0, -922.772),
		staff_computer_the_one008 = Vector3(1736.0, 1784.0, -922.772),
		staff_computer_the_one009 = Vector3(1093.0, 1251.0, -522.772),
		staff_computer_the_one010 = Vector3(1288.0, 1247.0, -522.772),
		staff_computer_the_one011 = Vector3(1883.0, 1392.0, -522.762),
		staff_computer_the_one012 = Vector3(1885.13, 1592.08, -522.762),
		staff_computer_the_one013 = Vector3(2344.0, 1613.0, -522.762),
		staff_computer_the_one014 = Vector3(2346.3, 1428.81, -522.762),
		staff_computer_the_one015 = Vector3(2761.55, 1236.39, -522.772),
		staff_computer_the_one016 = Vector3(2910.0, 1748.0, -522.772),
		staff_computer_the_one017 = Vector3(2918.6, 1248.96, -522.772)
	}

	local function element(id)
		return managers.mission and managers.mission:get_element_by_id(id)
	end

	local function pc_name(id)
		local e = element(id)
		local name = e and e._editor_name
		return M.PC_POSITIONS[name] and name or nil
	end

	function M.is_big()
		return Global.level_data and Global.level_data.level_id == "big"
	end

	function M.find_on_host()
		if not Network:is_server() then return nil end
		local random = element(M.RANDOM_ID)
		if not (random and random._unused_randoms) then return nil end
		local chosen = random._values.on_executed and random._values.on_executed[1]
		return chosen and pc_name(chosen.id)
	end

	function M.on_synced_element(id)
		if M.correct_name or not M.is_big() then return end
		local children = M.children
		if not children then
			local random = element(M.RANDOM_ID)
			local list = random and (random._original_on_executed or random._values.on_executed)
			if not list then return end
			children = {}
			for _, data in ipairs(list) do children[data.id] = true end
			M.children = children
		end
		if not children[id] then return end
		M.correct_name = pc_name(id)
		if M.correct_name then
			log("[BBRCW] correct computer (synced): " .. M.correct_name)
			if M.pending then M.show(M.pending) end
		end
	end

	function M.show(vanilla_id)
		local name = M.correct_name or M.find_on_host()
		if not name then
			M.pending = vanilla_id
			log("[BBRCW] waypoint " .. tostring(vanilla_id) .. " shown, correct computer not known yet")
			return
		end
		log("[BBRCW] showing correct computer: " .. name)
		M.correct_name, M.pending = name, nil
		managers.hud:remove_waypoint(vanilla_id)
		managers.hud:add_waypoint(M.WAYPOINT, { present_timer = 0, icon = "pd2_computer", state = "sneak_present", distance = true, position = M.PC_POSITIONS[name] })
	end
end

if RequiredScript == "lib/managers/hudmanager" then
	Hooks:PostHook(HUDManager, "add_waypoint", "BigBankRightComputerWaypoint__HUDManager.add_waypoint__post", function(self, id)
		if M.VANILLA_WAYPOINTS[id] and M.is_big() then M.show(id) end
	end)
	Hooks:PostHook(HUDManager, "remove_waypoint", "BigBankRightComputerWaypoint__HUDManager.remove_waypoint__post", function(self, id)
		if M.VANILLA_WAYPOINTS[id] and M.is_big() then
			if M.pending == id then M.pending = nil end
			managers.hud:remove_waypoint(M.WAYPOINT)
		end
	end)
elseif RequiredScript == "lib/managers/missionmanager" then
	Hooks:PreHook(MissionManager, "client_run_mission_element", "BigBankRightComputerWaypoint__MissionManager.client_run_mission_element__pre", function(self, id)
		M.on_synced_element(id)
	end)
end
