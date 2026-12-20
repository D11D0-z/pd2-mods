-- StatTrak core: settings, saved kill counts, kill attribution and the
-- on-gun counter display. Every hook file runs this once through
-- dofile(ModPath .. 'lua/core.lua').

if StatTrak then return end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

StatTrak = {}
local ST = StatTrak

ST.mod_path = ModPath
ST.PART_ID = 'wpn_fps_upg_stattrak'
ST.PART_TYPE = 'stattrak'
ST.DUMMY_UNIT = 'units/payday2/weapons/wpn_upg_dummy/wpn_upg_dummy'
ST.ICON_PATH = 'guis/textures/pd2/blackmarket/icons/mods/' .. ST.PART_ID
ST.kills_path = SavePath .. 'stattrak_kills.json'
ST.settings_path = SavePath .. 'stattrak_settings.json'
ST.positions_path = SavePath .. 'stattrak_positions.json'
ST.CATEGORIES = { 'primaries', 'secondaries' }

ST.DEFAULT_SETTINGS = {
	seed_from_stats = true, -- new counters start from the game's lifetime kills with that gun type
	side = 1,               -- 1 = left side of the gun (the side you see in first person), 2 = right, 3 = both
	flip = false,           -- mirror the text if it reads backwards
	offset_side = 0.8,      -- cm out from the charm mount point
	offset_forward = 0,     -- cm along the barrel (negative = towards the stock)
	offset_up = -0.4,       -- cm up (negative = down)
	size = 1,               -- panel scale (1 = 3.6 x 1.1 cm)
	housing = true,         -- metal housing around the screen
	debug = false,          -- log every counted kill
}

ST.settings = {}
for k, v in pairs(ST.DEFAULT_SETTINGS) do ST.settings[k] = v end

ST.data = { version = 1, weapons = {} } -- weapons["primaries_3"] = { weapon_id = 'amcar', kills = 12 }
ST.positions = {}                       -- weapon_id -> { offset_side = .., offset_forward = .., offset_up = .., size = .., side = .., flip = .. }

ST._displays = {}  -- weapon base -> display record
ST._dirty = false
ST._next_save = 0
ST._last_viewed = nil

function ST:log(...)
	local parts = {}
	for i = 1, select('#', ...) do parts[#parts + 1] = tostring(select(i, ...)) end
	log('[StatTrak] ' .. table.concat(parts, ' '))
end

---------------------------------------------------------------------------
-- Files
---------------------------------------------------------------------------

local read_json = ModKit.read_json
local write_json = ModKit.write_json

function ST:load()
	local s = read_json(self.settings_path)
	if s then
		for k, v in pairs(s) do
			if self.DEFAULT_SETTINGS[k] ~= nil and type(v) == type(self.DEFAULT_SETTINGS[k]) then
				self.settings[k] = v
			end
		end
	end

	local d = read_json(self.kills_path)
	if d and type(d.weapons) == 'table' then
		self.data = d
	end

	local p = read_json(self.positions_path)
	if p then self.positions = p end
end

function ST:save_settings()
	write_json(self.settings_path, self.settings)
end

function ST:save_kills()
	if write_json(self.kills_path, self.data) then
		self._dirty = false
	end
end

function ST:mark_dirty()
	self._dirty = true
end

ST:load()

-- Icon for the attachment in the weapon customization menu.
if DB and DB.create_entry then
	local icon_file = ST.mod_path .. 'assets/stattrak_icon.dds'
	if SystemFS and SystemFS:exists(icon_file) then
		DB:create_entry(Idstring('texture'), Idstring(ST.ICON_PATH), icon_file)
	end
end

---------------------------------------------------------------------------
-- Counters
---------------------------------------------------------------------------

local function crafted_slot(category, slot)
	if not managers.blackmarket or not slot then return nil end
	return managers.blackmarket:get_crafted_category_slot(category, slot)
end

function ST:key(category, slot)
	return category .. '_' .. tostring(slot)
end

-- Lifetime kills the game itself has recorded for this gun type.
function ST:vanilla_kills(weapon_id)
	if not self.settings.seed_from_stats then return 0 end
	local stats = managers.statistics and managers.statistics._global
	local entry = stats and stats.killed_by_weapon and stats.killed_by_weapon[weapon_id]
	return entry and tonumber(entry.count) or 0
end

-- The counter for one weapon slot. A new counter is made when the slot holds
-- a different gun than the saved one (the old gun was sold or replaced).
function ST:entry(category, slot)
	local crafted = crafted_slot(category, slot)
	if not crafted then return nil end

	local key = self:key(category, slot)
	local e = self.data.weapons[key]

	if type(e) ~= 'table' or e.weapon_id ~= crafted.weapon_id then
		e = {
			weapon_id = crafted.weapon_id,
			kills = self:vanilla_kills(crafted.weapon_id),
		}
		self.data.weapons[key] = e
		self:mark_dirty()
	end

	return e
end

function ST:kills(category, slot)
	local e = self:entry(category, slot)
	return e and tonumber(e.kills) or 0
end

function ST:forget_slot(category, slot)
	local key = self:key(category, slot)
	if self.data.weapons[key] then
		self.data.weapons[key] = nil
		self:mark_dirty()
	end
end

---------------------------------------------------------------------------
-- Kill attribution
---------------------------------------------------------------------------

local function is_melee(data)
	if data.variant == 'melee' then return true end
	local melee = tweak_data.blackmarket and tweak_data.blackmarket.melee_weapons
	return data.weapon_id and melee and melee[data.weapon_id] and true or false
end

-- Weapon id (e.g. 'amcar', 'x_g17', 'gre_m79') of the gun behind a kill, or
-- nil for kills that aren't from a gun (melee, grenades, trip mines...).
function ST:weapon_id_from_kill(data)
	if data.is_molotov then return nil end

	if is_melee(data) then
		-- Bashing with the gun counts for that gun; knives, fists etc. don't.
		local bash = data.name_id == 'weapon' or data.weapon_id == 'weapon'
		local unit = data.weapon_unit
		if bash and alive(unit) and unit:base() and unit:base()._name_id then
			return unit:base()._name_id
		end
		return nil
	end

	local unit = data.weapon_unit

	if alive(unit) then
		local base = unit:base()
		if not base then return nil end

		-- Arrows, launcher grenades, rockets: credit the gun that fired them.
		if base.projectile_entry then
			local weapon_unit = base.weapon_unit and base:weapon_unit()
			if alive(weapon_unit) and weapon_unit:base() then
				local wb = weapon_unit:base()
				return wb._name_id or (wb.get_name_id and wb:get_name_id())
			end

			local entry = base:projectile_entry()
			local projectile = tweak_data.blackmarket.projectiles and tweak_data.blackmarket.projectiles[entry]
			if projectile and not projectile.throwable then
				return projectile.weapon_id
			end

			return nil
		end

		-- Guns (including akimbo, saws, underbarrels: _name_id is the host gun,
		-- get_name_id() would give the underbarrel's own id).
		if base._name_id then return base._name_id end
		if base.get_name_id then return base:get_name_id() end

		return nil
	end

	-- Fire/poison damage over time only carries the weapon id.
	return data.weapon_id
end

-- Called from StatisticsManager:killed, which the game calls once for every
-- kill the local player makes (cops, specials, guards, civilians, anything).
-- Runs before the game adds the kill to its own stats so a brand new
-- counter is seeded with the count from before this kill.
function ST:on_local_kill(data)
	if type(data) ~= 'table' then return end

	local weapon_id = self:weapon_id_from_kill(data)
	if not weapon_id then
		if self.settings.debug then self:log('not a gun kill:', data.name, data.variant) end
		return
	end

	for _, category in ipairs(self.CATEGORIES) do
		local slot = managers.blackmarket:equipped_weapon_slot(category)
		local crafted = crafted_slot(category, slot)

		if crafted and crafted.weapon_id == weapon_id then
			local e = self:entry(category, slot)
			e.kills = (tonumber(e.kills) or 0) + 1
			self:mark_dirty()
			self:refresh_text(category, slot)

			if self.settings.debug then
				self:log('kill', data.name, data.variant, weapon_id, category, slot, '->', e.kills)
			end

			return
		end
	end

	if self.settings.debug then self:log('kill with a gun that is not equipped:', weapon_id) end
end

---------------------------------------------------------------------------
-- Which counter a weapon unit shows
---------------------------------------------------------------------------

function ST:has_part(base)
	return base and type(base._blueprint) == 'table' and table.contains(base._blueprint, self.PART_ID)
end

function ST:remember_viewed(category, slot)
	self._last_viewed = { category = category, slot = slot }
end

function ST:slot_for_weapon(base)
	local weapon_id = base._name_id
	if not weapon_id then return nil end

	local user = base._setup and base._setup.user_unit

	if alive(user) then
		-- Only the local player's own guns; other players' guns are not synced.
		if managers.player and user == managers.player:player_unit() then
			local category = base:selection_index() == 2 and 'primaries' or 'secondaries'
			return category, managers.blackmarket:equipped_weapon_slot(category)
		end
		return nil
	end

	-- Menu: the gun being previewed/customized, else the equipped one.
	local v = self._last_viewed
	if v then
		local crafted = crafted_slot(v.category, v.slot)
		if crafted and crafted.weapon_id == weapon_id then
			return v.category, v.slot
		end
	end

	for _, category in ipairs(self.CATEGORIES) do
		local slot = managers.blackmarket and managers.blackmarket:equipped_weapon_slot(category)
		local crafted = crafted_slot(category, slot)
		if crafted and crafted.weapon_id == weapon_id then
			return category, slot
		end
	end
end

---------------------------------------------------------------------------
-- On-gun display
---------------------------------------------------------------------------

local ORANGE = Color(1, 0.55, 0.1)
local DIM_ORANGE = Color(1, 0.35, 0.18, 0.05)
local PANEL_W, PANEL_H = 360, 110       -- gui pixels
local WORLD_W, WORLD_H = 3.6, 1.1       -- cm at size 1

local IDS_A_BODY = Idstring('a_body')
local IDS_A_CHARM = Idstring('a_charm')

function ST:position_for(weapon_id)
	local pos = {}
	for k, v in pairs(self.settings) do pos[k] = v end
	local own = self.positions[weapon_id]
	if type(own) == 'table' then
		for k, v in pairs(own) do
			if pos[k] ~= nil and type(v) == type(pos[k]) then pos[k] = v end
		end
	end
	return pos
end

local function count_text(n)
	return string.format('%06d', math.max(0, math.floor(n or 0)))
end

function ST:_build_panel(panel, kills)
	panel:rect({ name = 'bg', color = Color(0.92, 0.04, 0.04, 0.04), layer = 0 })
	panel:rect({ name = 'edge', color = DIM_ORANGE, h = 4, layer = 1 })
	panel:text({
		name = 'label',
		text = 'StatTrak',
		font = tweak_data.menu.pd2_medium_font,
		font_size = 26,
		color = ORANGE,
		x = 14, y = 8,
		layer = 2,
	})
	panel:text({
		name = 'unit',
		text = 'CONFIRMED KILLS',
		font = tweak_data.menu.pd2_small_font,
		font_size = 18,
		color = DIM_ORANGE:with_alpha(1),
		align = 'right',
		x = 0, y = 12, w = PANEL_W - 14,
		layer = 2,
	})
	panel:text({
		name = 'count',
		text = count_text(kills),
		font = tweak_data.menu.pd2_large_font,
		font_size = 58,
		color = ORANGE,
		align = 'center',
		x = 0, y = 38, w = PANEL_W, h = 66,
		layer = 2,
	})
end

-- Housing around the screen, made of flat coloured panels (no model file
-- needed): a bezel frame, four walls going back towards the gun, four
-- screws and a mounting plate. Shades differ per face to fake lighting.
local HOUSING = {
	bezel = 0.22,  -- frame width around the screen, cm
	depth = 0.75,  -- how far the housing reaches back towards the gun, cm
	lift = 0.07,   -- frame sits this far in front of the screen (recessed screen)
	screw = 0.13,
}

local function grey(v) return Color(v, v, v * 1.05) end

function ST:_build_housing(gui, obj, workspaces, c, out, along, up, size, offset_side)
	local W, H = WORLD_W * size, WORLD_H * size
	local b, D, e = HOUSING.bezel * size, HOUSING.depth * size, HOUSING.lift * size
	local W2, H2 = W + 2 * b, H + 2 * b

	local function face(center, u, v, color)
		local ws = gui:create_linked_workspace(8, 8, obj, center - u * 0.5 - v * 0.5, u, v)
		ws:panel():rect({ color = color })
		table.insert(workspaces, ws)
	end

	local front = c + out * e
	-- Bezel: four strips around the screen.
	face(front + up * ((H + b) / 2), along * W2, up * -b, grey(0.2))
	face(front - up * ((H + b) / 2), along * W2, up * -b, grey(0.14))
	face(front + along * ((W + b) / 2), along * b, up * -H, grey(0.17))
	face(front - along * ((W + b) / 2), along * b, up * -H, grey(0.17))
	-- Inner lip between the frame and the recessed screen.
	local lip = c + out * (e / 2)
	face(lip + up * (H / 2), along * W, out * e, grey(0.08))
	face(lip - up * (H / 2), along * W, out * e, grey(0.3))

	-- Walls back towards the gun.
	local mid = c + out * (e - D / 2)
	face(mid + up * (H2 / 2), along * W2, out * -D, grey(0.28))
	face(mid - up * (H2 / 2), along * W2, out * -D, grey(0.07))
	face(mid + along * (W2 / 2), out * D, up * -H2, grey(0.12))
	face(mid - along * (W2 / 2), out * D, up * -H2, grey(0.12))

	-- Screws in the frame corners.
	local sc = HOUSING.screw * size
	local sx, sy = W / 2 + b / 2, H / 2 + b / 2
	for _, p in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		face(front + out * (0.01 * size) + along * (p[1] * sx) + up * (p[2] * sy), along * sc, up * -sc, grey(0.05))
	end

	-- Mounting plate from the back of the housing into the gun.
	local back = e - D
	local reach = math.max(0, offset_side + back)
	if reach > 0 then
		face(c + out * (back - reach / 2), along * (W * 0.55), out * reach, grey(0.1))
	end
end

function ST:remove_display(base)
	local d = self._displays[base]
	if not d then return end
	for _, ws in ipairs(d.workspaces or {}) do
		if alive(ws) then pcall(d.gui.destroy_workspace, d.gui, ws) end
	end
	self._displays[base] = nil
end

function ST:create_display(base, category, slot)
	local unit = base._unit
	if not alive(unit) then return end

	-- Axes come from the gun's body; the position from where a charm would
	-- hang: our part's own (dummy) unit, which the game attaches at the
	-- weapon's charm point (with any per-weapon charm overrides).
	local body = unit:get_object(IDS_A_BODY) or unit:orientation_object()
	local part = base._parts and base._parts[self.PART_ID]
	local obj
	if part and alive(part.unit) then
		obj = part.unit:orientation_object()
	end
	obj = obj or unit:get_object(IDS_A_CHARM) or body

	local pos = self:position_for(base._name_id)
	local rot = body:rotation()
	local rx, ry, rz = rot:x(), rot:y(), rot:z()

	-- Weapon space: y = along the barrel, z = up, x = right.
	local size = math.max(0.1, pos.size or 1)
	local signs = pos.side == 1 and { -1 } or pos.side == 2 and { 1 } or { -1, 1 }

	-- Charm point clearly on one side of the gun: face out from that side.
	if obj ~= body and #signs == 1 then
		local lateral = mvector3.dot(obj:position() - body:position(), rx)
		if lateral > 0.3 then signs = { 1 } elseif lateral < -0.3 then signs = { -1 } end
	end
	local gui = World:gui()
	local workspaces = {}
	local kills = self:kills(category, slot)

	for _, sign in ipairs(signs) do
		local x_axis = ry * (sign * WORLD_W * size)
		if pos.flip then x_axis = x_axis * -1 end
		local y_axis = rz * (-WORLD_H * size)
		local centre = obj:position()
			+ rx * (sign * pos.offset_side)
			+ ry * pos.offset_forward
			+ rz * pos.offset_up
		local top_left = centre - x_axis * 0.5 - y_axis * 0.5

		local ws = gui:create_linked_workspace(PANEL_W, PANEL_H, obj, top_left, x_axis, y_axis)
		self:_build_panel(ws:panel(), kills)
		table.insert(workspaces, ws)

		if pos.housing then
			self:_build_housing(gui, obj, workspaces, centre, rx * sign, ry * sign, rz, size, pos.offset_side)
		end
	end


	self._displays[base] = {
		gui = gui,
		workspaces = workspaces,
		unit = unit,
		category = category,
		slot = slot,
		visible = true,
	}
end

-- (Re)build or remove the counter on a weapon after it was assembled or changed.
function ST:check_weapon(base)
	self:remove_display(base)

	if not base or not self:has_part(base) or (base.is_npc and base:is_npc()) then
		return
	end

	local category, slot = self:slot_for_weapon(base)
	if not category or not slot then
		return
	end

	local ok, err = pcall(self.create_display, self, base, category, slot)
	if not ok then
		self:log('could not create display:', err)
		self:remove_display(base)
	end
end

function ST:refresh_text(category, slot)
	local text = count_text(self:kills(category, slot))
	for _, d in pairs(self._displays) do
		if d.category == category and d.slot == slot then
			for _, ws in ipairs(d.workspaces) do
				if alive(ws) then
					local t = ws:panel():child('count')
					if t then t:set_text(text) end
				end
			end
		end
	end
end

function ST:rebuild_all()
	local bases = {}
	for base in pairs(self._displays) do bases[#bases + 1] = base end
	for _, base in ipairs(bases) do self:check_weapon(base) end
end

-- Finds the guns on screen without relying on hooks (other mods may replace
-- the weapon functions the hooks sit on): the inventory/customize preview,
-- and the local player's guns in a heist.
ST._checked = setmetatable({}, { __mode = 'k' })
ST._next_scan = 0

-- Numeric signature (part count * 2 + has StatTrak) so the 0.25 s scan
-- makes no strings.
local function weapon_signature(base)
	local bp = base._blueprint
	if type(bp) ~= 'table' then return -1 end
	return #bp * 2 + (table.contains(bp, ST.PART_ID) and 1 or 0)
end

-- Reused between scans so a scan makes no tables or closures.
local scan_units = {}

local function scan_add(unit)
	if alive(unit) and unit:base() and unit:base()._name_id then
		scan_units[#scan_units + 1] = unit
		local second = unit:base()._second_gun
		if alive(second) and second:base() then scan_units[#scan_units + 1] = second end
	end
end

function ST:scan()
	for i = #scan_units, 1, -1 do scan_units[i] = nil end

	local ms = managers.menu_scene
	if ms and ms._item_unit then
		scan_add(ms._item_unit.unit)
		scan_add(ms._item_unit.second_unit)
	end

	local player = managers.player and managers.player:player_unit()
	if alive(player) and player:inventory() then
		local selections = player:inventory():available_selections()
		if selections then
			for _, sel in pairs(selections) do
				scan_add(sel.unit)
			end
		end
	end

	for i = 1, #scan_units do
		local base = scan_units[i]:base()
		local sig = weapon_signature(base)
		if self._checked[base] ~= sig then
			self._checked[base] = sig
			self:check_weapon(base)
		end
	end
end

function ST:update(t)
	if t >= self._next_scan then
		self._next_scan = t + 0.25
		local ok, err = pcall(self.scan, self)
		if not ok and not self._scan_error_logged then
			self._scan_error_logged = true
			self:log('scan error:', err)
		end
	end

	for base, d in pairs(self._displays) do
		if not alive(d.unit) then
			self:remove_display(base)
		else
			local visible = d.unit:visible() and (not base.enabled or base:enabled() ~= false)
			if visible ~= d.visible then
				d.visible = visible
				for _, ws in ipairs(d.workspaces) do
					if alive(ws) then
						if visible then ws:show() else ws:hide() end
					end
				end
			end
		end
	end

	if self._dirty and t >= self._next_save then
		self._next_save = t + 5
		self:save_kills()
	end
end

ModKit.every('StatTrak', 0, function(t)
	ST:update(t)
end)

ModKit.strings({
	bm_menu_stattrak = 'StatTrak',
	bm_menu_stattrak_plural = 'StatTrak',
	bm_wp_upg_stattrak = 'StatTrak Kill Counter',
	bm_wp_upg_stattrak_desc = 'Counts every kill you make with this weapon (enemies, guards, civilians, anything) and shows the total on the side of the gun.',
})
