local EHI = EHI_CAI
if EHI:CheckHook("tweak_data") then
    return
end
dofile(EHI.LuaPath .. "tweak_data/EHICAITweakData.lua")
tweak_data.ehi_cai = EHICAITweakData:new(tweak_data)

function table.remove_key(map, key)
    local value = map[key]
    map[key] = nil
    return value
end
