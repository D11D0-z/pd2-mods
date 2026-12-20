if not rawget(_G, "RecentPlayers") then
	dofile(ModPath .. "lua/core.lua")
end

local RP = _G.RecentPlayers

if not BaseNetworkSession or BaseNetworkSession._recent_players_hooked then
	return
end

BaseNetworkSession._recent_players_hooked = true

Hooks:PostHook(BaseNetworkSession, "add_peer", "RecentPlayers_add_peer", function(self, ...)
	local _, peer = Hooks:GetReturn()

	if type(peer) == "table" then
		local ok, err = pcall(RP.seen, peer, true)

		if not ok then
			RP.log("could not record a player: " .. tostring(err))
		end
	end
end)

Hooks:PreHook(BaseNetworkSession, "remove_peer", "RecentPlayers_remove_peer", function(self, peer)
	if peer then
		pcall(RP.seen, peer, false)
	end
end)
