if not ContractBoxGui or ContractBoxGui._vgf_installed then
	return
end
ContractBoxGui._vgf_installed = true

local REFRESH = 0.2
local MOVE_PX = 1
local math_abs = math.abs
local update_character_original = ContractBoxGui.update_character

function ContractBoxGui:update_character(peer_id)
	local session = managers.network:session()
	if _G.IS_VR or not peer_id or not session then
		return update_character_original(self, peer_id)
	end

	local peer = session:peer(peer_id)
	local name, level, rank
	if peer then
		name = peer:name()
		if peer == session:local_peer() then
			level = managers.experience:current_level()
			rank = managers.experience:current_rank()
		else
			level = peer:level()
			rank = peer:rank()
		end
	end
	local spree = managers.crime_spree and managers.crime_spree:get_peer_spree_level(peer_id)
	local enabled = self._enabled and true or false
	local now = Application:time()

	local cache = self._vgf_labels
	if not cache then
		cache = {}
		self._vgf_labels = cache
	end
	local c = cache[peer_id]
	local label = self._peers and self._peers[peer_id]

	local x, y
	if peer then
		local pos = managers.menu_scene:character_screen_position(peer_id)
		if not pos then
			return update_character_original(self, peer_id)
		end
		x, y = pos.x, pos.y
	end

	if c and alive(label) and now < c.next_t and c.peer == peer and c.name == name and c.level == level
		and c.rank == rank and c.spree == spree and c.enabled == enabled
		and (not peer or (math_abs(x - c.x) <= MOVE_PX and math_abs(y - c.y) <= MOVE_PX)) then
		return
	end

	update_character_original(self, peer_id)

	c = c or {}
	cache[peer_id] = c
	c.peer, c.name, c.level, c.rank, c.spree, c.enabled = peer, name, level, rank, spree, enabled
	c.x, c.y = x, y
	c.next_t = now + REFRESH
end
