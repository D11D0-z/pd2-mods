local EHI = EHI_CAI
local SF = EHI.SpecialFunctions
local triggers = {}

local function AddTracker(self, area_name)
    if self._code:DoesNotExist("District") then
        self._code:AddTracker({
            id = "District",
            name = area_name,
            icons = { "sidebar_question" },
            half_size = true,
            class = "EHINameTracker"
        })
    end
end

triggers[100396] = { arg = "Downtown", special_function = SF.CustomCode2, f = AddTracker }
triggers[100551] = { arg = "Georgetown", special_function = SF.CustomCode2, f = AddTracker }
triggers[100558] = { arg = "West End", special_function = SF.CustomCode2, f = AddTracker }
triggers[100559] = { arg = "Foggy Bottom", special_function = SF.CustomCode2, f = AddTracker }
triggers[100642] = { arg = "Shaw", special_function = SF.CustomCode2, f = AddTracker }
triggers[105065] = { id = "District", special_function = SF.RemoveTracker }
if EHI.IsClient then

    triggers[101779] = { arg = "Downtown", special_function = SF.CustomCode2, f = AddTracker }
    triggers[101780] = { arg = "Georgetown", special_function = SF.CustomCode2, f = AddTracker }
    triggers[101781] = { arg = "West End", special_function = SF.CustomCode2, f = AddTracker }
    triggers[101782] = { arg = "Foggy Bottom", special_function = SF.CustomCode2, f = AddTracker }
    triggers[101783] = { arg = "Shaw", special_function = SF.CustomCode2, f = AddTracker }
end

EHI.Mission:ParseMissionTriggers(triggers)
