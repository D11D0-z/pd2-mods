local EHI = EHI_CAI

local EHICodeManager = {}
EHICodeManager._trackers = {}
EHICodeManager._waypoints = {}
function EHICodeManager:post_init()
    if EHITracker then
        EHITracker._parent_class = self
    end
    if EHIWaypoint then
        EHIWaypoint._parent_class = self
    end
    self:_create_workspace()
    self._n_of_trackers = 0
    self._panel_size = tweak_data.ehi_cai.default.tracker.size_h * self._scale
    self._panel_offset = tweak_data.ehi_cai.default.tracker.offset * self._scale
    self._base_tracker_class = EHI.Trackers.Base
    self._wp_enabled = EHI:GetOption("show_waypoints")
    self._present_timer = 2
    self._stored_waypoints = {}
    self._base_waypoint_class = EHI.Waypoints.Base
    self._get_icon = tweak_data.ehi_cai.default.tracker.get_icon
end

function EHICodeManager:_create_workspace()
    self._scale = EHI:GetOption("scale")
    if not _G.IS_VR then
        self._x, self._y = managers.gui_data:safe_to_full(EHI:GetOption("x_offset"), EHI:GetOption("y_offset"))
        self._ws = managers.gui_data:create_fullscreen_workspace()
        self._ws:hide()
        self._tracker_panel = self._ws:panel():panel({ layer = -5 })
    end
end

function EHICodeManager:HUDVisibilityChanged(visibility)
    if self._ws then
        if visibility then
            self._ws:show()
        else
            self._ws:hide()
        end
    end
end

function EHICodeManager:SetVRPanel(panel)
    self._tracker_panel = panel
    self._x, self._y = managers.gui_data:safe_to_full(0, 0)
end

function EHICodeManager:AddTracker(params, pos)
    local id = params.id
    if not id then
        EHI:Log("Tried to create a tracker with no Id!")
        EHI:LogTraceback()
        return
    elseif self._trackers[id] then
        EHI:Log(string.format("Tracker with Id '%s' already exists!", id))
        EHI:LogTraceback()
        self._trackers[id].tracker:ForceDelete()
    end
    local tracker = (params.class_table or _G[params.class or self._base_tracker_class]):new(self._tracker_panel, params)
    local w = tracker:GetTrackerSize()
    pos = self:_move_trackers(pos, w)
    local x = self:_get_x(pos, w)
    local y = self:_get_y(pos)
    tracker:PosAndSetVisible(x, y)
    self._trackers[id] = { tracker = tracker, pos = pos or self._n_of_trackers, x = x, w = w }
    self._n_of_trackers = self._n_of_trackers + 1
end

if EHI:GetOption("tracker_alignment") <= EHI.Const.Trackers.Alignment.Vertical_BottomToTop then

    function EHICodeManager:_get_x(pos, w)
        return self._x
    end

    if EHI:GetOption("tracker_alignment") == EHI.Const.Trackers.Alignment.Vertical_TopToBottom then

        function EHICodeManager:_get_y(pos)
            pos = pos or self._n_of_trackers
            return self._y + (pos * (self._panel_size + self._panel_offset))
        end
    else

        function EHICodeManager:_get_y(pos)
            pos = pos or self._n_of_trackers
            return self._y - (pos * (self._panel_size + self._panel_offset))
        end
    end

    function EHICodeManager:_move_trackers(pos, w)
        if pos and pos >= 0 and self._n_of_trackers > 0 and pos <= self._n_of_trackers then
            for _, tbl in pairs(self._trackers) do
                if tbl.pos and tbl.pos >= pos then
                    local final_pos = tbl.pos + 1
                    tbl.tracker:AnimateTop(self:_get_y(final_pos))
                    tbl.pos = final_pos
                end
            end
            return pos
        end
        return nil
    end

    function EHICodeManager:_rearrange_trackers(pos, w, pos_move, panel_offset_move)
        if not pos then
            return
        end
        for _, tbl in pairs(self._trackers) do
            if tbl.pos and tbl.pos > pos then
                local final_pos = tbl.pos - 1
                tbl.tracker:AnimateTop(self:_get_y(final_pos))
                tbl.pos = final_pos
            end
        end
    end

    function EHICodeManager:_change_tracker_width(id, new_w, move_the_tracker)
    end
else

    function EHICodeManager:_get_y(pos)
        return self._y
    end

    if EHI:GetOption("tracker_alignment") == EHI.Const.Trackers.Alignment.Horizontal_LeftToRight then

        function EHICodeManager:_get_x(pos, w)
            if self._n_of_trackers == 0 or pos and pos <= 0 then
                return self._x
            end
            local x = 0
            local pos_create = pos and (pos - 1) or (self._n_of_trackers - 1)
            for _, tbl in pairs(self._trackers) do
                if tbl.pos and tbl.pos == pos_create then
                    x = tbl.x + tbl.w + self._panel_offset
                    break
                end
            end
            return x
        end

        function EHICodeManager:_move_trackers(pos, w)
            if pos and pos >= 0 and self._n_of_trackers > 0 and pos <= self._n_of_trackers then
                for _, tbl in pairs(self._trackers) do
                    if tbl.pos and tbl.pos >= pos then
                        local final_x = tbl.x + w + self._panel_offset
                        tbl.tracker:AnimateLeft(final_x)
                        tbl.x = final_x
                        tbl.pos = tbl.pos + 1
                    end
                end
                return pos
            end
            return nil
        end

        function EHICodeManager:_rearrange_trackers(pos, w, pos_move, panel_offset_move)
            if not pos then
                return
            end
            pos_move = pos_move or 1
            panel_offset_move = panel_offset_move or self._panel_offset
            for _, tbl in pairs(self._trackers) do
                if tbl.pos and tbl.pos > pos then
                    local final_x = tbl.x - w - panel_offset_move
                    tbl.tracker:AnimateLeft(final_x)
                    tbl.x = final_x
                    tbl.pos = tbl.pos - pos_move
                end
            end
        end

        function EHICodeManager:_change_tracker_width(id, new_w, move_the_tracker)
            local tracker = self._trackers[id]
            if not tracker then
                return
            end
            local w = tracker.w
            local w_diff = -(new_w - w)
            if w_diff == 0 then
                return
            end
            tracker.w = new_w
            self:_rearrange_trackers(tracker.pos, w_diff, 0, 0)
        end
    else

        function EHICodeManager:_get_x(pos, w)
            if self._n_of_trackers == 0 or pos and pos <= 0 then
                return self._x
            end
            local x = 0
            local pos_create = pos and (pos - 1) or (self._n_of_trackers - 1)
            for _, tbl in pairs(self._trackers) do
                if tbl.pos and tbl.pos == pos_create then
                    x = tbl.x - w - self._panel_offset
                    break
                end
            end
            return x
        end

        function EHICodeManager:_move_trackers(pos, w)
            if pos and pos >= 0 and self._n_of_trackers > 0 and pos <= self._n_of_trackers then
                local list = self:_itemize_list_of_trackers()
                local start_pos = 0
                local previous_x = self._x
                if pos > 0 then
                    local on_pos = list[pos]
                    if on_pos then
                        previous_x = on_pos.x - w - self._panel_offset
                        on_pos.tracker:AnimateLeft(previous_x)
                        on_pos.x = previous_x
                        on_pos.pos = on_pos.pos + 1
                        start_pos = pos + 1
                    else
                        EHI:Log("[EHICodeManager:MoveTracker()] Something happened during getting the tracker on the position! Nil was returned")
                        EHI:Log("This shouldn't happen, returning nil value to create the tracker on the last available position")
                        return nil
                    end
                end
                for i = start_pos, self._n_of_trackers - 1, 1 do
                    local t_pos = list[i]
                    local final_x = previous_x - t_pos.w - self._panel_offset
                    previous_x = final_x
                    t_pos.tracker:AnimateLeft(final_x)
                    t_pos.x = final_x
                    t_pos.pos = t_pos.pos + 1
                end
                return pos
            end
            return nil
        end

        function EHICodeManager:_rearrange_trackers(pos, w, pos_move, panel_offset_move)
            if not pos then
                return
            end
            pos_move = pos_move or 1
            panel_offset_move = panel_offset_move or self._panel_offset
            for _, tbl in pairs(self._trackers) do
                if tbl.pos and tbl.pos > pos then
                    local final_x = tbl.x + w + panel_offset_move
                    tbl.tracker:AnimateLeft(final_x)
                    tbl.x = final_x
                    tbl.pos = tbl.pos - pos_move
                end
            end
        end

        function EHICodeManager:_change_tracker_width(id, new_w, move_the_tracker)
            local tracker = self._trackers[id]
            if not tracker then
                return
            end
            local w = tracker.w
            local w_diff = -(new_w - w)
            if w_diff == 0 then
                return
            end
            tracker.w = new_w
            local pos = tracker.pos
            if move_the_tracker then
                pos = pos - 1
            else
                tracker.x = tracker.x + w_diff
            end
            self:_rearrange_trackers(pos, w_diff, 0, 0)
        end
    end
end

function EHICodeManager:_itemize_list_of_trackers()
    local list = {}
    for _, tbl in pairs(self._trackers) do
        if tbl.pos then
            list[tbl.pos] = tbl
        end
    end
    return list
end

function EHICodeManager:GetTracker(id)
    local tbl = id and self._trackers[id]
    return tbl and tbl.tracker
end

function EHICodeManager:RemoveTracker(id)
    local tracker = self:GetTracker(id)
    if tracker then
        tracker:delete()
    end
end

function EHICodeManager:ForceRemoveTracker(id)
    local tracker = self:GetTracker(id)
    if tracker then
        tracker:ForceDelete()
    end
end

function EHICodeManager:_destroy_tracker(id)
    local tracker = table.remove_key(self._trackers, id)
    if tracker and tracker.pos then
        local pos, w = tracker.pos, tracker.w
        self._n_of_trackers = self._n_of_trackers - 1
        self:_rearrange_trackers(pos, w)
    end
end

function EHICodeManager:Exists(id)
    return self._trackers[id] ~= nil
end

function EHICodeManager:DoesNotExist(id)
    return not self:Exists(id)
end

function EHICodeManager:SetIcon(id, icon)
    local tracker = self:GetTracker(id)
    if tracker then
        tracker:SetIcon(icon)
    end
end

function EHICodeManager:CallTrackerFunction(id, f, ...)
    local tracker = self:GetTracker(id)
    local t_f = tracker and tracker[f]
    if t_f then
        t_f(tracker, ...)
    end
end

function EHICodeManager:CallTrackerFunction2(id, f, ...)
    local tracker = self:GetTracker(id)
    if not tracker then
        return true
    elseif tracker[f] then
        tracker[f](tracker, ...)
    end
end

if EHI:GetOption("show_trackers") then
    dofile(string.format("%shud/trackers.lua", EHI.LuaPath))
end

function EHICodeManager:SetPlayerHUD(panel)
    self._wp_panel = panel
    for id, params in pairs(self._stored_waypoints) do
        self:AddWaypoint(id, params)
    end
    self._stored_waypoints = {}
end

function EHICodeManager:AddWaypoint(id, params)
    if not self._wp_enabled then
        return
    elseif not self._wp_panel then
        self._stored_waypoints[id] = params
        return
    elseif self._waypoints[id] then
        self:RemoveWaypoint(id)
    end
    params.id = id
    params.timer = 0
    params.pause_timer = 1
    params.no_sync = true
    params.present_timer = params.present_timer or self._present_timer
    local waypoint = managers.hud:AddEHIWaypoint(id, params)
    if not waypoint then
        return
    elseif not (waypoint.bitmap and waypoint.timer_gui) then
        self._wp_enabled = false
        managers.hud:remove_waypoint(id)
        return
    end
    self:_set_waypoint_initial_icon(waypoint, params)
    local w = (params.class_table or _G[params.class or self._base_waypoint_class]):new(waypoint, params)
    self._waypoints[id] = w
end

function EHICodeManager:AddWaypointlessWaypoint(id, params)
    if not self._wp_enabled then
        return
    elseif self._waypoints[id] then
        self:RemoveWaypoint(id)
    end
    params.id = id
    self._waypoints[id] = (params.class_table or _G[params.class or self._base_waypoint_class]):new(nil, params)
end

function EHICodeManager:_create_vanilla_waypoint(id, icon, position, present_timer)
    if not (self._wp_enabled and self._wp_panel) then
        return
    end
    local params = {}
    params.id = id
    params.icon = icon or "pd2_lootdrop"
    params.timer = 0
    params.pause_timer = 1
    params.present_timer = present_timer or self._present_timer
    params.position = position
    local waypoint = managers.hud:AddEHIWaypoint(id, params)
    if not waypoint then
        return
    elseif not (waypoint.bitmap and waypoint.timer_gui) then
        managers.hud:remove_waypoint(id)
        return
    end
    self:_set_waypoint_initial_icon(waypoint, params)
    return waypoint
end

function EHICodeManager:RemoveWaypoint(id)
    local wp = table.remove_key(self._waypoints, id)
    if wp then
        wp:destroy()
        managers.hud:remove_waypoint(id)
    end
end

function EHICodeManager:RestoreVanillaWaypoint(id)
end

function EHICodeManager:_unpack_icon(data)
    if data.texture then
        return data.texture, data.texture_rect
    end
    return self._get_icon(type(data.icon) == "table" and data.icon[1] or data.icon  )
end

function EHICodeManager:_set_bitmap_image(bitmap, icon, texture_rect)
    if bitmap then
        if texture_rect then
            bitmap:set_image(icon, unpack(texture_rect))
        else
            bitmap:set_image(icon)
        end
        bitmap:set_size(32, 32)
    end
end

function EHICodeManager:_set_waypoint_initial_icon(wp, params)
    local icon, texture_rect = self:_unpack_icon(params)
    self:_set_bitmap_image(wp.bitmap, icon, texture_rect)
    wp.size = Vector3(32, 32, 0)
    self:_set_bitmap_image(wp.bitmap_world, icon, texture_rect)
end

function EHICodeManager:SetWaypointIcon(id, new_icon)
    if id and self._waypoints[id] then
        local wp = managers.hud:get_waypoint_data(id)
        if wp then
            self:_set_waypoint_initial_icon(wp, { icon = new_icon })
        end
    end
end

function EHICodeManager:SetWaypointPosition(id, pos)
    if self:WaypointExists(id) then
        local wp = managers.hud:get_waypoint_data(id)
        if wp and pos then
            wp.position = pos
            wp.init_data.position = pos
        end
    end
end

function EHICodeManager:WaypointExists(id)
    return id and self._waypoints[id] ~= nil or false
end

function EHICodeManager:CallWaypointFunction(id, f, ...)
    local wp = self._waypoints[id]
    if wp and wp[f] then
        wp[f](wp, ...)
    end
end

function EHICodeManager:CallWaypointFunction2(id, f, ...)
    local wp = id and self._waypoints[id]
    if not wp then
        return true
    elseif wp[f] then
        wp[f](wp, ...)
    end
end

if EHI:GetOption("show_waypoints") then
    dofile(string.format("%shud/waypoints.lua", EHI.LuaPath))
end

function EHICodeManager:init_finalize()
    EHI:AddOnAlarmCallback(function()
        for _, def in pairs(self._trackers) do
            def.tracker:SwitchToLoudMode()
        end
    end)
    if self._wp_enabled then
        EHI:AddOnAlarmCallback(function()
            for _, waypoint in pairs(self._waypoints) do
                waypoint:SwitchToLoudMode()
            end
        end)
    end
end

function EHICodeManager:Remove(id, waypoint_id)
    self:RemoveTracker(id)
    self:RemoveWaypoint(waypoint_id or id)
end

function EHICodeManager:ForceRemove(id, waypoint_id)
    self:ForceRemoveTracker(id)
    self:RemoveWaypoint(waypoint_id or id)
end

function EHICodeManager:Call(id, f, ...)
    self:CallTrackerFunction(id, f, ...)
    self:CallWaypointFunction(id, f, ...)
end

function EHICodeManager:destroy()
    for id, _ in pairs(self._trackers) do
        self._trackers[id] = nil
    end
    for id, _ in pairs(self._waypoints) do
        self._waypoints[id] = nil
    end
    if self._ws and alive(self._ws) then
        managers.gui_data:destroy_workspace(self._ws)
        self._ws = nil
    end
end

return EHICodeManager
