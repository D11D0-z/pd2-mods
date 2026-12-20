if _G.WSE then
	return _G.WSE
end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local WSE = {}
_G.WSE = WSE

WSE.path = ModPath
WSE.settings = ModKit.settings(SavePath .. "weapon_skins_everywhere.json", {
	per_profile = true,
	melee_skins = true,
	cash_blaster_all_skins = false,
	sync_melee = false
})

function WSE:log(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[#parts + 1] = tostring((select(i, ...)))
	end
	log("[WSE] " .. table.concat(parts, " "))
end

do

	local function load_table(rel)
		local f = io.open(WSE.path .. rel, "r")
		if not f then
			return {}
		end
		local chunk = loadstring(f:read("*all"), rel)
		f:close()
		local ok, res = pcall(chunk or function() end)
		return ok and type(res) == "table" and res or {}
	end
	WSE.ccmap = load_table("lua/ccmap.lua")

	local created, failed = 0, 0
	for _, name in ipairs(load_table("lua/assets.lua")) do
		local dbpath, ext = name:match("^(.+)%.([^.]+)$")
		local file = WSE.path .. "assets/" .. name
		if dbpath and io.file_is_readable(file) then
			local ok = pcall(function()
				if blt.ignoretweak then
					blt.ignoretweak(Idstring(dbpath), Idstring(ext))
				end
				BLT.AssetManager:CreateEntry(Idstring(dbpath), Idstring(ext), file)
			end)
			created = created + (ok and 1 or 0)
			failed = failed + (ok and 0 or 1)
		else
			failed = failed + 1
		end
	end
	WSE:log("registered", created, "melee assets,", failed, "failed;", "ccmap ok")
end

local COSMETIC_KEYS = { "id", "quality", "bonus", "instance_id", "color_index", "pattern_scale" }

function WSE.copy_cosmetics(c)
	if type(c) ~= "table" or not c.id then
		return nil
	end
	local out = {}
	for _, k in ipairs(COSMETIC_KEYS) do
		out[k] = c[k]
	end
	return out
end

function WSE.same_cosmetics(a, b)
	if a == nil or b == nil then
		return a == b
	end
	for _, k in ipairs(COSMETIC_KEYS) do
		if a[k] ~= b[k] then
			return false
		end
	end
	return true
end

function WSE:profile_data(index)
	local mpm = managers.multi_profile
	if not mpm then
		return nil
	end
	local profile = index and mpm:profile(index) or mpm:current_profile()
	if not profile then
		return nil
	end
	local d = profile.wse_skins
	if type(d) ~= "table" then
		d = {}
		profile.wse_skins = d
	end
	d.primaries = d.primaries or {}
	d.secondaries = d.secondaries or {}
	d.melee = d.melee or {}
	return d
end

function WSE:all_profiles_data()
	local mpm = managers.multi_profile
	local list = {}
	if mpm and mpm._global and mpm._global._profiles then
		for idx in pairs(mpm._global._profiles) do
			local d = self:profile_data(idx)
			if d then
				list[#list + 1] = d
			end
		end
	end
	return list
end

function WSE:melee_cosmetics(melee_id)
	local d = self:profile_data()
	return d and melee_id and d.melee[melee_id]
end

function WSE:set_melee_cosmetics(melee_id, cosmetics)
	local d = self:profile_data()
	if d and melee_id then
		d.melee[melee_id] = self.copy_cosmetics(cosmetics)
		self:log("melee skin", melee_id, "=", cosmetics and cosmetics.id or "none")
		if managers.savefile and managers.savefile.save_progress then
			managers.savefile:save_progress()
		end
	end
end

local DEFAULT_TEX = {
	diffuse_layer1_texture = "units/payday2_cash/safes/default/base_gradient/base_default_df",
	diffuse_layer2_texture = "units/payday2_cash/safes/default/pattern_gradient/gradient_default_df",
	diffuse_layer0_texture = "units/payday2_cash/safes/default/pattern/pattern_default_df",
	diffuse_layer3_texture = "units/payday2_cash/safes/default/sticker/sticker_default_df"
}
local TEXTURE_KEYS = {
	base_gradient = "diffuse_layer1_texture",
	pattern = "diffuse_layer0_texture",
	pattern_gradient = "diffuse_layer2_texture",
	sticker = "diffuse_layer3_texture"
}
local VARIABLE_KEYS = { "cubemap_pattern_control", "pattern_pos", "uv_offset_rot", "uv_scale" }

local FALLBACK_TYPES = { "lower_reciever", "upper_reciever", "slide", "barrel", "stock", "grip", "foregrip", "magazine" }

function WSE:resolve_skin_data(cosmetics)
	local td = cosmetics and tweak_data.blackmarket.weapon_skins[cosmetics.id]
	if not td then
		return nil
	end
	if td.color_skin_data then
		local variation = tweak_data.blackmarket.weapon_color_templates.color_variation[cosmetics.color_index or 1]
		if not variation then
			return nil
		end
		local variation_data = {
			base_none = Idstring(DEFAULT_TEX.diffuse_layer1_texture),
			pattern_none = Idstring(DEFAULT_TEX.diffuse_layer0_texture),
			gradient_none = Idstring(DEFAULT_TEX.diffuse_layer2_texture)
		}
		for key, value in pairs(variation) do
			variation_data[key] = td.color_skin_data[value]
		end
		local data = {}
		tweak_data.blackmarket:populate_weapon_color_skin(data, variation_data, "wse_melee")
		for k, v in pairs(td) do
			data[k] = v
		end
		return data
	end
	if td.base_gradient or td.pattern or td.pattern_gradient or td.sticker or not td.types then
		return td
	end
	for _, t in ipairs(FALLBACK_TYPES) do
		local tdata = td.types[t]
		if tdata and (tdata.base_gradient or tdata.pattern) then
			local data = {}
			for k, v in pairs(tdata) do
				data[k] = v
			end
			return data
		end
	end
	return td
end

local IDS_MATERIAL = Idstring("material")
local IDS_MATERIAL_CONFIG = Idstring("material_config")
local IDS_TEXTURE = Idstring("texture")
local IDS_NORMAL = Idstring("normal")
local IDS_WEAR = Idstring("wear_tear_value")
local IDS_PATTERN_TWEAK = Idstring("pattern_tweak")

WSE._loaded_cfg = WSE._loaded_cfg or {}

local function to_ids(v)
	if type_name(v) == "Idstring" then
		return v
	end
	return Idstring(v)
end

function WSE:ensure_material_config(ids)
	local key = ids:key()
	if self._loaded_cfg[key] then
		return true
	end
	if not DB:has(IDS_MATERIAL_CONFIG, ids) then
		return false
	end
	managers.dyn_resource:load(IDS_MATERIAL_CONFIG, ids, managers.dyn_resource.DYN_RESOURCES_PACKAGE, nil)
	self._loaded_cfg[key] = true
	return true
end

local function mental_is_sight(mat)
	local name, template = mat.name, mat.render_template
	return (name and template) and not (name:match("glass") or name:match("gfx") or template:match("effect:"))
end

WSE._mental_cache = {}

function WSE:mental_config(unit_name, config, weapon_key)
	if not (rawget(_G, "MB") and MB.tmp_root) or not config or not config.texture or not config.get then
		return nil
	end
	local attachment = "weirdo"
	if not config.get(weapon_key, attachment, "enable") then
		return nil
	end
	local state = game_state_machine and game_state_machine:current_state_name() or ""
	local depth = not state:match("menu")
	local cache_key = unit_name:key() .. "|" .. tostring(config) .. "|" .. tostring(depth)
	local cached = self._mental_cache[cache_key]
	if cached ~= nil then
		return cached or nil
	end
	self._mental_cache[cache_key] = false
	local template = depth and "generic:DEPTH_SCALING:DIFFUSE_TEXTURE:DIFFUSE_UVANIM:SELF_ILLUMINATION:SELF_ILLUMINATION_BLOOM:SELF_ILLUMINATION_UVANIM"
		or "generic:DIFFUSE_TEXTURE:DIFFUSE_UVANIM:SELF_ILLUMINATION:SELF_ILLUMINATION_BLOOM:SELF_ILLUMINATION_UVANIM"

	local cfg_name = PackageManager:unit_data(unit_name):material_config()
	local file = DB:open("material_config", cfg_name)
	if file:at_end() then
		return nil
	end
	local data = ScriptSerializer:from_custom_xml(file:read())
	local out = { version = "3", group = data.group }
	for _, mat in ipairs(data) do
		if mental_is_sight(mat) then
			table.insert(out, {
				{ _meta = "diffuse_texture", file = config.texture(weapon_key, attachment, "textures", "diffuse_texture") },
				{ _meta = "self_illumination_texture", file = config.texture(weapon_key, attachment, "textures", "self_illumination_texture") },
				{ _meta = "variable", name = "uv_speed", type = "vector3",
					value = string.format("%.3f %.3f 0.0", config.get(weapon_key, attachment, "uv", "x"), config.get(weapon_key, attachment, "uv", "y")) },
				{ _meta = "variable", name = "il_bloom", type = "scalar", value = string.format("%.3f", config.get(weapon_key, attachment, "il", "bloom")) },
				{ _meta = "variable", name = "il_multiplier", type = "scalar", value = string.format("%.3f", config.get(weapon_key, attachment, "il", "multiplier")) },
				version = "2",
				_meta = "material",
				name = mat.name,
				render_template = template
			})
		else
			table.insert(out, mat)
		end
	end
	local xml = ScriptSerializer:to_custom_xml(out):gsub("<(/?)table", "<%1materials")
	local path = string.format("%s/%s", MB.tmp_root, xml:key())
	if not SystemFS:exists(path) then
		local f = io.open(path, "w")
		f:write(xml)
		f:close()
	end
	local ext = Idstring("material_config")
	local new_name = path:id()
	DB:create_entry(ext, new_name, path)
	managers.dyn_resource:load(ext, new_name, managers.dyn_resource.DYN_RESOURCES_PACKAGE)
	self._mental_cache[cache_key] = new_name
	return new_name
end

function WSE:apply_mental(unit, config, weapon_key)
	local name = self:mental_config(unit:name(), config, weapon_key)
	if not name then
		return false
	end
	if unit:material_config() ~= name then
		unit:set_material_config(name, true)
	end
	return true
end

WSE._skin_data_cache = {}
WSE._held = {}
WSE._held_order = {}
local MAX_HELD = 40

function WSE:hold_texture(tex)
	local k = tex:key()
	if self._held[k] then
		TextureCache:unretrieve(tex)
		return
	end
	self._held[k] = tex
	table.insert(self._held_order, k)
	while #self._held_order > MAX_HELD do
		local old = table.remove(self._held_order, 1)
		local old_tex = self._held[old]
		self._held[old] = nil
		if old_tex then
			TextureCache:unretrieve(old_tex)
		end
	end
end

function WSE:preload_melee_skin(unit_path, cosmetics)
	if not unit_path or not cosmetics or not self.settings.melee_skins then
		return
	end
	local ok, err = pcall(function()
		local std = tweak_data.blackmarket.weapon_skins[cosmetics.id]
		if std and std.mental_data then
			self:mental_config(Idstring(unit_path), std.mental_data, "money")
			return
		end
		local cc = self.ccmap[unit_path]
		if not cc or not self:ensure_material_config(Idstring(cc)) then
			return
		end
		local ck = tostring(cosmetics.id) .. "/" .. tostring(cosmetics.color_index)
		local data = self._skin_data_cache[ck]
		if data == nil then
			data = self:resolve_skin_data(cosmetics) or false
			self._skin_data_cache[ck] = data
		end
		if not data then
			return
		end
		for key, var in pairs(TEXTURE_KEYS) do
			local tex = to_ids(data[key] or DEFAULT_TEX[var])
			if not self._held[tex:key()] and DB:has(IDS_TEXTURE, tex) then
				TextureCache:request(tex, "normal", function()
					self:hold_texture(tex)
				end, 90)
			end
		end
	end)
	if not ok then
		self:log("preload failed:", err)
	end
end

function WSE:apply_skin_to_unit(unit, unit_path, cosmetics)
	if not alive(unit) or not cosmetics then
		return false
	end
	local std = tweak_data.blackmarket.weapon_skins[cosmetics.id]
	if std and std.mental_data then
		return self:apply_mental(unit, std.mental_data, "money")
	end
	local cc = self.ccmap[unit_path]
	if not cc then
		return false
	end

	local ck = tostring(cosmetics.id) .. "/" .. tostring(cosmetics.color_index)
	local data = self._skin_data_cache[ck]
	if data == nil then
		data = self:resolve_skin_data(cosmetics) or false
		self._skin_data_cache[ck] = data
	end
	if not data then
		return false
	end
	local cc_ids = Idstring(cc)
	if not self:ensure_material_config(cc_ids) then
		self:log("missing material config", cc)
		return false
	end
	unit:set_material_config(cc_ids, true)

	local quality = cosmetics.quality and tweak_data.economy.qualities[cosmetics.quality]
	local wear = quality and quality.wear_tear_value or 1
	local scales = tweak_data.blackmarket.weapon_color_pattern_scales
	local scale_entry = scales and scales[cosmetics.pattern_scale or tweak_data.blackmarket.weapon_color_pattern_scale_default]
	local scale = scale_entry and scale_entry.value or 1

	local materials = {}
	for _, material in ipairs(unit:get_objects_by_type(IDS_MATERIAL)) do
		if material:variable_exists(IDS_WEAR) then
			materials[#materials + 1] = material
			material:set_variable(IDS_WEAR, wear)
			local pt = data.pattern_tweak
			if pt then
				material:set_variable(IDS_PATTERN_TWEAK, Vector3(pt.x * scale, pt.y, pt.z))
			else
				material:set_variable(IDS_PATTERN_TWEAK, Vector3(scale, 0, 1))
			end
			for _, key in ipairs(VARIABLE_KEYS) do
				if data[key] then
					material:set_variable(Idstring(key), data[key])
				end
			end
		end
	end
	if #materials == 0 then
		return false
	end

	local wanted, pending = {}, {}
	local all_held = true
	for key, var in pairs(TEXTURE_KEYS) do
		local tex = to_ids(data[key] or DEFAULT_TEX[var])
		if DB:has(IDS_TEXTURE, tex) then
			wanted[var] = tex
			pending[tex:key()] = tex
			if not self._held[tex:key()] then
				all_held = false
			end
		end
	end
	local function set_all()
		for _, material in ipairs(materials) do
			for var, tex in pairs(wanted) do
				Application:set_material_texture(material, Idstring(var), tex, IDS_NORMAL)
			end
		end
	end
	if all_held then

		set_all()
		return true
	end
	local requesting = true
	local function try_finish()
		if requesting or next(pending) then
			return
		end
		if alive(unit) then
			set_all()
		end
		local done = {}
		for _, tex in pairs(wanted) do
			if not done[tex:key()] then
				done[tex:key()] = true
				self:hold_texture(tex)
			end
		end
	end
	local requested = {}
	for _, tex in pairs(wanted) do
		if not requested[tex:key()] then
			requested[tex:key()] = true
			TextureCache:request(tex, "normal", function(name)
				pending[(name or tex):key()] = nil
				pending[tex:key()] = nil
				try_finish()
			end, 90)
		end
	end
	requesting = false
	try_finish()
	return true
end

function WSE:spawn_melee_preview(melee_id, cosmetics)
	local ms = managers.menu_scene
	local mtd = melee_id and tweak_data.blackmarket.melee_weapons[melee_id]
	if not ms or not mtd or not mtd.unit then
		return
	end
	if ms:get_current_scene_template() ~= "blackmarket_crafting" then
		ms:set_scene_template("blackmarket_crafting")
	end
	managers.dyn_resource:load(Idstring("unit"), Idstring(mtd.unit), managers.dyn_resource.DYN_RESOURCES_PACKAGE, false)
	ms:_spawn_item(mtd.unit, nil, nil, nil, nil, ms:get_crafting_custom_data())
	local item = ms._item_unit
	if not item or not alive(item.unit) then
		return
	end
	item.wse_melee_id = melee_id

	mrotation.set_yaw_pitch_roll(ms._item_rot_mod, -90, 0, 0)
	mrotation.set_yaw_pitch_roll(ms._item_rot, ms._item_yaw, ms._item_pitch, ms._item_roll)
	mrotation.multiply(ms._item_rot, ms._item_rot_mod)
	item.unit:set_rotation(ms._item_rot)
	if item.unit:damage() and item.unit:damage():has_sequence("menu") then
		item.unit:damage():run_sequence_simple("menu")
	end
	self:skin_melee_preview(melee_id, cosmetics or self:melee_cosmetics(melee_id))
end

function WSE:skin_melee_preview(melee_id, cosmetics)
	local ms = managers.menu_scene
	local item = ms and ms._item_unit
	local mtd = tweak_data.blackmarket.melee_weapons[melee_id]
	if not item or not alive(item.unit) or item.wse_melee_id ~= melee_id or not mtd then
		return
	end
	local unit = item.unit

	item.wse_key = self.cos_key and self.cos_key(cosmetics) or nil
	if not cosmetics or not self.settings.melee_skins then
		unit:set_material_config(PackageManager:unit_data(unit:name()):material_config(), true)
		item.wse_cfg = unit:material_config()
		return
	end
	local ok, err = pcall(self.apply_skin_to_unit, self, unit, mtd.unit, cosmetics)
	if not ok then
		self:log("preview skin failed:", err)
	end
	item.wse_cfg = unit:material_config()
end

function WSE:apply_melee(unit, melee_id)
	if not self.settings.melee_skins or not melee_id then
		return
	end
	local cosmetics = self:melee_cosmetics(melee_id)
	if not cosmetics then
		return
	end
	local td = tweak_data.blackmarket.melee_weapons[melee_id]
	if not td or not td.unit then
		return
	end
	local ok, res = pcall(self.apply_skin_to_unit, self, unit, td.unit, cosmetics)
	if not ok then
		self:log("apply failed for", melee_id, res)
	end
end

function WSE:dump_melee_units()
	local list = {}
	for _, td in pairs(tweak_data.blackmarket.melee_weapons or {}) do
		for _, key in ipairs({ "unit", "third_unit" }) do
			if type(td[key]) == "string" then
				list[#list + 1] = td[key]
			end
		end
	end
	table.sort(list)
	local f = io.open(self.path .. "melee_units.txt", "w")
	if f then
		f:write(table.concat(list, "\n"))
		f:close()
	end
end

function WSE:release_held()
	for _, tex in pairs(self._held or {}) do
		pcall(TextureCache.unretrieve, TextureCache, tex)
	end
	self._held = {}
	self._held_order = {}
end

