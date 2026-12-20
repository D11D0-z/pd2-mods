local draw_shape_mode = 1
local ZFIGHT_OFFSET = 10
local mv_brush = Draw:brush(Color(0,1,0):with_alpha(0.5))
local SPHERE_QUALITY = 4

local offset_pos1 = Vector3(0,0,ZFIGHT_OFFSET)
local offset_pos2 = Vector3(0,0,5)
local tmp_pos1 = Vector3()
local tmp_pos2 = Vector3()

local mvec_set = mvector3.set
local mvec_add = mvector3.add
local mvec_sub = mvector3.subtract

Hooks:Register("Callback_MolotovVisualizer_OnMolotovSettingsChanged")
Hooks:Add("Callback_MolotovVisualizer_OnMolotovSettingsChanged","molotovvisualizer_reapply_molotov_settings",function(settings,color)
	if color then
		mv_brush:set_color(color)
	end
	if settings then
		if settings.molotov_shape_draw_mode then
			draw_shape_mode = settings.molotov_shape_draw_mode
		end

	end
end)

Hooks:PostHook(EnvironmentFire,"update","molotovvisualizer_environmentfire_update",function(self,unit,t,dt)
	if draw_shape_mode == 1 then
		return
	end
	if self._burn_duration > 0 then
		for i, damage_effect_entry in pairs(self._molotov_damage_effect_table) do

			if alive(damage_effect_entry.body) and damage_effect_entry.body ~= nil then
				local radius = self._range * (i == 1 and 1.5 or 1)
				mvec_set(tmp_pos1,damage_effect_entry.effect_current_position)

				if draw_shape_mode == 2 then

					mvec_set(tmp_pos2,tmp_pos1)
					mvec_add(tmp_pos2,offset_pos2)

					mvec_sub(tmp_pos1,offset_pos1)

					mv_brush:cylinder(tmp_pos1,tmp_pos2,radius)
				elseif draw_shape_mode == 3 then
					mv_brush:sphere(tmp_pos1,radius,SPHERE_QUALITY)
				end

			end
		end
	end
end)
