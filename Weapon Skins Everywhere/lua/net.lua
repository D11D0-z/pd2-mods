if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

local MSG = "WSE_melee"
Global.wse_peer_melee = Global.wse_peer_melee or {}

function WSE:encode_melee()
	local melee_id = managers.blackmarket and managers.blackmarket:equipped_melee_weapon()
	if not melee_id then
		return nil
	end
	local c = self.settings.melee_skins and self:melee_cosmetics(melee_id)
	if not c then
		return melee_id .. "|none"
	end
	return table.concat({ melee_id, c.id, c.quality or "mint", tostring(c.color_index or 1), tostring(c.pattern_scale or "") }, "|")
end

function WSE.decode_melee(data)
	local p = string.split(data or "", "|", true)
	if #p < 2 or p[2] == "none" then
		return { melee_id = p[1] }
	end
	if not tweak_data.blackmarket.weapon_skins[p[2]] then
		return { melee_id = p[1] }
	end
	return {
		melee_id = p[1],
		cos = {
			id = p[2],
			instance_id = p[2],
			quality = p[3] ~= "" and p[3] or "mint",
			color_index = tonumber(p[4]) or 1,
			pattern_scale = tonumber(p[5])
		}
	}
end

function WSE:send_melee(peer_id)
	if not self.settings.sync_melee then
		return
	end
	if not NetworkHelper or not NetworkHelper:IsMultiplayer() then
		return
	end
	local data = self:encode_melee()
	if not data then
		return
	end
	if peer_id then
		NetworkHelper:SendToPeer(peer_id, MSG, data)
	elseif data ~= self._last_sent then
		self._last_sent = data
		NetworkHelper:SendToPeers(MSG, data)
	end
end

if RequiredScript == "lib/managers/menumanager" then
	NetworkHelper:AddReceiveHook(MSG, "WSE_melee_recv", function(data, sender)
		local rec = WSE.decode_melee(data)
		Global.wse_peer_melee[sender] = rec
		WSE:log("peer", sender, "melee", rec.melee_id, rec.cos and rec.cos.id or "none")

		local td = rec.melee_id and tweak_data.blackmarket.melee_weapons[rec.melee_id]
		if rec.cos and td and td.third_unit and game_state_machine and not game_state_machine:current_state_name():match("menu") then
			WSE:preload_melee_skin(td.third_unit, rec.cos)
		end
	end)

	Hooks:Add("BaseNetworkSessionOnPeerEnteredLobby", "WSE_melee_peer_lobby", function(peer, peer_id)
		WSE:send_melee(peer_id)
	end)
	Hooks:Add("NetworkManagerOnPeerAdded", "WSE_melee_peer_added", function(peer, peer_id)
		DelayedCalls:Add("WSE_melee_send_" .. tostring(peer_id), 2, function()
			WSE:send_melee(peer_id)
		end)
	end)
	Hooks:Add("BaseNetworkSessionOnLoadComplete", "WSE_melee_load", function()
		WSE._last_sent = nil
		WSE:send_melee()
	end)
	Hooks:Add("BaseNetworkSessionOnPeerRemoved", "WSE_melee_peer_removed", function(peer, peer_id)
		Global.wse_peer_melee[peer_id] = nil
	end)

	Hooks:PostHook(MenuCallbackHandler, "_update_outfit_information", "WSE_melee_outfit", function()
		WSE:send_melee()
	end)

	local set = WSE.set_melee_cosmetics
	function WSE:set_melee_cosmetics(...)
		set(self, ...)
		self:send_melee()
	end
elseif RequiredScript == "lib/units/beings/player/huskplayermovement" then
	Hooks:PostHook(HuskPlayerMovement, "anim_cbk_spawn_melee_item", "WSE_melee_husk", function(self)
		local unit = self._melee_item_unit
		local session = managers.network and managers.network:session()
		local peer = session and session:peer_by_unit(self._unit)
		if not alive(unit) or not peer then
			return
		end
		local rec = Global.wse_peer_melee[peer:id()]
		local melee_id = peer:melee_id()
		local td = tweak_data.blackmarket.melee_weapons[melee_id]
		if not rec or not rec.cos or rec.melee_id ~= melee_id or not td or not td.third_unit then
			return
		end
		local ok, err = pcall(WSE.apply_skin_to_unit, WSE, unit, td.third_unit, rec.cos)
		if not ok then
			WSE:log("peer melee skin failed:", err)
		end
	end)
end
