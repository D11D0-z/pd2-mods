TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.mute_contractor_fixes then

    for _, id in ipairs({ 100210, 101264, 101270, 101357, 101824, 101825, 101826, 101827, 101835, 101517, 101837, 101838, 101839, 101840, 101841, 101842, 101843 }) do
        local element = managers.mission:get_element_by_id(id)
        if element then
            element._values.can_not_be_muted = true
        end
    end
end
