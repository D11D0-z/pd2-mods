EHIWaypoint = class()
EHIWaypoint._default_color = Color.white

function EHIWaypoint:init(waypoint, params)
    self:pre_init(params)
    self._id = params.id
    self._time = self._forced_time or params.time or 0
    self._gui = waypoint.timer_gui
    self._bitmap = waypoint.bitmap
    self._arrow = waypoint.arrow
    self._bitmap_world = waypoint.bitmap_world
    self._remove_on_alarm = params.remove_on_alarm
    if self._force_format then
        self._gui:set_text(self:Format())
    end
    self:post_init(params)
end

function EHIWaypoint:pre_init(params)
end

function EHIWaypoint:post_init(params)
end

function EHIWaypoint:SetColor(color)
    local c = color or self._default_color
    self._gui:set_color(c)
    self._bitmap:set_color(c)
    self._arrow:set_color(c)
end

function EHIWaypoint:StopAndSetColor(color)
    self._gui:stop()
    self:SetColor(color)
end

function EHIWaypoint:SwitchToLoudMode()
    if self._remove_on_alarm then
        self:delete()
    end
end

function EHIWaypoint:delete()
    self._parent_class:RemoveWaypoint(self._id)
end

function EHIWaypoint:destroy()
end

if _G.IS_VR then
    EHIWaypointVR = EHIWaypoint
    EHIWaypointVR.old_SetColor = EHIWaypoint.SetColor

    function EHIWaypointVR:SetColor(color)
        self:old_SetColor(color)
        self._bitmap_world:set_color(color or self._default_color)
    end
end

EHIWaypointLessWaypoint = class(EHIWaypoint)
function EHIWaypointLessWaypoint:init(waypoint, params)
    self:pre_init(params)
    self._id = params.id
    self._remove_on_alarm = params.remove_on_alarm
    self:post_init(params)
end

function EHIWaypointLessWaypoint:CreateWaypoint(id, icon, position)
    local waypoint = self._parent_class:_create_vanilla_waypoint(id, icon, position)
    if waypoint then
        self._waypoint_id = id
        self._gui = waypoint.timer_gui
        self._gui:set_text(self:Format())
        self._bitmap = waypoint.bitmap
        self._arrow = waypoint.arrow
        self._bitmap_world = waypoint.bitmap_world
    end
end

function EHIWaypointLessWaypoint:RestoreWaypoint(id)
    local init_data = managers.hud:GetStoredWaypointData(id)
    if init_data then
        self:CreateWaypoint(id, init_data.icon, init_data.position)
    end
end

function EHIWaypointLessWaypoint:RemoveWaypoint()
    if self._waypoint_id then
        local init_data = managers.hud:GetStoredWaypointData(self._waypoint_id)
        managers.hud:remove_waypoint(self._waypoint_id)
        managers.hud:AddWaypointSoft(self._waypoint_id, init_data)
        self._waypoint_id = nil
        self._gui = nil
        self._bitmap = nil
        self._arrow = nil
        self._bitmap_world = nil
    end
end

function EHIWaypointLessWaypoint:destroy()
    if self._waypoint_id then
        managers.hud:remove_waypoint(self._waypoint_id)
    end
    EHIWaypointLessWaypoint.super.destroy(self)
end

EHIWaypointsLessWaypoint = class(EHIWaypointLessWaypoint)
function EHIWaypointsLessWaypoint:init(...)
    self._waypoints = {}
    EHIWaypointsLessWaypoint.super.init(self, ...)
end

function EHIWaypointsLessWaypoint:CreateWaypoint(id, icon, position, ...)
    local waypoint = self._parent_class:_create_vanilla_waypoint(id, icon, position)
    if waypoint then
        local data = {}
        data.gui = waypoint.timer_gui
        data.gui:set_text(self:Format())
        data.bitmap = waypoint.bitmap
        data.arrow = waypoint.arrow
        data.bitmap_world = waypoint.bitmap_world
        self:WaypointCreated(data, ...)
        self._waypoints[id] = data
    end
end

function EHIWaypointsLessWaypoint:WaypointCreated(waypoint, ...)
end

function EHIWaypointsLessWaypoint:RemoveWaypoint(id)
    if table.remove_key(self._waypoints, id) then
        local init_data = managers.hud:GetStoredWaypointData(id)
        managers.hud:remove_waypoint(id)
        managers.hud:AddWaypointSoft(id, init_data)
    end
end

function EHIWaypointsLessWaypoint:destroy()
    for id, _ in pairs(self._waypoints) do
        managers.hud:remove_waypoint(id)
    end
    EHIWaypointsLessWaypoint.super.super.destroy(self)
end

EHICodeWaypoint = class(EHIWaypoint)
EHICodeWaypoint._force_format = true
EHICodeWaypoint.post_init = EHICodeTracker.post_init
EHICodeWaypoint.Format = EHICodeTracker.Format
EHICodeWaypoint.SetCodePart = EHICodeTracker.SetCodePart
EHICodeWaypoint.SetCodeFromParts = EHICodeTracker.SetCodeFromParts
EHICodeWaypoint.SetSplitCodePart = EHICodeTracker.SetSplitCodePart
EHICodeWaypoint.SetCodeDigitPart = EHICodeTracker.SetCodeDigitPart
function EHICodeWaypoint:SetCode(code)
    self._gui:set_text(self:Format(code))
end

EHIColoredCodesWaypoint = class(EHIWaypointsLessWaypoint)
EHIColoredCodesWaypoint.Format = EHICodeTracker.Format

function EHIColoredCodesWaypoint:WaypointCreated(waypoint, color, code)
    waypoint.gui:set_text(self:Format(code))
    for _, object in pairs(waypoint) do
        object:set_color(color or Color.white)
    end
end
