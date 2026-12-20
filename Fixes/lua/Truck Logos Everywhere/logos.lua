if _G.TruckLogosEverywhere then
	return
end

local TLE = {}
_G.TruckLogosEverywhere = TLE

local TRUCK_NAMES = {
	Idstring("units/payday2/vehicles/str_vehicle_truck_boxvan_eday/str_vehicle_truck_boxvan_eday"),
	Idstring("units/payday2/vehicles/str_vehicle_truck_boxvan_anim_eday/str_vehicle_truck_boxvan_anim_eday")
}
local TRUCKS = {}

for _, name in ipairs(TRUCK_NAMES) do
	TRUCKS[name:key()] = true
end

local ids_unit = Idstring("unit")

local function trucks_loaded()
	local level = Global.level_data and Global.level_data.level_id

	if type(level) == "string" and string.find(level, "^election_day") then
		return true
	end

	for _, name in ipairs(TRUCK_NAMES) do
		if PackageManager:has(ids_unit, name) then
			return true
		end
	end

	return false
end
local LOGOS = {
	Idstring("g_decal_1_avalon"),
	Idstring("g_decal_2_kranich"),
	Idstring("g_decal_3_omni"),
	Idstring("g_decal_4_hefty")
}
local WAIT_FOR_MISSION = 20
local SETTLE = 3
local CHECK_EVERY = 1

local start_t, logo_seen_t

local function logo_of(unit)
	for i, name in ipairs(LOGOS) do
		local obj = unit:get_object(name)

		if obj and obj:visibility() then
			return i
		end
	end
end

local function colour_of(unit)
	local mc = unit:material_config()
	return mc and mc:key() or "?"
end

local function trucks()
	local list = {}

	for _, unit in ipairs(World:find_units_quick("all")) do
		if alive(unit) and TRUCKS[unit:name():key()] and unit:damage() then
			list[#list + 1] = unit
		end
	end

	return list
end

local function apply(list)
	local used = {}

	for _, unit in ipairs(list) do
		local logo = logo_of(unit)

		if logo then
			used[colour_of(unit) .. "#" .. logo] = true
		end
	end

	local given, skipped = 0, 0

	for _, unit in ipairs(list) do
		if not logo_of(unit) then
			local colour = colour_of(unit)
			local allowed = {}

			for i = 1, #LOGOS do
				if not used[colour .. "#" .. i] then
					allowed[#allowed + 1] = i
				end
			end

			if #allowed > 0 then
				local pick = allowed[math.random(#allowed)]
				local ok = pcall(function()
					unit:damage():run_sequence_simple("var_set_decal_" .. pick)
				end)

				if ok and logo_of(unit) then
					given = given + 1
				else
					skipped = skipped + 1
				end
			else
				skipped = skipped + 1
			end
		end
	end

	log("[TruckLogos] " .. tostring(Global.level_data and Global.level_data.level_id) .. ": " .. #list .. " trucks, logos added to " .. given .. ", left blank " .. skipped)
end

local function in_heist()
	local gsm = game_state_machine
	local state = gsm and gsm:current_state_name()

	return state and state ~= "ingame_waiting_for_players" and state ~= "ingame_waiting_for_respawn" and string.find(state, "^ingame") ~= nil
end

ModKit.every("TruckLogosEverywhere", CHECK_EVERY, function(t)
	if not in_heist() then
		return
	end

	if not start_t then
		start_t = t

		local ok, loaded = pcall(trucks_loaded)

		if ok and not loaded then
			return false
		end
	end

	local ok, list = pcall(trucks)

	if not ok then
		return false
	end

	if #list == 0 then
		if t - start_t > WAIT_FOR_MISSION then
			return false
		end

		return
	end

	if not logo_seen_t then
		for _, unit in ipairs(list) do
			if logo_of(unit) then
				logo_seen_t = t
				break
			end
		end
	end

	if logo_seen_t and t - logo_seen_t >= SETTLE or t - start_t >= WAIT_FOR_MISSION then
		pcall(apply, list)
		return false
	end
end, "game")
