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

local ZFIGHT_OFFSET = 10

local SPHERE_QUALITY = 4

local offset_pos1 = Vector3(0,0,ZFIGHT_OFFSET)
local offset_pos2 = Vector3(0,0,5)
local tmp_pos1 = Vector3()
local tmp_pos2 = Vector3()

local mvec_set = mvector3.set
local mvec_add = mvector3.add
local mvec_sub = mvector3.subtract

Hooks:PostHook(SmokeScreenEffect,"update","molotovvisualizer_smokescreengrenade",function(self, t, dt)
	if self._timer then
		if self._radius and self._position then
			local draw_shape_mode
			local mv_brush
			local player = managers.player:local_player()

			local is_in_smoke
			if alive(player) then
				local mov_ext = player:movement()
				local m_pos = mov_ext and mov_ext:m_pos()
				is_in_smoke = m_pos and self:is_in_smoke(m_pos)
			end

			if is_in_smoke then

				mv_brush = get_brush(MolotovVisualizer.settings.smokein_color_str, MolotovVisualizer.settings.smokein_color_alpha)
				draw_shape_mode = MolotovVisualizer.settings.smokein_shape_draw_mode
			else
				mv_brush = get_brush(MolotovVisualizer.settings.smokeout_color_str, MolotovVisualizer.settings.smokeout_color_alpha)
				draw_shape_mode = MolotovVisualizer.settings.smokeout_shape_draw_mode
			end

			if draw_shape_mode == 1 then
				return
			end
			if draw_shape_mode == 2 then
				mvec_set(tmp_pos1,self._position)

				mvec_set(tmp_pos2,tmp_pos1)
				mvec_add(tmp_pos2,offset_pos2)

				mvec_sub(tmp_pos1,offset_pos1)

				mv_brush:cylinder(tmp_pos1,tmp_pos2,self._radius)
			elseif draw_shape_mode == 3 then
				mv_brush:sphere(self._position,self._radius,SPHERE_QUALITY)
			end
		end
	end
end)
