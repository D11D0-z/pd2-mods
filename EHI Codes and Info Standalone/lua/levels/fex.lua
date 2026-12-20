local EHI = EHI_CAI
local SF = EHI.SpecialFunctions
local triggers = {}
triggers[102820] = EHI:AddCustomCode(function(self)
    if self._cache.fex_CodeSeen then
        return
    end
    local paper_unit = managers.worlddefinition:get_unit(EHI:GetInstanceElementID(100140, self._params.second_item and 3750 or 3550))
    if not paper_unit then
        return
    end
    local code = {}
    for i = 1, 4, 1 do
        local c = {}
        for j = 1, 10, 1 do
            c[j] = Idstring(string.format("g_%d_%d", i, j - 1))
        end
        code[i] = c
    end
    if self._mission._SHOW_MISSION_TRACKERS then
        self._code:AddTracker({
            id = "WineCellarCode",
            class = self.Trackers.Code
        })
    end
    if self._mission._SHOW_MISSION_WAYPOINTS then
        self._code:AddWaypoint("WineCellarCode", {
            position = paper_unit:position(),
            icon = "code",
            class = self.Waypoints.Code
        })
    end
    for i, code_body in ipairs(code) do
        for j, object in ipairs(code_body) do
            if paper_unit:get_object(object):visibility() then
                self._code:Call("WineCellarCode", "SetCodePart", i, tostring(j - 1), 4)
                break
            end
        end
    end
    self._cache.fex_CodeSeen = true
end, nil, true)
triggers[103041] = EHI:CopyTrigger(triggers[102820], { second_item = true })
triggers[EHI:GetInstanceElementID(100047, 2850)] = { id = "WineCellarCode", special_function = SF.RemoveTracker }

EHI.Mission:ParseMissionTriggers(triggers)
