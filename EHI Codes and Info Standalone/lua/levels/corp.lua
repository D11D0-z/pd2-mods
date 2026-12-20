local EHI = EHI_CAI
local SF = EHI.SpecialFunctions

local triggers =
{
    [102954] = { id = "ColorCodes", special_function = SF.RemoveTracker },
    [101944] = { id = "ColorCodes", special_function = SF.RemoveTracker }
}
local keypad_units =
{
    red =
    {
        unit_ids = { 102867, 102868, 102869 }
    },
    green =
    {
        unit_ids = { 102870, 102871, 102872 }
    },
    blue =
    {
        unit_ids = { 102873, 102874, 102875 }
    }
}
EHI:HookColorCodes(keypad_units, {
    precheck = function()
        return EHI.Mission._utils:IsMissionElementEnabled(EHI:GetInstanceElementID(100050, 11090))
    end
})
if EHI.IsClient then
    local Utils = EHI.TrackerUtils
    local codes = Utils:CacheColorCodesNumbers(keycode_units)
    local color_map = Utils:GetColorCodesMap()
    EHI.Trigger:AddLoadSyncFunction(function(self, alarm)
        if self._cache.code_func_precheck() then
            return
        elseif managers.game_play_central:IsMissionUnitEnabled(EHI:GetInstanceUnitID(100184, 14910)) then
            return
        end
        local wd = managers.worlddefinition
        local bg = Idstring("g_top_opened")
        for color, data in pairs(keycode_units) do
            for _, unit_id in ipairs(data.unit_ids) do
                local unit = wd:get_unit(unit_id)
                if unit and managers.game_play_central:IsMissionUnitEnabled(unit_id) then
                    local code = Utils:CheckIfCodeIsVisible(codes, bg, unit, color)
                    if code then
                        self:CreateColorCodeTracking(color, code, unit_id, color_map[color])
                        break
                    end
                end
            end
        end
    end)
end

EHI.Mission:ParseMissionTriggers(triggers)
