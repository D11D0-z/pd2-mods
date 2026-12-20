TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.mute_contractor_fixes then
    for i = 103882, 103884, 1 do
        local element = managers.mission:get_element_by_id(i)
        if element then
            element._values.can_not_be_muted = true
        end
    end
end

if Network:is_client() then
    return
end

for _, id in ipairs({105221, 105222, 100495, 100499}) do
    local unit = managers.worlddefinition:get_unit(id)
    if unit then
        managers.game_play_central:mission_disable_unit(unit)
    end
end

local element = managers.mission:get_element_by_id(100855)
if element then
    element:set_enabled(false)
end
