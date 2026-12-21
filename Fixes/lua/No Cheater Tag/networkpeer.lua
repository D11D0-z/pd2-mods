local NP = rawget(_G, "NetworkPeer")

if not NP or not FixesMerge.once(NP, "no_cheater_tag") then
	return
end

local mark_cheater = NP.mark_cheater

function NP:mark_cheater(reason, auto_kick, ...)
	if auto_kick and Global.game_settings.auto_kick then
		mark_cheater(self, reason, auto_kick, ...)
		self._cheater = nil
	end
end
