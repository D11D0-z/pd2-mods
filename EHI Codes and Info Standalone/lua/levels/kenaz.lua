local EHI = EHI_CAI

local triggers = {}

local keycode_units =
{
    red =
    {
        unit_id = 100000,
        indexes = { 28250, 15020, 15120 }
    },
    green =
    {
        unit_ids = { 100125, 100113, 100224, 100225, 100007, 100290 },
        indexes = { 21500, 25000, 31225 }
    },
    blue =
    {
        unit_ids = { 100061, 100064 },
        index = 15370
    }
}
EHI:HookColorCodes(keycode_units, {
    precheck = function()
        return managers.preplanning:IsAssetBought(101826)
    end
})
triggers[102761] = { special_function = EHI.Trigger:RegisterCustomSF(function(self, trigger, element, enabled)
    if enabled then
        self._code:Remove("ColorCodes")
    end
end) }
triggers[101357] = triggers[102761]
if EHI.IsClient then
    local Utils = EHI.TrackerUtils
    local codes = Utils:CacheColorCodesNumbers(keycode_units)
    local color_map = Utils:GetColorCodesMap()
    EHI.Trigger:AddLoadSyncFunction(function(self, alarm)
        if managers.preplanning:IsAssetBought(101826) then
            return
        elseif self._utils:IsMissionElementDisabled(100851) then
            return
        elseif managers.game_play_central:IsMissionUnitEnabled(EHI:GetInstanceUnitID(100184, 66615)) then
            return
        end
        local wd = managers.worlddefinition
        local bg = Idstring("g_top_opened")
        for color, data in pairs(keycode_units) do
            if data.unit_ids then
                for _, unit_id in ipairs(data.unit_ids) do
                    if data.indexes then
                        for _, index in ipairs(data.indexes) do
                            local unit = wd:get_unit(EHI:GetInstanceUnitID(unit_id, index))
                            local code = Utils:CheckIfCodeIsVisible(codes, bg, unit, color)
                            if code then
                                self:CreateColorCodeTracking(color, code, unit_id, color_map[color])
                                break
                            end
                        end
                    else
                        local unit = wd:get_unit(EHI:GetInstanceUnitID(unit_id, data.index))
                        local code = Utils:CheckIfCodeIsVisible(codes, bg, unit, color)
                        if code then
                            self:CreateColorCodeTracking(color, code, unit_id, color_map[color])
                            break
                        end
                    end
                end
            else
                local unit_id = data.unit_id
                if data.indexes then
                    for _, index in ipairs(data.indexes) do
                        local unit = wd:get_unit(EHI:GetInstanceUnitID(unit_id, index))
                        local code = Utils:CheckIfCodeIsVisible(codes, bg, unit, color)
                        if code then
                            self:CreateColorCodeTracking(color, code, unit_id, color_map[color])
                            break
                        end
                    end
                else
                    local unit = wd:get_unit(EHI:GetInstanceUnitID(unit_id, data.index))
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
