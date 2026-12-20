local brushes = {}
local function get_brush(str, alpha)
	local by_alpha = brushes[str]
	if not by_alpha then
		by_alpha = {}
		brushes[str] = by_alpha
	end
	local brush = by_alpha[alpha]
	if not brush then
		brush = Draw:brush(Color(str):with_alpha(alpha))
		by_alpha[alpha] = brush
	end
	return brush
end

local hook_class
local hook_id

local ZFIGHT_OFFSET = 10

local SPHERE_QUALITY = 4

local offset_pos1 = Vector3(0,0,ZFIGHT_OFFSET)
local offset_pos2 = Vector3(0,0,5)
local tmp_pos1 = Vector3()
local tmp_pos2 = Vector3()

local mvec_set = mvector3.set
local mvec_add = mvector3.add
local mvec_sub = mvector3.subtract

local function clbk_update(self, unit, t, dt)

	local draw_shape_mode = MolotovVisualizer.settings.grenade_shape_draw_mode
	if draw_shape_mode == 1 then
		return
	end
	local mv_brush = get_brush(MolotovVisualizer.settings.grenade_color_str, MolotovVisualizer.settings.grenade_color_alpha)
	local id = self:projectile_entry()
	local td = id and tweak_data.blackmarket.projectiles[id]
	if td and td.is_a_grenade and not td.impact_detonation and self._range then

		if draw_shape_mode == 2 then
			mvec_set(tmp_pos1,unit:position())

			mvec_set(tmp_pos2,tmp_pos1)
			mvec_add(tmp_pos2,offset_pos2)

			mvec_sub(tmp_pos1,offset_pos1)

			mv_brush:cylinder(tmp_pos1,tmp_pos2,self._range)
		elseif draw_shape_mode == 3 then
			mv_brush:sphere(unit:position(),self._range,SPHERE_QUALITY)
		end
	end
end

local required_script = string.lower(RequiredScript)
if required_script == "lib/units/weapons/grenades/grenadebase" then
	hook_class = GrenadeBase
	hook_id = "molotovvisualizer_grenadebase_update"
elseif required_script == "lib/units/weapons/grenades/poisongasgrenade" then
	hook_class = PoisonGasGrenade
	hook_id = "molotovvisualizer_poisongasgrenade_update"
elseif required_script == "lib/units/weapons/grenades/stickygrenade" then

	hook_class = StickyGrenade
	hook_id = "molotovvisualizer_stickygrenade_update"

	Hooks:PreHook(hook_class,"update",hook_id,function(self, unit, t, dt)
		local draw_shape_mode = MolotovVisualizer.settings.grenade_shape_draw_mode
		if draw_shape_mode == 1 then
			return
		end
		local mv_brush = get_brush(MolotovVisualizer.settings.grenade_color_str, MolotovVisualizer.settings.grenade_color_alpha)
		local id = self:projectile_entry()
		local td = id and tweak_data.blackmarket.projectiles[id]
		if td and td.is_a_grenade and self._range and self._destroy_listener_id then
			if draw_shape_mode == 2 then
				mvec_set(tmp_pos1,unit:position())

				mvec_set(tmp_pos2,tmp_pos1)
				mvec_add(tmp_pos2,offset_pos2)

				mvec_sub(tmp_pos1,offset_pos1)

				mv_brush:cylinder(tmp_pos1,tmp_pos2,self._range)
			elseif draw_shape_mode == 3 then
				mv_brush:sphere(unit:position(),self._range,SPHERE_QUALITY)
			end
		end
	end)

	return
elseif required_script == "lib/units/weapons/grenades/m79grenadebase" then
	hook_class = M79GrenadeBase
	hook_id = "molotovvisualizer_m79grenade_update"

else
	return
end

Hooks:PreHook(hook_class,"update",hook_id,clbk_update)
