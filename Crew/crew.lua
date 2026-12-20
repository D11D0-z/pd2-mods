local CBO = rawget(_G, "CrewBoostsOnline")
if not CBO then
	CBO = {
		CREW_SIZE = 3,
		PLAYER_ABILITIES = { crew_interact = true, crew_scavenge = true, crew_ai_cable_ties = true },
		HOST_ONLY_BOOSTS = { crew_add_concealment = true },
		CABLE_TIES_CLBK_ID = "CrewBoostsOnline:cable_ties"
	}
	rawset(_G, "CrewBoostsOnline", CBO)
end

if (RequiredScript and RequiredScript:lower()) ~= "lib/managers/playermanager" or PlayerManager._cbo_hooked then
	return
end
PlayerManager._cbo_hooked = true
CBO.active = Global.load_level and true or false

local function read_crew()
	local bm = managers and managers.blackmarket
	local td = tweak_data and tweak_data.upgrades
	local team_values = td and td.values and td.values.team
	if not (bm and bm._global and team_values) then return nil end

	local crew = { boosts = {}, abilities = {}, names = {} }
	local skill_defs, ability_defs = td.crew_skill_definitions or {}, td.crew_ability_definitions or {}
	local size = rawget(_G, "CriminalsManager") and CriminalsManager.MAX_NR_TEAM_AI or CBO.CREW_SIZE
	local selected = bm._global._selected_henchmen or {}
	local hosting = not (rawget(_G, "Network") and Network.is_server) or Network:is_server()

	for i = 1, size do
		local loadout = selected[i]
		local skill, ability = loadout and loadout.skill, loadout and loadout.ability
		if skill and skill_defs[skill] and (not bm.verify_has_crew_skill or bm:verify_has_crew_skill(skill)) then
			for _, u in ipairs(skill_defs[skill].upgrades or {}) do
				local values = u.category == "team" and team_values[u.upgrade]
				if values and values[1] ~= nil and (hosting or not CBO.HOST_ONLY_BOOSTS[u.upgrade]) then
					crew.boosts[u.upgrade] = values[1]
				end
			end
			crew.names[#crew.names + 1] = skill
		end
		if ability and ability_defs[ability] and CBO.PLAYER_ABILITIES[ability]
			and (not bm.verify_has_crew_ability or bm:verify_has_crew_ability(ability)) then
			local values = team_values[ability]
			if values and type(values[1]) == "table" then
				crew.abilities[ability] = true
				crew.names[#crew.names + 1] = ability
			end
		end
	end
	return crew
end

function CBO.crew()
	if CBO._crew == nil then
		local ok, crew = pcall(read_crew)
		if ok and crew then
			CBO._crew = crew
			log("[CrewBoostsOnline] your crew counts in this heist: " .. (#crew.names > 0 and table.concat(crew.names, ", ") or "no boosts or player abilities in your crew loadouts"))
		elseif not ok then
			CBO._crew = false
			log("[CrewBoostsOnline] could not read the crew loadouts: " .. tostring(crew))
		end
	end
	return CBO._crew or nil
end

local function real_team(pm)
	local up = pm._global and pm._global.upgrades
	return up and up.team
end

local function crew_boost(pm, upgrade)
	local crew = CBO._crew
	if crew == nil then crew = CBO.crew() end
	local value = crew and crew.boosts[upgrade] or nil
	if value ~= nil then
		local team = real_team(pm)
		if not (team and team[upgrade]) then return value end
	end
end

local orig_upgrade_value = PlayerManager.upgrade_value
function PlayerManager:upgrade_value(category, upgrade, default)
	if category == "team" and CBO.active then
		local value = crew_boost(self, upgrade)
		if value ~= nil then return value end
	end
	return orig_upgrade_value(self, category, upgrade, default)
end

local orig_has_category_upgrade = PlayerManager.has_category_upgrade
function PlayerManager:has_category_upgrade(category, upgrade)
	if category == "team" and CBO.active and crew_boost(self, upgrade) ~= nil then return true end
	return orig_has_category_upgrade(self, category, upgrade)
end

local orig_crew_ability_upgrade_value = PlayerManager.crew_ability_upgrade_value
function PlayerManager:crew_ability_upgrade_value(upgrade, default)
	if CBO.active then
		local crew = CBO._crew
		if crew == nil then crew = CBO.crew() end
		if crew and crew.abilities[upgrade] then
			local values = tweak_data.upgrades.values.team[upgrade]
			local team = real_team(self)
			local per_crew = values and (values[team and team[upgrade] or 1] or values[1])
			local value = type(per_crew) == "table" and (per_crew[CBO.CREW_SIZE] or per_crew[#per_crew])
			if value ~= nil then return value end
		end
	end
	return orig_crew_ability_upgrade_value(self, upgrade, default)
end

local function bot_ties_pending(enemy, id)
	return enemy and enemy.is_clbk_registered and enemy:is_clbk_registered(id)
end

local function clbk_cable_ties()
	local pm = managers.player
	if not pm or pm._added_bot_boost_ties or bot_ties_pending(managers.enemy, "PlayerManager:crew_ai_cable_ties") then return end
	local ok, err = pcall(pm._clbk_crew_ai_cable_ties, pm)
	if not ok then log("[CrewBoostsOnline] could not hand out the cable ties: " .. tostring(err)) end
end

local orig_spawned_player = PlayerManager.spawned_player
function PlayerManager:spawned_player(id, unit, ...)
	local result = orig_spawned_player(self, id, unit, ...)
	if id == 1 and CBO.active then
		local crew, enemy = CBO.crew(), managers.enemy
		if crew and crew.abilities.crew_ai_cable_ties and not self._added_bot_boost_ties and enemy and enemy.add_delayed_clbk
			and self._clbk_crew_ai_cable_ties and not bot_ties_pending(enemy, CBO.CABLE_TIES_CLBK_ID) then
			enemy:add_delayed_clbk(CBO.CABLE_TIES_CLBK_ID, clbk_cable_ties, TimerManager:game():time() + 1.5)
		end
	end
	return result
end
