dofile(ModPath .. "core.lua")

local TDG = _G.TimelockDoorGlitch
if TDG._main_loaded then return end
TDG._main_loaded = true

local DOORS = {}
for name, radius in pairs({
	["units/pd2_dlc_red/props/red_prop_gate_thermal/red_prop_gate_thermal"] = 350,
	["units/pd2_dlc2/architecture/gov_c_int/gov_c_int_door_double"] = 350,
	["units/payday2/props/bnk_prop_vault_door_heavy/bnk_prop_vault_door_heavy"] = 400,
	["units/payday2/architecture/bnk/bnk_int_fence_gate"] = 350,
	["units/world/props/bank/vault/vault_door_set"] = 400,
	["units/world/props/bank/vault/vault_door_set_hidable/vault_door_set_hidable"] = 400,
}) do
	DOORS[Idstring(name):key()] = radius
end

local COLLISIONS = {}
for _, name in ipairs({
	"units/dev_tools/level_tools/collision/dev_collision_1m/dev_collision_1m",
	"units/dev_tools/level_tools/dev_collision/dev_collision_1x3m",
	"units/dev_tools/level_tools/dev_collision/dev_collision_4x3m",
	"units/dev_tools/level_tools/dev_collision/dev_collision_8x32m",
	"units/dev_tools/level_tools/dev_collision_1m_2",
	"units/dev_tools/level_tools/dev_collision_4m",
	"units/dev_tools/level_tools/dev_collision_10m",
}) do
	COLLISIONS[Idstring(name):key()] = true
end

local BLOCKER = Idstring("player_glitch_blocker"):key()

local function center(unit)
	local ok, oobb = pcall(unit.oobb, unit)
	return ok and oobb and oobb:center() or unit:position()
end

TDG._bodies = {}

local function add(self, unit, only)
	for i = 0, unit:num_bodies() - 1 do
		local body = unit:body(i)
		if body and (not only or body:name():key() == only) then
			self._bodies[#self._bodies + 1] = { unit = unit, body = body, enabled = body:enabled() }
		end
	end
end

function TDG:scan()
	self._bodies = {}
	local doors, collisions = {}, {}
	for _, unit in pairs(managers.worlddefinition._all_units or {}) do
		if alive(unit) then
			local key = unit:name():key()
			if DOORS[key] then
				doors[#doors + 1] = { unit = unit, pos = center(unit), radius = DOORS[key] }
				add(self, unit, BLOCKER)
			elseif COLLISIONS[key] then
				collisions[#collisions + 1] = unit
			end
		end
	end
	for _, unit in ipairs(collisions) do
		local pos = center(unit)
		for _, door in ipairs(doors) do
			if mvector3.distance(pos, door.pos) <= door.radius then
				add(self, unit)
				break
			end
		end
	end
	self._idle = #self._bodies == 0
	self:apply()
	self:log(#self._bodies .. " blocker bodies")
end

function TDG:apply()
	for _, e in ipairs(self._bodies) do
		if alive(e.unit) then
			local want = not self.enabled and e.enabled
			if e.body:enabled() ~= want then
				e.body:set_enabled(want)
			end
		end
	end
end

function TDG:status_text()
	if not self._scanned then
		return "Timelock glitch: map not scanned yet"
	elseif not self.enabled then
		return "Timelock glitch: INACTIVE"
	end
	return "Timelock glitch: ACTIVE, " .. #self._bodies .. " blocker(s) removed"
end

function TDG:notify(text)
	if managers.hud then
		pcall(managers.hud.show_hint, managers.hud, { text = text, time = 3 })
	end
	self:log(text)
end

ModKit.every("TimelockDoorGlitch", 0.5, function()
	if TDG._idle then
		return false
	end
	if not TDG._scanned then
		if Global.load_level and managers.worlddefinition and managers.player and managers.player:player_unit() then
			TDG._scanned = true
			TDG:scan()
		end
	elseif TDG.enabled then
		TDG:apply()
	end
end, "game")
