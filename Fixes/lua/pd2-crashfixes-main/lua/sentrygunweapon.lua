local _fire = SentryGunWeapon.fire
function SentryGunWeapon:fire(...)
    if not self._muzzle_effect_table then
        return
    end
    return _fire(self, ...)
end

local __fire_raycast = SentryGunWeapon._fire_raycast
function SentryGunWeapon:_fire_raycast(...)
    if not self._setup then
        return
    end
    return __fire_raycast(self, ...)
end
