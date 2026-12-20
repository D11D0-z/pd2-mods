if rawget(_G, "VisualToggles") then
	return
end

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local VT = {
	path = ModPath,
	MENU_ID = "visual_toggles_menu",
	FEATURES = { "shadows", "skybox", "lights", "glass", "reflections", "fullbright" },
	settings = ModKit.settings(SavePath .. "visual_toggles.json", { shadows = true, skybox = true, lights = true, glass = true, reflections = true, fullbright = true }),
	listeners = {},
	FULLBRIGHT_LEVEL = 1
}

rawset(_G, "VisualToggles", VT)

function VT.log(text)
	if log then
		log("[VisualToggles] " .. tostring(text))
	end
end

function VT.call(fn, ...)
	return ModKit.call("VisualToggles", fn, ...)
end

function VT.on_change(name, fn)
	local list = VT.listeners[name] or {}

	VT.listeners[name] = list
	list[#list + 1] = fn
end

function VT.set(name, value)
	if VT.settings[name] == nil or VT.settings[name] == value then
		return
	end

	VT.settings[name] = value
	ModKit.save(VT.settings)

	for _, fn in ipairs(VT.listeners[name] or {}) do
		VT.call(fn, value)
	end

	ModKit.refresh("vt_" .. name)
end

function VT.viewports()
	local vpm = managers and managers.viewport

	return vpm and vpm.viewports and vpm:viewports() or {}
end

function VT.reapply_feeders()
	for _, svp in ipairs(VT.viewports()) do
		if svp._env_handler then
			svp._env_handler:force_apply_feeders()
		end
	end
end

local IDS_WORLD = "World"
local IDS_SHADOW_PROCESSOR = Idstring("shadow_processor")
local IDS_SHADOW_RENDERING = Idstring("shadow_rendering")
local IDS_IDENTITY = Idstring("identity")
local IDS_SHADOW_MODIFIER = Idstring("shadow_modifier")
local IDS_DEFERRED = Idstring("deferred")
local IDS_SHADOW = Idstring("shadow")
local IDS_FADEOUT_BLEND = Idstring("fadeout_blend")

local NS = {
	SHADOW_MODIFIER_ID = Idstring("post_effect/shadow_processor/shadow_rendering/shadow_modifier"):key(),
	SUN = 1,
	fadeout_orig = setmetatable({}, { __mode = "k" })
}

VT.shadows = NS

local function entry(name, x, y, z)
	return { Idstring(name), Vector3(x, y, z), Idstring(name):key() }
end

NS.NO_SHADOW = {
	entry("slice0", 0, 0.0025, 0),
	entry("slice1", 0, 0.005, 0),
	entry("slice2", 0, 0.01, 0),
	entry("slice3", 0, 0.02, 0),
	entry("shadow_slice_depths", 0.0025, 0.005, 0.01),
	entry("shadow_slice_overlap", 0.0025, 0.005, 0.01)
}

NS.NO_SHADOW_BY_KEY = {}

for _, e in ipairs(NS.NO_SHADOW) do
	NS.NO_SHADOW_BY_KEY[e[3]] = e[2]
end

NS.SLICE2_KEY = Idstring("slice2"):key()

local function sun_material(vp)
	local effect = vp:get_post_processor_effect(IDS_WORLD, IDS_DEFERRED)
	local modifier = effect and effect:modifier(IDS_SHADOW)

	return modifier and modifier:material()
end

function NS.set_sun(vp)
	if not (vp and alive(vp)) then
		return false
	end

	local material = sun_material(vp)

	if not material then
		return false
	end

	if NS.fadeout_orig[vp] == nil then
		NS.fadeout_orig[vp] = material:get_variable(IDS_FADEOUT_BLEND)
	end

	material:set_variable(IDS_FADEOUT_BLEND, NS.SUN)

	return true
end

local function write_values(vp)
	local effect = vp:get_post_processor_effect(IDS_WORLD, IDS_SHADOW_PROCESSOR, IDS_SHADOW_RENDERING)
	local modifier = effect and effect:modifier(IDS_SHADOW_MODIFIER)
	local material = modifier and modifier:material()

	if material then
		for _, e in ipairs(NS.NO_SHADOW) do
			material:set_variable(e[1], e[2])
		end
	end

	local sun = NS.set_sun(vp)

	if material then
		vp:set_post_processor_effect(IDS_WORLD, IDS_SHADOW_PROCESSOR, IDS_IDENTITY)
	end

	return material ~= nil or sun
end

function NS.apply(svp, force)
	if not VT.settings.shadows then
		return false
	end

	local vp = svp and svp._vp

	if not (vp and alive(vp)) then
		return false
	end

	if not force and svp._ns_done then
		return false
	end

	local ok, found = VT.call(write_values, vp)

	if not ok then
		svp._ns_done = true

		return false
	end

	if found then
		svp._ns_done = true
		NS.applied_count = (NS.applied_count or 0) + 1
	end

	return found
end

function NS.apply_all(vpm, force)
	vpm = vpm or (managers and managers.viewport)

	if not (vpm and vpm.viewports) then
		return 0
	end

	local changed = 0

	for _, svp in ipairs(vpm:viewports()) do
		if NS.apply(svp, force) then
			changed = changed + 1
		end
	end

	return changed
end

function NS.restore(svp)
	local vp = svp and svp._vp

	svp._ns_done = nil

	if not (vp and alive(vp)) then
		return
	end

	vp:set_post_processor_effect(IDS_WORLD, IDS_SHADOW_PROCESSOR, IDS_SHADOW_RENDERING)

	local orig = NS.fadeout_orig[vp]
	local material = orig ~= nil and sun_material(vp)

	if material then
		material:set_variable(IDS_FADEOUT_BLEND, orig)
	end
end

local Proxy = {}

function Proxy.__index(t, k)
	local method = Proxy[k]

	if method ~= nil then
		return method
	end

	local material = rawget(t, "_material")
	local value = material and material[k]

	if type(value) == "function" then
		return function(_, ...)
			return value(material, ...)
		end
	end

	return value
end

local key_cache = setmetatable({}, { __mode = "k" })

function Proxy:set_variable(name, value, ...)
	if VT.settings.shadows then
		local key = name and key_cache[name]

		if key == nil and name and name.key then
			key = name:key()
			key_cache[name] = key
		end

		local override = key and NS.NO_SHADOW_BY_KEY[key]

		if override then
			value = override

			if key == NS.SLICE2_KEY then
				VT.call(NS.set_sun, rawget(self, "_vp"))
			end
		end
	end

	return rawget(self, "_material"):set_variable(name, value, ...)
end

function NS.shadow_feed(material, vp)
	if not material then
		return material
	end

	return setmetatable({ _material = material, _vp = vp }, Proxy)
end

local SKY = {}

VT.sky = SKY

function SKY.strip(params)
	if type(params) ~= "table" then
		return params
	end

	local cut

	for i = 1, 8 do
		if params[i] == "Underlay" then
			cut = i

			break
		end
	end

	if not cut then
		return params
	end

	local n = cut - 1

	while n > 0 and params[n] == nil do
		n = n - 1
	end

	local out = {}

	for j = 1, n do
		out[j] = params[j]
	end

	return out
end

function SKY.update(svp)
	local params = svp and svp._render_params

	if type(params) ~= "table" then
		return
	end

	local stripped = SKY.strip(params)

	if stripped ~= params then
		svp._vt_full_params = params
	end

	if VT.settings.skybox then
		svp._render_params = stripped
	elseif stripped == params and params[1] == "World" and params[2] then
		local full = svp._vt_full_params

		svp._render_params = full and full[2] == params[2] and full or { "World", params[2], nil, "Underlay", params[2] }
	end
end

function SKY.set_global()
	local rd = Global and Global.render_debug

	if rd then
		rd.render_sky = not VT.settings.skybox
	end
end

VT.on_change("fullbright", VT.reapply_feeders)
VT.on_change("reflections", VT.reapply_feeders)

VT.on_change("skybox", function()
	SKY.set_global()

	for _, svp in ipairs(VT.viewports()) do
		SKY.update(svp)
	end

	VT.reapply_feeders()
end)

VT.on_change("shadows", function(on)
	for _, svp in ipairs(VT.viewports()) do
		if on then
			NS.apply(svp, true)
		else
			NS.restore(svp)
		end
	end

	VT.reapply_feeders()
end)

