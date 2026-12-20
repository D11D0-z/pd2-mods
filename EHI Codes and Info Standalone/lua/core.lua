if _G.EHI_CAI then
    return
end

_G.EHI_CAI =
{
    settings = {},

    _hooks = {},

    Const =
    {
        Trackers =
        {

            Alignment =
            {
                Vertical_TopToBottom = 1,
                Vertical_BottomToTop = 2,
                Horizontal_LeftToRight = 3,
                Horizontal_RightToLeft = 4
            },

            IconStartPosition =
            {
                Left = 1,
                Right = 2
            },
            Vertical =
            {

                WidthAnim =
                {
                    LeftToRight = 1,
                    RightToLeft = 2
                }
            }
        }
    },

    _cache =
    {
        DisabledUnits = {},
    },

    _callback = {},

    SpecialFunctions =
    {

        RemoveTracker = 1,

        CallCustomFunction = 100,

        DebugElement = 1000,

        CustomCode = 1001,

        CustomCode2 = 1002,

        CustomSF = 100000
    },

    Trackers =
    {
        Base = "EHITracker",
        Code = "EHICodeTracker",
        ColoredCodes = "EHIColoredCodesTracker",
        CorrectCables = "EHICorrectCablesTracker",
        Name = "EHINameTracker"
    },

    Waypoints =
    {
        Base = "EHIWaypoint",
        Code = "EHICodeWaypoint",
        ColoredCodes = "EHIColoredCodesWaypoint"
    },

    ModPath = ModPath,

    LuaPath = ModPath .. "lua/",

    SettingsSaveFilePath = BLTModManager.Constants:SavesDirectory() .. "ehi_cai_standalone.json"
}
for _, update in ipairs(ModInstance:GetUpdates()) do
    update._run_update_callback_original = update._run_update_callback
    update._run_update_callback = function(self, clbk, requires_update, ...)
        if requires_update then
            if Global and Global.EHI_CAI_MOD then
                Global.EHI_CAI_MOD.data_invalid = true
            else
                EHI_CAI._cache.load_data_invalid = true
            end
        end
        update._run_update_callback_original(self, clbk, requires_update, ...)
    end
end

local function LoadDefaultValues(self)
    local tbl =
    {
        mod_language = 1,

        x_offset = 0,
        y_offset = 150,
        text_scale = 1,
        scale = 1,
        tracker_alignment = 1,
        tracker_vertical_w_anim = 1,

        show_tracker_bg = true,
        show_tracker_corners = true,
        show_icon_position = 2,

        show_trackers = true,

        show_waypoints = true
    }
    self.settings = tbl
    Global.EHI_CAI_MOD = Global.EHI_CAI_MOD or {}
    Global.EHI_CAI_MOD.settings = tbl
    Global.EHI_CAI_MOD.data_invalid = self._cache.load_data_invalid
end

local function Load()
    local self = EHI_CAI
    if self._cache.__loaded then
        return
    end
    if Global.EHI_CAI_MOD and not Global.EHI_CAI_MOD.data_invalid then
        self.settings = Global.EHI_CAI_MOD.settings
    else
        LoadDefaultValues(self)
        local file = io.open(self.SettingsSaveFilePath, "r")
        if file then
            local table
            local success, _ = pcall(function()
                table = json.decode(file:read("*all"))
            end)
            file:close()
            if success then
                local function LoadValues(settings_table, file_table)
                    if type(settings_table) ~= "table" then
                        return
                    end
                    for k, v in pairs(file_table) do
                        if settings_table[k] ~= nil then
                            if type(v) == "table" then
                                LoadValues(settings_table[k], v)
                            elseif type(settings_table[k]) == type(v) then
                                settings_table[k] = v
                            end
                        end
                    end
                end
                LoadValues(self.settings, table)
            end
        end
    end
    self._cache.__loaded = true
end

if Global.load_level then
    EHI_CAI.IsHost = Network:is_server()
    EHI_CAI.IsClient = Network:is_client()
end

function EHI_CAI:Log(s)
    log("[EHI Codes and Info Standalone] " .. (s or "nil"))
end

function EHI_CAI:PrintTable(tbl, tables_to_ignore, ...)
    local s = ""
    if ... then
        for _, _s in ipairs({ ... }) do
            s = s .. " " .. tostring(_s)
        end
    end
    if _G.PrintTableDeep then
        _G.PrintTableDeep(tbl, 5000, true, "[EHI]" .. s, tables_to_ignore, false)
    else
        if s ~= "" then
            self:Log(s)
        end
        Utils.PrintTable(tbl)
    end
end

function EHI_CAI:SaveOptions()
    local file = io.open(self.SettingsSaveFilePath, "w+")
    if file then
        file:write(json.encode(self.settings) or "{}")
        file:close()
    end
end

function EHI_CAI:GetOption(option)
    if option then
        return self.settings[option]
    end
end

function EHI_CAI:IsVerticalAlignmentAndOption(option)
    if self:GetOption("tracker_alignment") <= self.Const.Trackers.Alignment.Vertical_BottomToTop then
        return self:GetOption(option)
    end
    return -1
end

function EHI_CAI:AddCallback(id, f)
    self._callback[id] = self._callback[id] or CallbackEventHandler:new()
    self._callback[id]:add(f)
end

function EHI_CAI:CallCallback(id, ...)
    local handler = self._callback[id]
    if handler then
        handler:dispatch(...)
    end
end

function EHI_CAI:CallCallbackOnce(id, ...)
    local handler = table.remove_key(self._callback, id)
    if handler then
        handler:dispatch(...)
        handler:clear()
    end
end

function EHI_CAI:AddOnAlarmCallback(f)
    if self._cache.Alarm then
        return
    end
    self:AddCallback("Alarm", f)
end

function EHI_CAI:RunOnAlarmCallbacks()
    self._cache.Alarm = true
    self:CallCallbackOnce("Alarm")
end

function EHI_CAI:GetInstanceElementID(id, start_index, continent_index)
    if continent_index then
        return continent_index + math.mod(id, 100000) + 30000 + start_index
    end
    return id + 30000 + start_index
end

function EHI_CAI:GetInstanceUnitID(id, start_index, continent_index)
    return self:GetInstanceElementID(id, start_index, continent_index)
end

function EHI_CAI:AddCustomCode(f, load_sync, trigger_once)
    return
    {
        special_function = self.SpecialFunctions.CustomCode2,
        f = f,
        load_sync = self.IsClient and load_sync,
        trigger_once = trigger_once
    }
end

function EHI_CAI:CheckLoadHook(hook)
    if not Global.load_level or Global.editor_mode or self._hooks[hook] then
        return true
    end
    self._hooks[hook] = true
    return false
end

function EHI_CAI:CheckHook(hook)
    if self._hooks[hook] or Global.editor_mode then
        return true
    end
    self._hooks[hook] = true
    return false
end

function EHI_CAI:CopyTrigger(trigger, params, overwrite_SF)
    if trigger == nil then
        return nil
    end
    local tbl = table.map_append(table.deep_map_copy(trigger), params)
    if overwrite_SF then
        tbl.special_function = overwrite_SF
    end
    return tbl
end

function EHI_CAI:HookColorCodes(color_table, params)
    params = params or {}
    local tracker_name = params.tracker_name or "ColorCodes"
    local remove_on_alarm = params.remove_on_alarm
    if params.precheck then
        self.Trigger._cache.code_func_precheck = params.precheck
    end
    local color_sequence_hash = {}
    for color, _ in pairs(color_table) do
        local sequences = {}
        for i = 0, 9, 1 do
            sequences[i] = string.format("set_%s_0%d", color, i)
        end
        color_sequence_hash[color] = sequences
    end
    local color_map = self.TrackerUtils:GetColorCodesMap()

    local function hook(unit_id, color)
        local sequences = color_sequence_hash[color]
        for i = 0, 9, 1 do
            managers.mission:add_runned_unit_sequence_trigger(unit_id, sequences[i], function(...)
                self.Trigger:CreateColorCodeTracking(color, i, unit_id, color_map[color], remove_on_alarm, tracker_name)
            end)
        end
    end
    for color, data in pairs(color_table) do
        if type(data) == "boolean" and data then
            hook(params.unit_id_all or 0, color)
        elseif type(data) == "number" then
            hook(self:GetInstanceUnitID(params.unit_id_all or 0, data), color)
        elseif data.unit_ids then
            for _, unit_id in ipairs(data.unit_ids) do
                local u_id = params.unit_id_all or unit_id
                if data.indexes then
                    for _, index in ipairs(data.indexes) do
                        hook(self:GetInstanceUnitID(u_id, index), color)
                    end
                elseif data.index then
                    hook(self:GetInstanceUnitID(u_id, data.index), color)
                else
                    hook(u_id, color)
                end
            end
        else
            local unit_id = params.unit_id_all or data.unit_id
            if data.indexes then
                for _, index in ipairs(data.indexes) do
                    hook(self:GetInstanceUnitID(unit_id, index), color)
                end
            elseif data.index then
                hook(self:GetInstanceUnitID(unit_id, data.index), color)
            else
                hook(unit_id, color)
            end
        end
    end
end

EHI_CAI.TrackerUtils = {}
function EHI_CAI.TrackerUtils:GetColorCodesMap()
    return {
        red = Color.red,
        green = Color.green,
        blue = tweak_data.ehi_cai:ColorRedirect(Color.blue)
    }
end

function EHI_CAI.TrackerUtils:CacheColorCodesNumbers(colored_codes)
    local codes = {}
    for color, _ in pairs(colored_codes) do
        local c = {}
        for i = 0, 9, 1 do
            c[i] = Idstring(string.format("g_number_%s_0%d", color, i))
        end
        codes[color] = c
    end
    return codes
end

function EHI_CAI.TrackerUtils:CheckIfCodeIsVisible(codes, bg, unit, color)
    if unit and unit:get_object(bg):visibility() then
        local color_codes = codes[color]
        for i = 0, 9, 1 do
            if unit:get_object(color_codes[i]):visibility() then
                return i
            end
        end
    end
    return nil
end

Load()
