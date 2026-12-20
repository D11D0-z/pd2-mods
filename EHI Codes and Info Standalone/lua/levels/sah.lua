local EHI = EHI_CAI
local SF = EHI.SpecialFunctions
local TT = EHI.Trackers

local triggers = {}
local code_index = EHI:GetInstanceElementID(0, 18200)
triggers[code_index + 100088] = { id = "VaultCode", show_empty_digits = true, class = TT.Code, waypoint = { icon = "code", position_from_element = code_index + 100084 } }

local function ShowCodePart(self, arg)
    self._code:Call("VaultCode", "SetCodeDigitPart", arg[1] + 1, arg[2], 4)
end
local num, pos = 0, 0
for i = 100169, 100208, 1 do
    num = num + 1
    if num == 10 then
        num = 0
    end
    triggers[code_index + i] = { special_function = SF.CustomCode2, f = ShowCodePart, arg = { pos, num } }
    if num == 0 then
        pos = pos + 1
    end
end
triggers[EHI:GetInstanceElementID(100281, 20000)] = { id = "VaultCode", special_function = SF.RemoveTracker }

EHI.Mission:ParseMissionTriggers(triggers)
