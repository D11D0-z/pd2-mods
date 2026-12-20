local old_get_weapon_category = BlackMarketManager.get_weapon_category

function BlackMarketManager:get_weapon_category(category)
    local weapon_index = {
        primaries = 2,
        secondaries = 1
    }
    local reverse_weapon_index = {
        primaries = 1,
        secondaries = 2
    }
    local selection_index = weapon_index[category] or 1
    local t = {}

    for weapon_name, weapon_data in pairs(self._global.weapons) do
        if weapon_data.selection_index == selection_index then
            table.insert(t, weapon_data)
            t[#t].weapon_id = weapon_name
        elseif weapon_data.selection_index == reverse_weapon_index[category] then
            local clone_data = deep_clone(weapon_data)
            clone_data.selection_index = reverse_weapon_index[category] or 1
            table.insert(t, clone_data)
            t[#t].weapon_id = weapon_name
        end
    end

    return t
end
