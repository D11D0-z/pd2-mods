local old_selection_index = RaycastWeaponBase.selection_index

function RaycastWeaponBase:selection_index(self_obj)
    if self._unit and alive(self._unit) then
        local inventory = managers.player and managers.player:player_unit() and managers.player:player_unit():inventory()
        if inventory then
            for slot_index, selection in pairs(inventory._available_selections or {}) do
                if selection.unit == self._unit then
                    return slot_index
                end
            end
        end
    end

    return old_selection_index(self)
end
