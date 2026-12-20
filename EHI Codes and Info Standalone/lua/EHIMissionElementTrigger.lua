local EHI = EHI_CAI

local Visibility =
{
    _SHOW_MISSION_TRACKERS = EHI:GetOption("show_trackers"),
    _SHOW_MISSION_WAYPOINTS = EHI:GetOption("show_waypoints")
}

EHIMissionElementTrigger = class()
EHIMissionElementTrigger._element_hook_function = EHI.IsClient and "client_on_executed" or "on_executed"
EHIMissionElementTrigger._element_string_format = "EHI_CAI_Element_%d"
EHIMissionElementTrigger._all_triggers = {}
EHIMissionElementTrigger._cache = {}
EHIMissionElementTrigger._SFF = {}
EHIMissionElementTrigger.SF = EHI.SpecialFunctions
EHIMissionElementTrigger.IsHost = EHI.IsHost
EHIMissionElementTrigger.Trackers = EHI.Trackers
EHIMissionElementTrigger.Waypoints = EHI.Waypoints
if EHI.IsClient then
    EHIMissionElementTrigger.IsClient = true
    EHIMissionElementTrigger._HookOnLoad = {}
end

function EHIMissionElementTrigger:init(id, params)
    self._id = id
    self._params = params
    if params.special_function and params.special_function > self.SF.CustomSF then
        self._f = self._SFF[params.special_function   ]
    end
end

function EHIMissionElementTrigger:re_init(id)
    self._id = id
    return self
end

function EHIMissionElementTrigger:GetSpecialFunction()
    return self._params.special_function or 0
end

function EHIMissionElementTrigger:TriggerHasData()
    return self._params.data ~= nil
end

function EHIMissionElementTrigger:AddTrigger(id)
    if self._params.data then
        table.insert(self._params.data, id)
    end
end

function EHIMissionElementTrigger:AddTriggers(value)
    if self._params.data then
        for _, data_value in ipairs(value.data or {}) do
            table.insert(self._params.data, data_value)
        end
    else
        EHI:Log("key: " .. tostring(self._id) .. " does not have 'data' table, new triggers won't be added!")
    end
end

function EHIMissionElementTrigger:Trigger(element, enabled)
    local trigger = self._params
    local f = trigger.special_function
    if f then
        if f == self.SF.RemoveTracker then
            if trigger.data then
                for _, tracker in ipairs(trigger.data) do
                    self._code:ForceRemove(tracker)
                end
            else
                self._code:ForceRemove(trigger.id)
            end
        elseif f == self.SF.CallCustomFunction then
            if trigger.arg then
                self._code:Call(trigger.id, trigger.f  , unpack(trigger.arg))
            else
                self._code:Call(trigger.id, trigger.f  )
            end
        elseif f == self.SF.DebugElement then
            managers.chat:_receive_message(1, "[EHI]", string.format("Id: %d; Editor Name: %s; Enabled: %s", self._id, element:editor_name(), tostring(enabled)), Color.white)
        elseif f == self.SF.CustomCode then
            trigger.f(trigger.arg)
        elseif f == self.SF.CustomCode2 then
            trigger.f(self, trigger.arg)
        elseif f > self.SF.CustomSF then
            self._f(self, self._params, element, enabled)
        end
    else
        self:CreateTracking()
    end
    if trigger.trigger_once then
        self:UnhookTrigger()
    end
end

function EHIMissionElementTrigger:CreateTracking(trigger)
    trigger = trigger or self._params
    if trigger.condition_function and not trigger.condition_function() then
        return
    end
    local id = trigger.id
    if Visibility._SHOW_MISSION_TRACKERS then
        self._code:AddTracker(trigger, trigger.pos)
    end
    if Visibility._SHOW_MISSION_WAYPOINTS then
        if trigger.waypoint_f then
            trigger.waypoint_f(self, trigger)
        elseif trigger.waypoint then
            if trigger.waypoint.waypointless then
                self._code:AddWaypointlessWaypoint(trigger.waypoint.id or id, trigger.waypoint)
            else
                self._code:AddWaypoint(trigger.waypoint.id or id, trigger.waypoint)
            end
        end
    end
end

function EHIMissionElementTrigger:CreateColorCodeTracking(color, code, unit_id, number_color, remove_on_alarm, tracker_id)
    if self._cache.code_func_precheck and self._cache.code_func_precheck() then
        return
    end
    local id = tracker_id or "ColorCodes"
    if Visibility._SHOW_MISSION_TRACKERS and self._code:CallTrackerFunction2(id, "SetCode", color, code) then
        self._code:AddTracker({
            id = id,
            remove_on_alarm = remove_on_alarm,
            class = "EHIColoredCodesTracker"
        })
        self._code:CallTrackerFunction(id, "SetCode", color, code, true)
    end
    if Visibility._SHOW_MISSION_WAYPOINTS and self._code:CallWaypointFunction2(id, "CreateWaypoint", unit_id, "code", self._mission:GetUnitPositionOrDefault(unit_id), number_color, code) then
        self._code:AddWaypointlessWaypoint(id, {
            remove_on_alarm = remove_on_alarm,
            class = "EHIColoredCodesWaypoint"
        })
        self._code:CallWaypointFunction(id, "CreateWaypoint", unit_id, "code", self._mission:GetUnitPositionOrDefault(unit_id), number_color, code)
    end
end

function EHIMissionElementTrigger:sync_load()
    local trigger = self._params
    local id = trigger.id
    local wp = trigger.waypoint
    if wp and not wp.position then
        if wp.data_from_element then
            self._mission:_add_data_from_element(wp, id, true)
        elseif wp.position_from_element then
            self._mission:_add_position_from_element(wp, id, true)
        elseif wp.position_from_unit then
            self._mission:_add_position_from_unit(wp, id, true)
        end
    end
end

function EHIMissionElementTrigger:LoadSync()
    local sync = table.remove_key(self._params, "load_sync")
    if sync then
        sync(self)
    end
end

function EHIMissionElementTrigger:RunTrigger(id, element, enabled)
    local trigger = self._all_triggers[id]
    if trigger then
        trigger:Trigger(element, enabled)
    end
end

function EHIMissionElementTrigger:UnhookTrigger(id)
    id = id or self._id
    if table.remove_key(self._all_triggers, id) then
        Hooks:RemovePostHook(string.format(self._element_string_format, id))
    end
end

function EHIMissionElementTrigger:RegisterCustomSF(f)
    local f_id = (self._SFFUsed or self.SF.CustomSF) + 1
    self._SFF[f_id] = f
    self._SFFUsed = f_id
    return f_id
end

function EHIMissionElementTrigger:AddLoadSyncFunction(f)
    if self.IsClient then
        self.LoadSyncHandler = self.LoadSyncHandler or CallbackEventHandler:new()
        self.LoadSyncHandler:add(f)
    end
end

function EHIMissionElementTrigger:__HookElements(elements_to_hook)
    local client = self.IsClient
    self.__hook_f = self.__hook_f or client and function(element, ...)
        self:RunTrigger(element._id, element, true)
    end or function(element, ...)
        self:RunTrigger(element._id, element, element._values.enabled)
    end
    local scripts = managers.mission._scripts or {}
    for id, trigger in pairs(elements_to_hook or self._all_triggers) do
        if math.within(id, 100000, 999999) then
            for _, script in pairs(scripts) do
                local element = script:element(id)
                if element then
                    Hooks:PostHook(element, self._element_hook_function, string.format(self._element_string_format, element._id), self.__hook_f)
                elseif client then

                    self._HookOnLoad[id] = trigger
                end
            end
        end
    end
end

function EHIMissionElementTrigger:__AddTriggers(new_triggers)
    for key, value in pairs(new_triggers) do
        local t = self._all_triggers[key]
        if t then
            if self._mission.TriggerFunction[t:GetSpecialFunction()] then
                if self._mission.TriggerFunction[value.special_function or 0] then
                    t:AddTriggers(value)
                elseif t:TriggerHasData() then
                    local new_key = (key * 10) + 1
                    while self._all_triggers[new_key] do
                        new_key = new_key + 1
                    end
                    self._all_triggers[new_key] = EHIMissionElementTrigger:new(new_key, value)
                    t:AddTrigger(new_key)
                else
                    EHI:Log("key: " .. tostring(key) .. " does not have 'data' table, the trigger " .. tostring(new_key) .. " will not be called!")
                end
            elseif self._mission.TriggerFunction[value.special_function or 0] then
                if value.data then
                    local new_key = (key * 10) + 1
                    while table.get_vector_index(value.data, new_key) or new_triggers[new_key] or self._all_triggers[new_key] do
                        new_key = new_key + 1
                    end
                    self._all_triggers[new_key] = t:re_init(new_key)
                    table.insert(value.data, new_key)
                    self._all_triggers[key] = EHIMissionElementTrigger:new(key, value)
                else
                    EHI:Log("key: " .. tostring(key) .. " with Id: " .. tostring(value.id) .. " does not have 'data' table, the former trigger won't be moved and triggers assigned to this one will not be called!")
                end
            else
                local new_key = (key * 10) + 1
                local key2 = new_key + 1
                self._all_triggers[key] = EHIMissionElementTrigger:new(key, { special_function = self.SF.Trigger, data = { new_key, key2 } })
                self._all_triggers[new_key] = t:re_init(new_key)
                self._all_triggers[key2] = EHIMissionElementTrigger:new(key2, value)
            end
        else
            self._all_triggers[key] = EHIMissionElementTrigger:new(key, value)
        end
    end
end

function EHIMissionElementTrigger:__post_init()
    if self.IsClient then
        managers.ehi_sync:AddLoadSyncFunction(callback(self, self, "__load_sync"))
        managers.ehi_sync:AddFullSyncFunction(callback(self, self, "__full_sync"))
    end
    return self
end

function EHIMissionElementTrigger:__add_missing_position_to_waypoints()
    for _, element in pairs(self._all_triggers) do
        element:sync_load()
    end
    if Visibility._SHOW_MISSION_WAYPOINTS and self.preload then
        for id, preload in pairs(self.preload) do
            local wp = preload.waypoint
            if wp and not wp.position then
                if wp.data_from_element then
                    self._mission:_add_data_from_element(wp, id, true)
                elseif wp.position_from_element then
                    self._mission:_add_position_from_element(wp, id, true)
                elseif wp.position_from_unit then
                    self._mission:_add_position_from_unit(wp, id, true)
                end
            end
        end
    end
end

function EHIMissionElementTrigger:__load_sync()
    for _, element in pairs(self._all_triggers) do
        element:sync_load()
        element:LoadSync()
    end
    if self.LoadSyncHandler then
        self.LoadSyncHandler:dispatch(self, not managers.groupai:state():whisper_mode())
        self.LoadSyncHandler:clear()
        self.LoadSyncHandler = nil
    end
end

function EHIMissionElementTrigger:__full_sync()
    for _, element in pairs(self._all_triggers) do
        element:sync_load()
        element._params.load_sync = nil
    end
    if self.LoadSyncHandler then
        self.LoadSyncHandler:clear()
        self.LoadSyncHandler = nil
    end
end

local EHIMissionUtils = {}

function EHIMissionUtils:IsMissionElementEnabled(id)
    local element = managers.mission:get_element_by_id(id)
    return element and element:enabled()
end

function EHIMissionUtils:IsMissionElementDisabled(id)
    return not self:IsMissionElementEnabled(id)
end

local EHIMissionHolder = deep_clone(Visibility)
EHIMissionHolder._utils = EHIMissionUtils
EHIMissionHolder._triggers = EHIMissionElementTrigger
EHIMissionHolder.Trackers = EHI.Trackers
EHIMissionHolder.Waypoints = EHI.Waypoints
function EHIMissionHolder:new()
    self._TrackerToWaypoint =
    {
        [self.Trackers.Code] = self.Waypoints.Code,
        [self.Trackers.ColoredCodes] = self.Waypoints.ColoredCodes
    }
    self.TriggerFunction = {}
    self._WaypointDataCopy =
    {
        Base =
        {
            time = true
        },
        [self.Waypoints.Code] =
        {
            show_empty_digits = true
        }
    }
    if EHI.IsClient then
        self._HookOnLoad = self._triggers._HookOnLoad
    end
    return self
end

function EHIMissionHolder:init_finalize()
    local managers = managers
    self._triggers._code = managers.ehi_code
    self._triggers._utils = self._utils
    self._triggers._mission = self
end

function EHIMissionHolder:ParseMissionTriggers(mission_triggers, no_host_override)
    local host = EHI.IsHost
    if no_host_override then
        host = false
    end
    for id, data in pairs(mission_triggers) do
        if data.waypoint then
            data.waypoint.remove_on_alarm = data.remove_on_alarm
            if not data.waypoint.class_table then
                data.waypoint.class = data.waypoint.class or self._TrackerToWaypoint[data.class or ""]
            end
            for key, _ in pairs(self._WaypointDataCopy[data.waypoint.class or ""] or self._WaypointDataCopy.Base) do
                data.waypoint[key] = data.waypoint[key] or data[key]
            end
            if data.waypoint.data_from_element then
                self:_add_data_from_element(data.waypoint, data.id, host)
            elseif data.waypoint.data_from_element_and_remove_vanilla_waypoint then
                local wp_id = data.waypoint.data_from_element_and_remove_vanilla_waypoint
                data.waypoint.data_from_element = wp_id
                data.waypoint.remove_vanilla_waypoint = wp_id
                data.waypoint.data_from_element_and_remove_vanilla_waypoint = nil
                self:_add_data_from_element(data.waypoint, data.id, host)
            else
                if not data.waypoint.icon and data.icons then
                    data.waypoint.icon = data.icons[1] and data.icons[1].icon or data.icons[1]
                end
                if data.waypoint.position_from_element_and_remove_vanilla_waypoint then
                    local wp_id = data.waypoint.position_from_element_and_remove_vanilla_waypoint
                    data.waypoint.position_from_element = wp_id
                    data.waypoint.remove_vanilla_waypoint = wp_id
                    data.waypoint.position_from_element_and_remove_vanilla_waypoint = nil
                end
                if data.waypoint.position_from_element then
                    self:_add_position_from_element(data.waypoint, data.id, host)
                elseif data.waypoint.position_from_unit then
                    self:_add_position_from_unit(data.waypoint, data.id, host)
                end
            end
        end
    end
    self._triggers:__AddTriggers(mission_triggers)
end

function EHIMissionHolder:InitElements()
    self._triggers:__HookElements()
    if EHI.IsClient then
        return
    end
    self._triggers:__add_missing_position_to_waypoints()
end

function EHIMissionHolder:GetElementPosition(id)
    local element = managers.mission:get_element_by_id(id)
    return element and element:value("position")
end

function EHIMissionHolder:GetElementPositionOrDefault(id)
    return self:GetElementPosition(id) or Vector3()
end

function EHIMissionHolder:GetUnitPosition(id)
    local unit = managers.worlddefinition:get_unit(id)
    return unit and unit.position and unit:position()
end

function EHIMissionHolder:GetUnitPositionOrDefault(id)
    return self:GetUnitPosition(id) or Vector3()
end

function EHIMissionHolder:_add_position_from_element(data, id, check)
    local vector = self:GetElementPosition(data.position_from_element)
    if vector then
        data.position = vector
        data.position_from_element = nil
    elseif check then
        data.position = Vector3()
        EHI:Log(string.format("Element with Id '%d' has not been found. Element Id to hook '%s'. Position vector set to default value to avoid crashing.", data.position_from_element, tostring(id)))
    end
end

function EHIMissionHolder:_add_position_from_unit(data, id, check)
    local vector = self:GetUnitPosition(data.position_from_unit)
    if vector then
        data.position = vector
        data.position_from_unit = nil
    elseif check then
        data.position = Vector3()
        EHI:Log(string.format("Unit with Id '%d' has not been found. Element Id to hook '%s'. Position vector set to default value to avoid crashing.", data.position_from_unit, tostring(id)))
    end
end

function EHIMissionHolder:_add_data_from_element(data, id, check)
    local element = managers.mission:get_element_by_id(data.data_from_element)
    if element then
        data.icon = element:value("icon")
        data.position = element:value("position") or Vector3()
        data.data_from_element = nil
    elseif check then
        data.position = Vector3()
        EHI:Log(string.format("Element with Id '%d' has not been found. Element Id to hook '%s'. Position vector set to default value to avoid crashing.", data.data_from_element, tostring(id)))
    end
end

function EHIMissionHolder:load()
    self._triggers:__add_missing_position_to_waypoints()
    for _, trigger in pairs(self._HookOnLoad) do
        trigger:sync_load()
    end
    self._triggers:__HookElements(self._HookOnLoad)
    self._HookOnLoad = nil
end

return EHIMissionHolder:new()
