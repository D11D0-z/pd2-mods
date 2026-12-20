local EHI = EHI_CAI
local SF = EHI.SpecialFunctions
local TT = EHI.Trackers

local triggers = {}
local code_on_variable =
{
    { 1, 2 },
    { 3, 4 },
    { 1, 9 },
    { 6, 3 },
    { 7, 1 },
    { 9, 5 }
}
local SetCodePart = EHI.Trigger:RegisterCustomSF(function(self, trigger, ...)
    local unit_id = EHI:GetInstanceElementID(trigger.data.unit, trigger.index)
    local unit = managers.worlddefinition:get_unit(unit_id)
    if not unit or managers.game_play_central:IsMissionUnitDisabled(unit_id) then
        return
    end
    local damage = unit:damage()
    local variables = damage and damage._variables
    local parts = variables and code_on_variable[variables.var_code or 0]
    if not parts then
        return
    elseif not self._cache.auc_RoofCodeCreated then
        if self._mission._SHOW_MISSION_TRACKERS then
            self._code:AddTracker({
                id = "RoofCode",
                class = TT.Code
            })
        end
        if self._mission._SHOW_MISSION_WAYPOINTS then
            self._code:AddWaypoint("RoofCode", {
                icon = "pd2_goto",
                position = self._mission:GetElementPositionOrDefault(105844),
                class = EHI.Waypoints.Code
            })
        end
        self._cache.auc_RoofCodeCreated = true
    end
    self._code:Call("RoofCode", "SetSplitCodePart", trigger.data.code_type, parts[1], parts[2])
end)
local got_code_index =
{
    [100164] = { code_type = "first", unit = 100065 },
    [100163] = { code_type = "second", unit = 100064 }
}
for i = 2892, 3837, 189 do
    for index, data in pairs(got_code_index) do
        triggers[EHI:GetInstanceElementID(index, i)] = { special_function = SetCodePart, data = data, index = i }
    end
end
triggers[103021] = { id = "RoofCode", special_function = SF.RemoveTracker }
if EHI.IsClient then
    local first_code = EHI:GetInstanceElementID(100164, 2892)
    local second_code = EHI:GetInstanceElementID(100163, 2892)
    local waypoint_index =
    {
        [100160] = { code = first_code },
        [100161] = { code = second_code }
    }
    local elements = {}
    for i = 2892, 3837, 189 do
        for index, data in pairs(waypoint_index) do
            elements[EHI:GetInstanceElementID(index, i)] = table.map_append(table.map_copy(data), { console_1 = EHI:GetInstanceElementID(100003, index), console_2 = EHI:GetInstanceElementID(100008, index) })
        end
    end
    EHI.Trigger:AddLoadSyncFunction(function(self, alarm)

        if alarm or managers.game_play_central:IsMissionUnitDisabled(105052) then
            return
        end
        local gameplay = managers.game_play_central
        for index, data in pairs(elements) do
            if self._utils:IsMissionElementDisabled(index) and (gameplay:IsMissionUnitEnabled(data.console_1) or gameplay:IsMissionUnitEnabled(data.console_2)) then
                self:RunTrigger(data.code)
            end
        end
    end)
end

local tracker = class(EHITracker)
tracker._forced_icons = { "pd2_question" }
tracker._needs_update = false
tracker._init_create_text = false
function tracker:post_init(params)
    self:SetBGSize(self._bg_box:w())
    local third = self._bg_box:w() / 3
    self._text = self:CreateText({
        text = "0.69",
        w = third,
        FitTheText = true
    })
    local font_size = self._text:font_size()
    self._text:set_text("?")
    self._text2 = self:CreateText({
        w = third,
        text = "?",
        left = self._text:right(),
        FitTheText = true,
        FitTheText_FontSize = font_size
    })
    self._text3 = self:CreateText({
        w = third,
        text = "?",
        left = self._text2:right(),
        FitTheText = true,
        FitTheText_FontSize = font_size
    })
    local clue = params.clue
    self:SetClue(clue[1], clue[2], true)
end

function tracker:SetClue(pos, clue, from_init)
    local text
    if pos == 1 then
        text = self._text
    elseif pos == 2 then
        text = self._text2
    else
        text = self._text3
    end
    self:SetAndFitTheText(clue, text)
    if clue == "Red" then
        text:set_color(Color.red)
    elseif clue == "Gold" then
        text:set_color(Color.yellow)
    end
    if not from_init then
        self:AnimateBG()
    end
end
local ClueFound_f = function(self, trigger, element, enabled)
    if not enabled then
        return
    end
    local pos, text = trigger.pos, trigger.text
    if self._code:CallTrackerFunction2("LootClue", "SetClue", pos, text) and not self._cache.auc_LootClueCreated then
        self._code:AddTracker({
            id = "LootClue",
            clue = { pos, text },
            remove_on_alarm = true,
            class_table = tracker
        })
        self._cache.auc_LootClueCreated = true
    end
end
local ClueFound = EHI.Trigger:RegisterCustomSF(ClueFound_f)
triggers[106320] = { special_function = ClueFound, pos = 1, text = "Gold" }
triggers[106169] = { special_function = ClueFound, pos = 1, text = "Red" }
triggers[106095] = { special_function = ClueFound, pos = 1, text = "Black" }
triggers[106092] = { special_function = ClueFound, pos = 1, text = "Sharp" }
triggers[106093] = { special_function = ClueFound, pos = 2, text = "Gold" }
triggers[106329] = { special_function = ClueFound, pos = 2, text = "Red" }
triggers[106331] = { special_function = ClueFound, pos = 2, text = "Black" }
triggers[106333] = { special_function = ClueFound, pos = 2, text = "Sharp" }
triggers[106094] = { special_function = ClueFound, pos = 3, text = "Gold" }
triggers[106323] = { special_function = ClueFound, pos = 3, text = "Red" }
triggers[106325] = { special_function = ClueFound, pos = 3, text = "Black" }
triggers[106327] = { special_function = ClueFound, pos = 3, text = "Sharp" }
triggers[106385] = { id = "LootClue", special_function = SF.RemoveTracker }
if EHI.IsClient then
    local clues = {
        {
            { pos = 1, text = "Gold" },
            { pos = 1, text = "Red" },
            { pos = 1, text = "Black" },
            { pos = 1, text = "Sharp" }
        },
        {
            { pos = 2, text = "Gold" },
            { pos = 2, text = "Red" },
            { pos = 2, text = "Black" },
            { pos = 2, text = "Sharp" }
        },
        {
            { pos = 3, text = "Gold" },
            { pos = 3, text = "Red" },
            { pos = 3, text = "Black" },
            { pos = 3, text = "Sharp" }
        }
    }
    local files, kiosks, tablets = {}, {}, {}
    for i = 696, 1200, 56 do
        files[EHI:GetInstanceUnitID(100046, i)] = true
    end
    for i = 13165, 13599, 62 do
        kiosks[EHI:GetInstanceUnitID(100052, i)] = EHI:GetInstanceElementID(100001, i)
    end
    for i = 5769, 6168, 57 do
        tablets[EHI:GetInstanceUnitID(100033, i)] = EHI:GetInstanceElementID(100001, i)
    end
    EHI.Trigger:AddLoadSyncFunction(function(self, alarm)
        if alarm then
            return
        end
        local world = managers.worlddefinition
        local scanner = world:get_unit(102652)
        if not scanner then
            return
        end
        local damage = scanner:damage()
        local variables = damage and damage._variables
        if not variables or variables.var_has_book == 1 then
            return
        end
        for id, _ in pairs(files) do
            local unit = world:get_unit(id)
            if unit and unit:body("body_static_open"):enabled() then
                if unit:get_object(Idstring("g_result_01")):visibility() then
                    ClueFound_f(self, clues[1][2], nil, true)
                    break
                elseif unit:get_object(Idstring("g_result_02")):visibility() then
                    ClueFound_f(self, clues[1][4], nil, true)
                    break
                elseif unit:get_object(Idstring("g_result_03")):visibility() then
                    ClueFound_f(self, clues[1][3], nil, true)
                    break
                elseif unit:get_object(Idstring("g_result_04")):visibility() then
                    ClueFound_f(self, clues[1][1], nil, true)
                    break
                end
            end
        end
        local kiosk_open = Idstring("g_query")
        for id, waypoint in pairs(kiosks) do
            local unit = world:get_unit(id)
            if unit and (unit:get_object(kiosk_open):visibility() or managers.hud:get_waypoint_data(waypoint)) then
                local dmg = unit:damage()
                local var = dmg and dmg._variables
                if var then
                    if var.var_clue == 1 then
                        ClueFound_f(self, clues[1][2], nil, true)
                        break
                    elseif var.var_clue == 2 then
                        ClueFound_f(self, clues[1][4], nil, true)
                        break
                    elseif var.var_clue == 3 then
                        ClueFound_f(self, clues[1][3], nil, true)
                        break
                    elseif var.var_clue == 4 then
                        ClueFound_f(self, clues[1][1], nil, true)
                        break
                    end
                end
            end
        end
        for id, waypoint in pairs(tablets) do
            local unit = world:get_unit(id)
            if unit and (unit:get_object(kiosk_open):visibility() or managers.hud:get_waypoint_data(waypoint)) then
                local dmg = unit:damage()
                local var = dmg and dmg._variables
                if var then
                    if var.var_clue == 1 then
                        ClueFound_f(self, clues[1][2], nil, true)
                        break
                    elseif var.var_clue == 2 then
                        ClueFound_f(self, clues[1][4], nil, true)
                        break
                    elseif var.var_clue == 3 then
                        ClueFound_f(self, clues[1][3], nil, true)
                        break
                    elseif var.var_clue == 4 then
                        ClueFound_f(self, clues[1][1], nil, true)
                        break
                    end
                end
            end
        end
    end)
end

EHI.Mission:ParseMissionTriggers(triggers)
