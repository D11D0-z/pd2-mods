local EHI = EHI_CAI
local SF = EHI.SpecialFunctions

local triggers =
{
    [101652] = { id = "ColorCodes", special_function = SF.RemoveTracker }
}

local dah_laptop_codes =
{
    red = 1900,
    green = 2100,
    blue = 2300
}
EHI:HookColorCodes(dah_laptop_codes, { unit_id_all = 100052, remove_on_alarm = true })
if EHI.IsClient then
    local Utils = EHI.TrackerUtils
    local codes = Utils:CacheColorCodesNumbers(dah_laptop_codes)
    local color_map = Utils:GetColorCodesMap()
    EHI.Trigger:AddLoadSyncFunction(function(self, alarm)
        if not alarm then
            local bg = Idstring("g_code_screen")
            for color, data in pairs(dah_laptop_codes) do
                local unit_id = EHI:GetInstanceUnitID(100052, data)
                local unit = managers.worlddefinition:get_unit(unit_id)
                local code = Utils:CheckIfCodeIsVisible(codes, bg, unit, color)
                if code then
                    self:CreateColorCodeTracking(color, code, unit_id, color_map[color])
                end
            end
        end
    end)
end

EHI.Mission:ParseMissionTriggers(triggers)
