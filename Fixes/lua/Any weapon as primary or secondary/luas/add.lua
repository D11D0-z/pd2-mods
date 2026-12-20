local old_add_unit = PlayerInventory.add_unit
function PlayerInventory:add_unit(new_unit, is_equip, equip_is_instant)
    local targets = self._awps_targets
    if targets and #targets > 0 and new_unit and new_unit:base() and new_unit:base().get_use_data then
        local target = table.remove(targets, 1)
        local use_data = new_unit:base():get_use_data(self._use_data_alias)
        if use_data and target and use_data.selection_index ~= target then
            use_data.selection_index = target
        end
    end

    return old_add_unit(self, new_unit, is_equip, equip_is_instant)
end
