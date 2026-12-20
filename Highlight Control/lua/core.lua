_G.HLControl = _G.HLControl or {}
local H = HLControl
if H.loaded then
	return
end
H.loaded = true

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

H.mod_path = ModPath
H.save_path = SavePath .. "highlight_control.json"
H.overrides_root = "assets/mod_overrides/"
H.folder_prefix = "HL - "

H.categories = {}
H.lookup = {}
H.config_count = {}
H.paths = {}

local LOOT = "HL - Loot"
local INSTANT = "HL - Loot (Instant)"

local DEFAULT_COLORS = {
	["HL - Loot"] = { 255, 200, 0 },
	["HL - Loot (Instant)"] = { 255, 110, 0 },
	["HL - Mission Items"] = { 0, 190, 255 },
	["HL - Misc Items"] = { 140, 255, 90 },
	["HL - Important NPC"] = { 255, 120, 255 },
	["HL - Important Enemies"] = { 255, 50, 50 },
}

H.settings = ModKit.settings(H.save_path, {
	keep_rendered = true,
	debug_log = false,
	categories = {},
	heists = {},
})

local function list(path, dirs)
	local ok, result
	if dirs then
		ok, result = pcall(SystemFS.list, SystemFS, path, true)
	else
		ok, result = pcall(SystemFS.list, SystemFS, path)
	end
	if ok and type(result) == "table" then
		return result
	end

	if file then
		local fn = dirs and file.GetDirectories or file.GetFiles
		if fn then
			local ok2, r2 = pcall(fn, path)
			if ok2 and type(r2) == "table" then
				return r2
			end
		end
	end
	return {}
end

local function walk(base, rel, cat, depth)
	if depth > 12 then
		return
	end
	for _, name in ipairs(list(base .. rel, false)) do
		local stem = name:match("^(.*)%.material_config$")
		if stem then
			local path = rel .. stem
			path = path:gsub("^assets/", "")
			local k = Idstring(path):key()
			H.lookup[k] = cat
			H.paths[k] = path
			H.config_count[cat] = (H.config_count[cat] or 0) + 1
		end
	end
	for _, dir in ipairs(list(base .. rel, true)) do
		if dir ~= "." and dir ~= ".." then
			walk(base, rel .. dir .. "/", cat, depth + 1)
		end
	end
end

function H:Discover()
	for _, dir in ipairs(list(self.overrides_root, true)) do
		if dir:sub(1, #self.folder_prefix) == self.folder_prefix then
			table.insert(self.categories, { id = dir, name = dir:sub(#self.folder_prefix + 1) })
			walk(self.overrides_root .. dir .. "/", "", dir, 0)
		end
	end
	for _, c in ipairs(self.categories) do
		if c.id == LOOT then
			c.name = "Loot (Bags)"
			table.insert(self.categories, { id = INSTANT, name = "Loot (Instant)", source = LOOT })
			self.split_loot = true
			break
		end
	end
	table.sort(self.categories, function(a, b) return a.name < b.name end)
	log(string.format("[Highlight Control] found %d HL categories", #self.categories))
end

function H:CategorySettings(cat)
	local s = self.settings.categories[cat]
	if not s then
		local c = DEFAULT_COLORS[cat] or { 255, 255, 255 }
		s = { enabled = true, r = c[1], g = c[2], b = c[3], opacity = 1 }
		self.settings.categories[cat] = s
	end
	return s
end

function H:Load()
	local loaded = self.settings.categories
	self.settings.categories = {}
	for cat, s in pairs(loaded) do
		if type(s) == "table" then
			local cs = self:CategorySettings(cat)
			for k, v in pairs(s) do
				cs[k] = v
			end
		end
	end
end

function H:Save()
	ModKit.save(self.settings)
	self.dirty = true
end

function H:HeistChoice(level_id, cat)
	local h = level_id and self.settings.heists[level_id]
	return h and tonumber(h[cat]) or 1
end

function H:SetHeistChoice(level_id, cat, choice)
	self.settings.heists[level_id] = self.settings.heists[level_id] or {}
	self.settings.heists[level_id][cat] = (choice ~= 1) and choice or nil
	if next(self.settings.heists[level_id]) == nil then
		self.settings.heists[level_id] = nil
	end
end

function H:CurrentLevel()
	return managers.job and managers.job.current_level_id and managers.job:current_level_id()
end

function H:IsEnabled(cat)
	local choice = self:HeistChoice(self:CurrentLevel(), cat)
	if choice == 2 then
		return true
	elseif choice == 3 then
		return false
	end
	return self:CategorySettings(cat).enabled ~= false
end

local ids_material = Idstring("material")
local ids_contour_color = Idstring("contour_color")
local ids_contour_opacity = Idstring("contour_opacity")

H.tracked = {}
H.debug_seen_untracked = {}

H.rejected = {}
H.dropped = {}
local REFRESH_INTERVAL = 10
H.next_apply_t = 0

local APPLY_INTERVAL = 1
local CULL_INTERVAL = 0.1
local VIEW_FOV, VIEW_FAR = 120, 1000000

function H.UnitInView(unit)
	if not (World and World.in_view_with_options and alive(unit)) then
		return true
	end
	local mov = unit.movement and unit:movement()
	local pos = mov and mov.m_com and mov:m_com()
	if not pos then
		return true
	end
	return World:in_view_with_options(pos, 0, VIEW_FOV, VIEW_FAR) and true or false
end

local function material_config_key(unit)
	local ok, mc = pcall(unit.material_config, unit)
	return ok and mc and mc:key() or nil
end

local function game_is_highlighting(unit)
	local contour = unit.contour and unit:contour()
	if contour and contour._contour_list and next(contour._contour_list) then
		return true
	end
	local im = managers.interaction
	if im and im._active_unit == unit then
		return true
	end
	return false
end

function H:Colors()
	if not self.color_cache then
		self.color_cache = {}
		for _, c in ipairs(self.categories) do
			local s = self:CategorySettings(c.id)
			self.color_cache[c.id] = Vector3((tonumber(s.r) or 255) / 255, (tonumber(s.g) or 255) / 255, (tonumber(s.b) or 255) / 255)
		end
	end
	return self.color_cache
end

local ids_model = Idstring("model")

local function occ_models(e)
	local models = e.models
	if not models then
		models = alive(e.unit) and e.unit:get_objects_by_type(ids_model) or {}
		e.models = models
	end
	return models
end

local function occ_set(models, skip)
	for i = 1, #models do
		models[i]:set_skip_occlusion(skip)
	end
end

local function occ_remove(occ, e)
	local skip = occ._skip_occlusion
	local key = e.unit:key()
	if skip[key] then
		skip[key] = skip[key] + 1
	else
		skip[key] = 1
		occ_set(occ_models(e), true)
	end
end

local function occ_add(occ, e)
	local skip = occ._skip_occlusion
	local key = e.unit:key()
	if skip[key] then
		skip[key] = skip[key] - 1
		if skip[key] > 0 then
			return
		end
		skip[key] = nil
	end
	occ_set(occ_models(e), false)
end

function H:SetOccluded(e, occluded)
	local occ = managers.occlusion
	if not occ then
		return
	end

	local mirror = type(occ._skip_occlusion) == "table" and alive(e.unit)

	if not occluded and not e.unoccluded then
		if mirror then
			pcall(occ_remove, occ, e)
		else
			pcall(occ.remove_occlusion, occ, e.unit)
		end
		e.unoccluded = true
	elseif occluded and e.unoccluded then
		if mirror then
			pcall(occ_add, occ, e)
		else
			pcall(occ.add_occlusion, occ, e.unit)
		end
		e.unoccluded = nil
	end
end

local VIEW_NEAR_SQ = 300 * 300
local ITEM_RADIUS = 150
local view_pos, view_rot, view_fwd, view_right, view_up, view_tmp = Vector3(), Rotation(), Vector3(), Vector3(), Vector3(), Vector3()
local view_t, view_ok
local view_th, view_tv, view_mh, view_mv = 1, 1, 1, 1

local function refresh_view()
	local now = Application:time()
	if view_t == now then
		return view_ok
	end
	view_t = now
	local cam = managers.viewport and managers.viewport:get_current_camera()
	view_ok = cam and cam.m_position and cam.m_rotation and true or false
	if view_ok then
		cam:m_position(view_pos)
		cam:m_rotation(view_rot)
		mrotation.y(view_rot, view_fwd)
		mrotation.x(view_rot, view_right)
		mrotation.z(view_rot, view_up)
		local fov = tonumber(cam.fov and cam:fov()) or 120
		local aspect = tonumber(cam.aspect_ratio and cam:aspect_ratio()) or 16 / 9
		view_th = math.tan(math.min(fov, 170) / 2)
		view_tv = view_th / math.max(aspect, 0.1)
		view_mh = ITEM_RADIUS * math.sqrt(1 + view_th * view_th)
		view_mv = ITEM_RADIUS * math.sqrt(1 + view_tv * view_tv)
	end
	return view_ok
end

function H.ItemInView(unit)
	if not (alive(unit) and unit.m_position and refresh_view()) then
		return true
	end
	unit:m_position(view_tmp)
	mvector3.subtract(view_tmp, view_pos)
	local dist_sq = mvector3.length_sq(view_tmp)
	if dist_sq <= VIEW_NEAR_SQ then
		return true
	end
	local f = mvector3.dot(view_tmp, view_fwd)
	if f < -ITEM_RADIUS then
		return false
	end
	if math.abs(mvector3.dot(view_tmp, view_right)) > f * view_th + view_mh then
		return false
	end
	return math.abs(mvector3.dot(view_tmp, view_up)) <= f * view_tv + view_mv
end

local function interaction_state(e)
	if e.is_character then
		return "none"
	end
	local unit = e.unit
	local inter = unit.interaction and unit:interaction()
	if inter then
		e.had_interaction = true
		local ok, active = pcall(inter.active, inter)
		if ok and active == false then
			return "inactive"
		end
		return "active"
	end

	return e.had_interaction and "gone" or "none"
end

H.debug_lines = 0
local DEBUG_MAX_LINES = 600

function H:DLog(msg)
	if not self.settings.debug_log or self.debug_lines >= DEBUG_MAX_LINES then
		return
	end
	self.debug_lines = self.debug_lines + 1
	log("[Highlight Control][debug] " .. msg)
	if self.debug_lines == DEBUG_MAX_LINES then
		log("[Highlight Control][debug] line limit reached, no more debug output this session")
	end
end

local function pos_str(unit)
	local ok, p = pcall(unit.position, unit)
	if ok and p then
		return string.format("(%d, %d, %d)", p.x, p.y, p.z)
	end
	return "(?)"
end

local function interaction_info(unit)
	local inter = unit.interaction and unit:interaction()
	if not inter then
		return "no interaction"
	end
	local ok, active = pcall(inter.active, inter)
	return string.format("interaction=%s active=%s", tostring(inter.tweak_data), ok and tostring(active) or "?")
end

function H:DebugUnit(e, decision)
	if not self.settings.debug_log or e.last_debug == decision then
		return
	end
	e.last_debug = decision
	self:DLog(string.format("%s | %s | %s | %s | at %s", decision, e.cat, tostring(self.paths[e.mc] or e.mc),
		interaction_info(e.unit), pos_str(e.unit)))
end

local WHITE = Vector3(1, 1, 1)

local function set_contour_variables(mats, color, opacity)
	for i = 1, #mats do
		local m = mats[i]
		m:set_variable(ids_contour_color, color)
		m:set_variable(ids_contour_opacity, opacity)
	end
end

function H:ApplyUnit(e, enabled_cache, colors, t, force)
	local unit = e.unit
	local cat_on = enabled_cache[e.cat]
	local istate = interaction_state(e)

	if cat_on and istate == "inactive" then
		e.want_unoccluded = false
		e.applied_color = nil
		self:SetOccluded(e, true)
		self:DebugUnit(e, "LEFT TO GAME (interaction inactive)")
		return
	end

	local on = cat_on and istate ~= "gone"

	local want = on and self.settings.keep_rendered and true or false
	e.want_unoccluded = want
	if e.is_character then
		self:SetOccluded(e, not want)
	else
		self:SetOccluded(e, not (want and H.ItemInView(unit)))
	end

	if game_is_highlighting(unit) then
		e.applied_color = nil
		self:DebugUnit(e, "GAME HIGHLIGHT")
		return
	end

	self:DebugUnit(e, on and "ON" or (istate == "gone" and "OFF (taken)" or "OFF (category off)"))

	if not alive(unit) then
		return
	end

	local color = colors[e.cat] or WHITE
	local opacity = on and (tonumber(self:CategorySettings(e.cat).opacity) or 1) or 0

	if not force and e.applied_color == color and e.applied_opacity == opacity and e.applied_mc == e.mc and t < e.refresh_t then
		return
	end

	pcall(set_contour_variables, unit:get_objects_by_type(ids_material), color, opacity)
	e.applied_color, e.applied_opacity, e.applied_mc, e.refresh_t = color, opacity, e.mc, t + REFRESH_INTERVAL
end

local function instant_loot(unit)
	if unit.carry_data and unit:carry_data() then
		return false
	end
	local inter = unit.interaction and unit:interaction()
	if not inter then
		return nil
	end
	local td = inter._tweak_data or (tweak_data and tweak_data.interaction and tweak_data.interaction[inter.tweak_data])
	if type(td) ~= "table" then
		return nil
	end
	return td.blocked_hint ~= "carry_block"
end

H.neighbor_kind = {}
local NEIGHBOR_DIST_SQ = 30 * 30

function H:NeighborKind(unit)
	local key = unit:key()
	local kind = self.neighbor_kind[key]
	if kind ~= nil then
		return kind
	end
	local pos = unit:position()
	local best, best_d
	for k, e in pairs(self.tracked) do
		if k ~= key and alive(e.unit) and (e.cat == LOOT or e.cat == INSTANT) then
			local d = mvector3.distance_sq(pos, e.unit:position())
			if d <= NEIGHBOR_DIST_SQ and (not best_d or d < best_d) then
				local instant = instant_loot(e.unit)
				if instant ~= nil then
					best, best_d = instant, d
				end
			end
		end
	end
	if best ~= nil then
		self.neighbor_kind[key] = best
	end
	return best
end

function H:Resolve(unit, cat, prev)
	if cat ~= LOOT or not self.split_loot then
		return cat
	end
	local ok, instant = pcall(instant_loot, unit)
	if ok and instant == nil then
		ok, instant = pcall(self.NeighborKind, self, unit)
	end
	if not ok or instant == nil then
		return (prev == LOOT or prev == INSTANT) and prev or cat
	end
	return instant and INSTANT or LOOT
end

function H:Revalidate(key, e)
	local mk = material_config_key(e.unit)
	local cat = mk and self.lookup[mk]
	if not cat then
		e.want_unoccluded = false
		self:SetOccluded(e, true)
		self.tracked[key] = nil
		self.dropped[key] = e.unit
		return false
	end
	e.cat, e.mc = self:Resolve(e.unit, cat, e.cat), mk
	return true
end

local enabled_cache = {}
function H:ApplyAll(t)
	for _, c in ipairs(self.categories) do
		enabled_cache[c.id] = self:IsEnabled(c.id)
	end
	local colors = self:Colors()

	for key, unit in pairs(self.dropped) do
		if not alive(unit) then
			self.dropped[key] = nil
		else
			local mk = material_config_key(unit)
			if mk and self.lookup[mk] then
				self.dropped[key] = nil
				self:CheckUnit(unit)
			end
		end
	end

	for key, e in pairs(self.tracked) do
		if not alive(e.unit) then
			self.tracked[key] = nil
		elseif self:Revalidate(key, e) then
			self:ApplyUnit(e, enabled_cache, colors, t, false)
		end
	end
end

function H:CheckUnit(unit)
	if not alive(unit) then
		return
	end
	local key = unit:key()
	if self.tracked[key] then
		return
	end
	if self.rejected[key] then
		return
	end
	local mk = material_config_key(unit)
	local cat = mk and self.lookup[mk]
	if not cat and self.settings.debug_log and not self.debug_seen_untracked[key] then
		local inter = unit.interaction and unit:interaction()
		if inter then
			self.debug_seen_untracked[key] = true
			self:DLog(string.format("NOT AN HL ITEM | %s | material_config key=%s | at %s", interaction_info(unit), tostring(mk), pos_str(unit)))
		end
	end
	if cat then
		local is_character = (unit.character_damage and unit:character_damage() ~= nil)
			or (unit.brain and unit:brain() ~= nil)
		self.tracked[key] = { unit = unit, cat = self:Resolve(unit, cat), mc = mk, is_character = is_character and true or false, refresh_t = 0 }
		self.rejected[key] = nil
		self.dirty = true
	else
		self.rejected[key] = true
	end
end

function H:WantsRendered(unit)
	if not self.settings.keep_rendered or not alive(unit) then
		return false
	end
	local e = self.tracked[unit:key()]
	return e ~= nil and e.is_character and self:IsEnabled(e.cat)
end

function H.PortalForce(e, on)
	local unit = e.unit
	if not alive(unit) then
		e.portal_forced = nil
		return
	end
	local ud = unit:unit_data()
	local counter = ud and ud._visibility_counter
	if on then
		if counter and counter <= 0 and not unit:visible() then
			unit:set_visible(true)
			if managers.portal then
				managers.portal:remove_from_hide_list(unit)
			end
			e.portal_forced = true
		end
	elseif e.portal_forced then
		e.portal_forced = nil
		if counter and counter <= 0 and managers.portal then
			managers.portal:add_to_hide_list(unit)
		end
	end
end

function H:UpdateCharacterCulling(t)
	local tick = t >= (self.next_cull_t or 0)
	if tick then
		self.next_cull_t = t + CULL_INTERVAL
	end

	for _, e in pairs(self.tracked) do
		if not e.is_character then
			if e.want_unoccluded then
				local in_view = H.ItemInView(e.unit)
				self:SetOccluded(e, not in_view)
				if tick or in_view ~= e.in_view then
					H.PortalForce(e, in_view)
				end
				e.in_view = in_view
			elseif tick then
				e.in_view = nil
				H.PortalForce(e, false)
			end
		elseif tick then
			local unit = e.unit
			local base = alive(unit) and unit:base()
			if base and base.set_visibility_state and not base._force_invisible then
				local visible = base._lod_stage and true or false
				if visible then
					if e.hl_forced and not (self:WantsRendered(unit) and H.UnitInView(unit)) then
						e.hl_forced = nil
						base:set_visibility_state(false)
					end
				elseif self:WantsRendered(unit) and H.UnitInView(unit) then
					e.hl_forced = true
					H.forcing = true
					base:set_visibility_state(3)
					H.forcing = nil
				end
			end
		end
	end
end

H.apply_queue = {}

function H:ApplyNow(unit)
	if alive(unit) then
		local key = unit:key()
		if self.tracked[key] then
			self.apply_queue[key] = unit
		end
	end
end

function H:OnMaterialApplied(unit)
	if not alive(unit) then
		return
	end
	local key = unit:key()
	if self.tracked[key] then
		self.apply_queue[key] = unit
	else
		self.rejected[key] = nil
		self:CheckUnit(unit)
	end
end

local one_cat = {}
function H:ProcessQueue(t)
	local queue = self.apply_queue
	if next(queue) == nil then
		return
	end
	local colors = self:Colors()
	for key, unit in pairs(queue) do
		queue[key] = nil
		local e = alive(unit) and self.tracked[key]
		if e and e.unit == unit and self:Revalidate(key, e) then
			one_cat[e.cat] = self:IsEnabled(e.cat)
			self:ApplyUnit(e, one_cat, colors, t, true)
			one_cat[e.cat] = nil
		end
	end
end

function H:InstallHooks()
	if ContourExt and ContourExt._remove and not self.contour_hooked then
		self.contour_hooked = true
		Hooks:PostHook(ContourExt, "_remove", "HLControl_ContourExt_remove", function(ext)
			H:ApplyNow(ext._unit)
		end)
	end
	ModKit.on_unit("HLControl", function(unit, reason)
		if reason == "material" then
			H:OnMaterialApplied(unit)
		else
			if reason == "spawn" then
				H.rejected[unit:key()] = nil
			end
			H:CheckUnit(unit)
		end
	end)
end

function H:Update(t)
	if not next(self.lookup) then
		return
	end

	if not self.hooks_installed then
		self.hooks_installed = true
		self:InstallHooks()
	end

	self:ProcessQueue(t)
	self:UpdateCharacterCulling(t)

	if self.dirty or t >= self.next_apply_t then
		self.dirty = nil
		self.next_apply_t = t + APPLY_INTERVAL
		self:ApplyAll(t)
	end
end

function H:SettingsChanged()
	self.color_cache = nil
	for _, e in pairs(self.tracked) do
		e.applied_color = nil
	end
	self:Save()
end

local PAINTING_ARTISTS = { "annabelle", "ben_qwek", "darius", "ray" }
local PAINTING_SIZES = { "large", "medium", "small" }
local PAINTING_MAX_NUMBER = 30
local PAINTING_DIR = "units/payday2/props/shared_textures/"
local PAINTING_TEMPLATE = [[<materials version="3">
    <material name="mtr_painting" version="2" render_template="generic:CONTOUR:CUBE_ENVIRONMENT_MAPPING:DIFFUSE_TEXTURE" unique="true">
    <diffuse_texture file="%s"/>
		<variable value="0 0 1" type="vector3" name="contour_color"/>
		<variable value="0" type="scalar" name="contour_opacity"/>
    </material>
</materials>
]]

local function db_has(ext, path)
	if not DB or not DB.has then
		return nil
	end
	local ok, result = pcall(DB.has, DB, Idstring(ext), Idstring(path))
	if not ok then
		return nil
	end
	return result
end

function H:AddMissingPaintings()
	local pack = self.overrides_root .. "HL - Loot/"
	if not SystemFS or not SystemFS.exists or not SystemFS:exists(pack) then
		return
	end
	if db_has("texture", PAINTING_DIR .. "com_int_gallery_wall_painting_large_ray_1_df") ~= true then
		log("[Highlight Control] can't check the game's file database; not adding missing paintings")
		return
	end

	local target_dir = pack .. PAINTING_DIR
	if not SystemFS:exists(target_dir) and SystemFS.make_dir then
		pcall(SystemFS.make_dir, SystemFS, target_dir)
	end

	local added, names, existing = 0, {}, 0
	for _, artist in ipairs(PAINTING_ARTISTS) do
		for _, size in ipairs(PAINTING_SIZES) do
			for n = 1, PAINTING_MAX_NUMBER do
				local stem = string.format("random_%s_%s_%d", artist, size, n)
				local config_path = PAINTING_DIR .. stem
				local file_path = target_dir .. stem .. ".material_config"
				local texture = string.format("%scom_int_gallery_wall_painting_%s_%s_%d_df", PAINTING_DIR, size, artist, n)

				if db_has("material_config", config_path) == true then
					existing = existing + 1
					if not SystemFS:exists(file_path) and db_has("texture", texture) == true then
						local f = io.open(file_path, "w")
						if f then
							f:write(string.format(PAINTING_TEMPLATE, texture))
							f:close()
							added = added + 1
							table.insert(names, stem)
						end
					end
				end
			end
		end
	end

	log(string.format("[Highlight Control] gallery paintings: the game has %d, added %d missing highlight files%s",
		existing, added, added > 0 and (" (restart the game to use them): " .. table.concat(names, ", ")) or ""))
end

if not (Global and Global.hlcontrol_paintings_checked) then
	if Global then
		Global.hlcontrol_paintings_checked = true
	end
	pcall(H.AddMissingPaintings, H)
end
H:Discover()
H:Load()
for _, c in ipairs(H.categories) do
	H:CategorySettings(c.id)
end

ModKit.every("HLControl", 0, function(t)
	H:Update(t)
end, "game")
