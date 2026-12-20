local old_internal_load = PlayerManager._internal_load
function PlayerManager:_internal_load(...)
    local player = self:player_unit()
    local inventory = player and player:inventory()
    if inventory then
        inventory._awps_targets = { 1, 2 }
    end
    local results = { pcall(old_internal_load, self, ...) }
    if inventory then
        inventory._awps_targets = nil
    end
    if not results[1] then
        error(results[2], 0)
    end
    return unpack(results, 2)
end
