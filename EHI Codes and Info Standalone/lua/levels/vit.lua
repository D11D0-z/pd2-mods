local EHI = EHI_CAI
local SF = EHI.SpecialFunctions
local TT = EHI.Trackers

local triggers = {}
triggers[101692] = EHI:AddCustomCode(function(self)
    local gate_box = managers.worlddefinition:get_unit(EHI:GetInstanceUnitID(100018, 4550))
    if not gate_box then
        return
    end
    self._code:AddTracker({
        id = "CorrectCables",
        update_on_alarm = true,
        class = "EHICorrectCablesTracker"
    })
    local colors =
    {
        { color = "r", object = "g_light_01" },
        { color = "g", object = "g_light_02" },
        { color = "b", object = "g_light_03" },
        { color = "y", object = "g_light_04" }
    }
    for _, tbl in ipairs(colors) do
        if gate_box:get_object(Idstring(tbl.object)):visibility() then
            self._code:CallTrackerFunction("CorrectCables", "SetCode", tbl.color)
        end
    end
end)

triggers[EHI:GetInstanceElementID(100076, 4150)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "HideCode", arg = { "r" } }
triggers[EHI:GetInstanceElementID(100081, 4150)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "RemoveCode", arg = { "r" } }
triggers[EHI:GetInstanceElementID(100076, 4250)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "HideCode", arg = { "g" } }
triggers[EHI:GetInstanceElementID(100081, 4250)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "RemoveCode", arg = { "g" } }
triggers[EHI:GetInstanceElementID(100076, 4350)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "HideCode", arg = { "b" } }
triggers[EHI:GetInstanceElementID(100081, 4350)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "RemoveCode", arg = { "b" } }
triggers[EHI:GetInstanceElementID(100076, 4450)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "HideCode", arg = { "y" } }
triggers[EHI:GetInstanceElementID(100081, 4450)] = { id = "CorrectCables", special_function = SF.CallCustomFunction, f = "RemoveCode", arg = { "y" } }

for _, index in ipairs({ 5100, 5400, 5700, 15450 }) do
    triggers[EHI:GetInstanceElementID(100139, index)] = { id = "SafeCode", show_empty_digits = true, class = TT.Code, remove_on_alarm = true, waypoint = { icon = "code", position_from_unit = EHI:GetInstanceUnitID(100004, index) } }
end
triggers[EHI:GetInstanceElementID(100230, 12900)] = { id = "SafeCode", special_function = SF.RemoveTracker }

local function ShowCodePart(self, arg)
    self._code:Call("SafeCode", "SetCodeDigitPart", arg[1], arg[2], 4)
end
local num, pos = 1, 1
for i = 102622, 102661, 1 do
    triggers[i] = { special_function = SF.CustomCode2, f = ShowCodePart, arg = { pos, num } }
    if num == 9 then
        num = 0
    elseif num == 0 then
        num = num + 1
        pos = pos + 1
    else
        num = num + 1
    end
end

EHI.Mission:ParseMissionTriggers(triggers)
