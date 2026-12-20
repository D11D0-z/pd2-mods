local __on_enter_ammo_efficiency_event = PlayerManager._on_enter_ammo_efficiency_event
function PlayerManager:_on_enter_ammo_efficiency_event()
	if not self._ammo_efficiency then
        return
    end
    return __on_enter_ammo_efficiency_event(self)
end

local _upgrade_value = PlayerManager.upgrade_value
function PlayerManager:upgrade_value(category, upgrade, default)
    if not self._global then
        return default or 0
    end
    return _upgrade_value(self, category, upgrade, default)
end

local _add_special = PlayerManager.add_special
function PlayerManager:add_special(...)
    if not managers.hud then
        return
    end
    return _add_special(self, ...)
end

local _spawned_player = PlayerManager.spawned_player
function PlayerManager:spawned_player(id, unit)
    if type(unit) ~= "userdata" then
        return
    end
    if id == 1 and not (unit.inventory and unit:inventory()) then
        return
    end
    return _spawned_player(self, id, unit)
end

local _set_synced_grenades = PlayerManager.set_synced_grenades
function PlayerManager:set_synced_grenades(peer_id, grenade, amount, register_peer_id)
    if not tweak_data.blackmarket.projectiles[grenade] then
        return
    end
    return _set_synced_grenades(self, peer_id, grenade, (tonumber(amount) or 0), register_peer_id)
end
