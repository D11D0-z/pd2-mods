local _is_part_valid = WeaponFactoryManager.is_part_valid
function WeaponFactoryManager:is_part_valid(part_id)
    local tw = tweak_data.weapon
    local twf = tw and tw.factory
    if type(part_id) ~= "string" then
        return false
    end
    if not (twf and twf.parts) then
        return false
    end

    return _is_part_valid(self, part_id)
end

local _get_weapon_id_by_factory_id = WeaponFactoryManager.get_weapon_id_by_factory_id
function WeaponFactoryManager:get_weapon_id_by_factory_id(factory_id)
    if not factory_id or not tweak_data.weapon.factory[factory_id] then
        return
    end
    return _get_weapon_id_by_factory_id(self, factory_id)
end

local _get_factory_id_by_weapon_id = WeaponFactoryManager.get_factory_id_by_weapon_id
function WeaponFactoryManager:get_factory_id_by_weapon_id(weapon_id)
    if not weapon_id or not tweak_data.weapon[weapon_id] then
        return
    end
    return _get_factory_id_by_weapon_id(self, weapon_id)
end
