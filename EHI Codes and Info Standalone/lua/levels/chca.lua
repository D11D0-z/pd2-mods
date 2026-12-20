local EHI = EHI_CAI

local triggers = {}
triggers[101073] = EHI:AddCustomCode(function(self)
    if self._cache.chca_C4Route or self._cache.chca_CodeUsed or self._cache.chca_CodeSeen then
        return
    end
    local paper_unit = managers.worlddefinition:get_unit(EHI:GetInstanceElementID(100000, 14470))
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
            id = "VaultCode",
            class = self.Trackers.Code
        })
    end
    if self._mission._SHOW_MISSION_WAYPOINTS then
        self._code:AddWaypoint("VaultCode", {
            position = paper_unit:position(),
            icon = "code",
            class = self.Waypoints.Code
        })
    end
    for i, code_body in ipairs(code) do
        for j, object in ipairs(code_body) do
            if paper_unit:get_object(object):visibility() then
                self._code:Call("VaultCode", "SetCodePart", i, tostring(j - 1), 4)
                break
            end
        end
    end
    self._cache.chca_CodeSeen = true
end, nil, true)
triggers[103761] = EHI:AddCustomCode(function(self)
    self._cache.chca_C4Route = true
    self._code:Remove("VaultCode")
end)
triggers[EHI:GetInstanceElementID(100023, 15470)] = EHI:AddCustomCode(function(self)
    self._cache.chca_CodeUsed = true
    self._code:Remove("VaultCode")
end)
triggers[100688] = triggers[101073]

EHI.Mission:ParseMissionTriggers(triggers)
