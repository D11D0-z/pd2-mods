TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.show_mods_local_peer_networkpeer then

	local orig_peer_init = NetworkPeer.init
	function NetworkPeer:init(...)
		orig_peer_init(self, ...)

		local local_peer = false
		if self._rpc then
			if self._rpc:ip_at_index(0) == Network:self(SystemInfo:matchmaking_protocol()):ip_at_index(0) then
				local_peer = true
			end

		end

		if local_peer
			and MenuCallbackHandler.build_mods_list
		then
			self._mods = self._mods or {}
			for k,v in ipairs(MenuCallbackHandler:build_mods_list() or {}) do
				self:register_mod(v[2], v[1])
			end
		end
	end
end

if not TheFixesPreventer.crash_mod_list_encoding_networkpeer then

	if TheFixesLib and TheFixesLib.utf8_validator then
		local filter = function(s)
			local ok, i = TheFixesLib.utf8_validator(s)
			if ok then return s end
			return "[unknown]"
		end

		local orig_register_mod = NetworkPeer.register_mod
		function NetworkPeer:register_mod(id, friendly, ...)

			id = filter(id)
			friendly = filter(friendly)

			return orig_register_mod(self, id, friendly, ...)
		end
	end
end
