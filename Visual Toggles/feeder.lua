local G = _G

dofile(G.ModPath .. "core.lua")

local VT = G.VisualToggles

core:module("CoreEnvironmentFeeder")

if PostAmbientColorFeeder._vt_hooked then
	return
end

PostAmbientColorFeeder._vt_hooked = true

local ids_apply_ambient_id = Idstring("post_effect/deferred/deferred_lighting/apply_ambient"):key()
local ids_deferred = Idstring("deferred")
local ids_deferred_lighting = Idstring("deferred_lighting")
local ids_apply_ambient = Idstring("apply_ambient")

local function material_of(handler, viewport, scene)
	return handler:_get_post_processor_modifier_material(viewport, scene, ids_apply_ambient_id, ids_deferred, ids_deferred_lighting, ids_apply_ambient)
end

local function wrap(cls, feature, apply)
	if not cls then
		return
	end

	local orig = cls.apply

	cls.apply = function(self, handler, viewport, scene)
		if VT.settings[feature] then
			return apply(self, handler, viewport, scene)
		end

		return orig(self, handler, viewport, scene)
	end
end

local function set_var(name, value_of)
	local ids_var = Idstring(name)

	return function(self, handler, viewport, scene)
		material_of(handler, viewport, scene):set_variable(ids_var, value_of(self))
	end
end

local function white()
	local l = VT.FULLBRIGHT_LEVEL

	return Vector3(l, l, l)
end

local function one()
	return 1
end

local function zero()
	return 0
end

wrap(PostAmbientColorFeeder, "fullbright", set_var("ambient_color", white))
wrap(PostAmbientColorScaleFeeder, "fullbright", set_var("ambient_color", white))
wrap(PostSkyTopColorFeeder, "fullbright", set_var("sky_top_color", white))
wrap(PostSkyTopColorScaleFeeder, "fullbright", set_var("sky_top_color", white))
wrap(PostSkyBottomColorFeeder, "fullbright", set_var("sky_bottom_color", white))
wrap(PostSkyBottomColorScaleFeeder, "fullbright", set_var("sky_bottom_color", white))
wrap(PostAmbientScaleFeeder, "fullbright", set_var("ambient_scale", one))
wrap(PostAmbientFalloffScaleFeeder, "fullbright", set_var("ambient_falloff_scale", zero))

local black = Vector3(0, 0, 0)
local SKY_FOG_RANGE = 240000

local function no_color()
	return black
end

local function fog_range(self)
	return math.min(tonumber(self._current) or SKY_FOG_RANGE, SKY_FOG_RANGE)
end

wrap(PostFogStartColorFeeder, "skybox", set_var("fog_start_color", no_color))
wrap(PostFogFarLowColorFeeder, "skybox", set_var("fog_far_low_color", no_color))
wrap(PostFogMaxRangeFeeder, "skybox", set_var("fog_max_range", fog_range))
wrap(PostFogMaxDensityFeeder, "skybox", set_var("fog_max_density", one))

wrap(CubeMapTextureFeeder, "reflections", function()
	local gt = G.managers and G.managers.global_texture

	if gt then
		gt:set_texture("current_global_texture", nil)
	end
end)
