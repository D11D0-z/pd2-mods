if not MenuSceneManager or MenuSceneManager._vgf_installed then
	return
end
MenuSceneManager._vgf_installed = true

local ids_spine = Idstring("Spine")
local tmp_pos = Vector3()
local tmp_off = Vector3()

function MenuSceneManager:character_screen_position(peer_id)
	local unit = self._lobby_characters[peer_id]

	if unit and alive(unit) then
		local is_me = peer_id == managers.network:session():local_peer():id()
		local peer_3_x_offset = 0

		if peer_id == 3 then
			peer_3_x_offset = is_me and -20 or -40
		end

		local peer_y_offset = 0

		if peer_id == 2 then
			peer_y_offset = is_me and -3 or 0
		elseif peer_id == 3 then
			peer_y_offset = is_me and -7 or 0
		elseif peer_id == 4 then
			peer_y_offset = is_me and 5 or 0
		end

		unit:get_object(ids_spine):m_position(tmp_pos)
		mvector3.set_static(tmp_off, peer_3_x_offset, 0, -5 + 15 * (peer_id % 4) + peer_y_offset)
		mvector3.add(tmp_pos, tmp_off)

		return self._workspace:world_to_screen(self._camera_object, tmp_pos)
	end
end
