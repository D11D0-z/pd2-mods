local EHI = EHI_CAI
local SF = EHI.SpecialFunctions
local TT = EHI.Trackers
local triggers = {}
local keygen = EHI:GetInstanceElementID(0, 10450)
triggers[keygen + 100209] = { id = "KeygenCode", show_empty_digits = true, class = TT.Code, waypoint = { icon = "code", position_from_element = keygen + 100125 } }
triggers[keygen + 100144] = { id = "KeygenCode", special_function = SF.RemoveTracker }
local SetCodeDigitPart = EHI.Trigger:RegisterCustomSF(function(self, trigger, ...)
    local code = trigger.code
    self._code:Call("KeygenCode", "SetCodeDigitPart", code[1], code[2], 4)
end)
triggers[keygen + 100004] = { special_function = SetCodeDigitPart, code = { 1, 0 } }
triggers[keygen + 100009] = { special_function = SetCodeDigitPart, code = { 2, 0 } }
triggers[keygen + 100010] = { special_function = SetCodeDigitPart, code = { 3, 0 } }
triggers[keygen + 100011] = { special_function = SetCodeDigitPart, code = { 4, 0 } }
local pos, code = 0, 1
for i = 100012, 100047, 1 do
    pos = pos + 1
    triggers[keygen + i] = { special_function = SetCodeDigitPart, code = { pos, code } }
    if pos == 4 then
        pos = 0
        code = code + 1
    end
end
triggers[EHI:GetInstanceElementID(100133, 9150)] = EHI:AddCustomCode(function(self)
    if self._cache.trai_CodeSeen then
        return
    end
    local paper_unit = managers.worlddefinition:get_unit(EHI:GetInstanceElementID(100129, 9150))
    if not paper_unit then
        return
    end
    local bodies = {}
    for i = 1, 4, 1 do
        local c = {}
        for j = 1, 10, 1 do
            c[j] = Idstring(string.format("g_%d_%d", i, j - 1))
        end
        bodies[i] = c
    end
    if self._mission._SHOW_MISSION_TRACKERS then
        self._code:AddTracker({
            id = "OfficeCode",
            class = self.Trackers.Code
        })
    end
    if self._mission._SHOW_MISSION_WAYPOINTS then
        self._code:AddWaypoint("OfficeCode", {
            position = paper_unit:position(),
            icon = "code",
            remove_vanilla_waypoint = EHI:GetInstanceElementID(100125, 9150),
            restore_on_done = true,
            class = self.Waypoints.Code
        })
    end
    for i, code_body in ipairs(bodies) do
        for j, object in ipairs(code_body) do
            if paper_unit:get_object(object):visibility() then
                self._code:Call("OfficeCode", "SetCodePart", i, tostring(j - 1), 4)
                break
            end
        end
    end
    self._cache.trai_CodeSeen = true
end, nil, true)
triggers[EHI:GetInstanceElementID(100146, 9150)] = { id = "OfficeCode", special_function = SF.RemoveTracker }

EHI.Mission:ParseMissionTriggers(triggers)
