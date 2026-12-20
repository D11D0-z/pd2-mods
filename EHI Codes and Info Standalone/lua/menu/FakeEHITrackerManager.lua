local EHI = EHI_CAI

FakeEHITrackerManager = {}
FakeEHITrackerManager._ENUMS = {
    Alignment = {
        Vertical_TopDown = 1,
        Vertical_DownTop = 2,
        Vertical = 2,
        Horizontal_LtR = 3,
        Horizontal_RtL = 4,
        Horizontal = 3
    },
    VerticalPanelAnim = {
        LeftToRight = 1,
        RightToLeft = 2
    }
}
FakeEHITrackerManager.make_fine_text = BlackMarketGui.make_fine_text
FakeEHITrackerManager._convert_safe_rect_to_full = tweak_data.ehi_cai.shared.ConvertSafeRectToFull

function FakeEHITrackerManager:new(panel, aspect_ratio)
    self._tweak_data = tweak_data.ehi_cai.default.tracker
    self._panel = panel:panel()
    self._scale = EHI:GetOption("scale")
    self._aspect_ratio = _G.IS_VR and 1 or aspect_ratio
    self._x, self._y = self._convert_safe_rect_to_full(EHI:GetOption("x_offset"), EHI:GetOption("y_offset"), self._aspect_ratio)
    self._text_scale = EHI:GetOption("text_scale")
    self._bg_visibility = EHI:GetOption("show_tracker_bg")
    self._corner_visibility = EHI:GetOption("show_tracker_corners")
    self._tracker_alignment = EHI:GetOption("tracker_alignment")
    self._tracker_vertical_anim = EHI:GetOption("tracker_vertical_w_anim")
    self._icons_pos = EHI:GetOption("show_icon_position")
    self._panel_size = self._tweak_data.size_h * self._scale
    self._panel_offset = self._tweak_data.offset * self._scale
    self._horizontal = {
        x = self._x,
        y = self._y,
        x_offset = 0
    }
    self._vertical = {
        x = self._x,
        y = self._y,
        y_offset = 0,
        max_icons = 4
    }
    self._tracker_format_data =
    {
        time = EHI:GetOption("time_format"),
        equipment = EHI:GetOption("equipment_format"),
        killed_civilians = EHI:GetOption("show_trade_delay_amount_of_killed_civilians"),
        show_alarm_enemies = EHI:GetOption("show_enemy_count_show_pagers"),
        civilian_count = EHI:GetOption("civilian_count_tracker_format"),
        hostage_count = EHI:GetOption("hostage_count_tracker_format"),
        minion = EHI:GetOption("show_minion_option")
    }
    self._trackers_enabled = EHI:GetOption("show_trackers")
    self:_update_tracker_internal_data()
    self:AddFakeTrackers()
    return self
end

function FakeEHITrackerManager:_update_tracker_internal_data()
    local tracker = FakeEHITracker
    tracker._text_scale = self._text_scale
    tracker._gap_scaled = tracker._gap * self._scale
    tracker._icon_size_scaled = self._tweak_data.size_h * self._scale
    tracker._icon_gap_size_scaled = tracker._icon_gap_size * self._scale
    tracker._default_bg_size = self._tweak_data.size_w * self._scale
end

function FakeEHITrackerManager:AddFakeTrackers()
    self._n_of_trackers = 0
    self._fake_trackers = {}
    if not self._trackers_enabled then
        return
    end
    self:AddFakeTracker({ id = "code", icons = { "code" }, class = "FakeEHICodeTracker" })
    self:AddFakeTracker({ id = "colored_code", icons = { "code" }, class = "FakeEHIColoredCodesTracker" })
    self:AddFakeTracker({ id = "correct_cables", icons = { "C_Classics_H_NoMercy_OrWasIt" }, class = "FakeEHICorrectCablesTracker" })
    self:AddFakeTracker({ id = "correct_place", time = "Foggy Bottom", icons = { "sidebar_question" }, extend_half = true })
    self:AddFakeTracker({ id = "correct_name", time = "IT Guy Name", icons = { "wp_hack" }, extend_half = true })
    self:AddPreviewText()
    if self._tracker_alignment == self._ENUMS.Alignment.Horizontal_RtL then
        for i, tracker in ipairs(self._fake_trackers) do
            tracker:SetPos(self:GetPos2(tracker, i - 1))
        end
    end
end

function FakeEHITrackerManager:AddFakeTracker(params)
    if self._n_of_trackers == 0 then
        params.first = true
        self:CreateFakeTracker(params)
        self:_update_border_color(self._fake_trackers[1]._bg_box)
    else
        self:CreateFakeTracker(params)
    end
end

function FakeEHITrackerManager:CreateFakeTracker(params)
    params.x, params.y = self:GetPos(self._n_of_trackers)
    params.scale = self._scale
    params.bg = self._bg_visibility
    params.corners = self._corner_visibility
    params.icon_pos = self._icons_pos
    params.tracker_alignment = self._tracker_alignment
    params.tracker_vertical_anim = self._tracker_vertical_anim
    local tracker = _G[params.class or "FakeEHITracker"]:new(self._panel, params)
    self._n_of_trackers = self._n_of_trackers + 1
    self._fake_trackers[self._n_of_trackers] = tracker
end

function FakeEHITrackerManager:_update_border_color(bg_box)
    bg_box:child("right_bottom"):set_color(Color.white)
    bg_box:child("left_bottom"):set_color(Color.white)
    bg_box:child("right_top"):set_color(Color.white)
    bg_box:child("left_top"):set_color(Color.white)
    if self._tracker_alignment == self._ENUMS.Alignment.Vertical_DownTop then
        if self._tracker_vertical_anim == self._ENUMS.VerticalPanelAnim.RightToLeft then
            bg_box:child("right_bottom"):set_color(Color.red)
        else
            bg_box:child("left_bottom"):set_color(Color.red)
        end
    elseif self._tracker_alignment <= self._ENUMS.Alignment.Vertical and self._tracker_vertical_anim == self._ENUMS.VerticalPanelAnim.RightToLeft then
        bg_box:child("right_top"):set_color(Color.red)
    else
        bg_box:child("left_top"):set_color(Color.red)
    end
end

function FakeEHITrackerManager:UpdateTrackerState(state)
    if self._trackers_enabled == state then
        return
    end
    self._trackers_enabled = state
    if state then
        self:AddFakeTrackers()
    else
        self:Redraw()
    end
    self:UpdatePreviewTextVisibility(state)
end

function FakeEHITrackerManager:AddPreviewText()
    if self._n_of_trackers <= 0 then
        self:UpdatePreviewTextVisibility(false, true)
        return
    elseif not self._preview_text then
        self._preview_text = self._panel:text({
            name = "preview_text",
            text = managers.localization:text("ehi_cai_preview"),
            font_size = 23,
            font = tweak_data.menu.pd2_large_font,
            align = "center",
            vertical = "center",
            layer = 401,
            visible = true
        })
        self:make_fine_text(self._preview_text)
    end
    self:SetPreviewTextPosition()
end

function FakeEHITrackerManager:SetPreviewTextPosition()
    if self._preview_text then
        self._preview_text:set_x(self._x)
        if self._tracker_alignment == self._ENUMS.Alignment.Vertical_DownTop then
            self._preview_text:set_top(self:GetY(1) + self._panel_offset)
        else
            self._preview_text:set_bottom(self:GetY(0) - self._panel_offset)
        end
    end
end

function FakeEHITrackerManager:UpdatePreviewTextVisibility(visibility, force_visibility)
    if self._preview_text and (force_visibility or self._n_of_trackers > 0) then
        self._preview_text:set_visible(visibility)
    end
end

function FakeEHITrackerManager:GetPos(pos)
    local x, y = self._x, self._y
    if self._tracker_alignment <= 2 then
        local from_bottom = self._tracker_alignment == 2
        local new_y = self:GetY(pos, true, from_bottom)
        local h = from_bottom and (new_y - self._panel_offset - self._panel_size) or (new_y + self._panel_offset + self._panel_size)
        if (from_bottom and h < 0) or h > self._panel:h() then
            self._vertical.y_offset = pos
            local new_x
            if self._tracker_vertical_anim == 2 then
                new_x = self._vertical.x - self:GetTrackerSize(self._vertical.max_icons)
            else
                new_x = self._vertical.x + self:GetTrackerSize(self._vertical.max_icons)
            end
            self._vertical.x = new_x
            x = new_x
        else
            x = self._vertical.x
            y = new_y
        end
    elseif self._tracker_alignment == 3 and pos > 0 then
        local fake = self._fake_trackers[pos]
        x = fake._panel:right() + (fake:GetTrackerSize() - fake._panel:w()) + self._panel_offset
    end
    return x, y
end

function FakeEHITrackerManager:GetPos2(tracker, pos)
    local x = self._x
    if pos > 0 then
        local previous = self._fake_trackers[pos]
        x = previous._panel:left() - tracker:GetTrackerSize() - self._panel_offset
    end
    return x, self._y
end

function FakeEHITrackerManager:GetY(pos, vectical, vertical_from_bottom)
    local corrected_pos = vectical and (pos - self._vertical.y_offset) or pos
    if vertical_from_bottom then
        return self._y - (corrected_pos * (self._panel_size + self._panel_offset))
    end
    return self._y + (corrected_pos * (self._panel_size + self._panel_offset))
end

function FakeEHITrackerManager:GetTrackerSize(n_of_icons)
    local panel_with_offset = self._panel_size + self._panel_offset
    local gap = 5 * n_of_icons
    local icons = self._tweak_data.size_h * n_of_icons
    local final_size = (self._tweak_data.size_w + panel_with_offset + gap + icons) * self._scale
    return final_size
end

function FakeEHITrackerManager:UpdateTracker(id, value)
    local tracker = self:GetTracker(id)
    if not not tracker ~= value then
        self:Redraw()
    end
end

function FakeEHITrackerManager:_update_tracker_x(x)
    self._vertical.x = x or self._x
    self._vertical.y_offset = 0
    if self._tracker_alignment == self._ENUMS.Alignment.Horizontal_RtL then
        for i, tracker in ipairs(self._fake_trackers) do
            tracker:SetPos(self:GetPos2(tracker, i - 1))
        end
    else
        for i, tracker in ipairs(self._fake_trackers) do
            local x_new, _ = self:GetPos(i - 1)
            tracker:SetX(x_new)
        end
    end
end

function FakeEHITrackerManager:UpdateXOffset(x)
    local x_full, _ = self._convert_safe_rect_to_full(x, 0, self._aspect_ratio)
    if self._x == x_full then
        return
    end
    self._x = x_full
    self:_update_x_offset_fast(x_full)
end

function FakeEHITrackerManager:_update_x_offset_fast(x_full)
    self:_update_tracker_x(x_full)
    self:SetPreviewTextPosition()
end

function FakeEHITrackerManager:UpdateYOffset(y)
    local _, y_full = self._convert_safe_rect_to_full(0, y, self._aspect_ratio)
    if self._y == y_full then
        return
    end
    self._y = y_full
    self._vertical.x = self._x
    self._vertical.y = y_full
    self._vertical.y_offset = 0
    if self._tracker_alignment == self._ENUMS.Alignment.Horizontal_RtL then
        for _, tracker in ipairs(self._fake_trackers) do
            tracker:SetY(y_full)
        end
    else
        for i, tracker in ipairs(self._fake_trackers) do
            local x_new, y_new = self:GetPos(i - 1)
            tracker:SetPos(x_new, y_new)
        end
    end
    self:SetPreviewTextPosition()
end

function FakeEHITrackerManager:UpdateTextScale(scale)
    if self._text_scale == scale then
        return
    end
    self._text_scale = scale
    FakeEHITracker._text_scale = scale
    for _, tracker in ipairs(self._fake_trackers) do
        tracker:UpdateTextScale()
    end
end

function FakeEHITrackerManager:UpdateScale(scale)
    if self._scale == scale then
        return
    end
    self._scale = scale
    self._panel_size = self._tweak_data.size_h * scale
    self._panel_offset = self._tweak_data.offset * scale
    self:_update_tracker_internal_data()
    self:Redraw()
end

function FakeEHITrackerManager:UpdateBGVisibility(visibility)
    self._bg_visibility = visibility
    for _, tracker in ipairs(self._fake_trackers) do
        tracker:UpdateBGVisibility(visibility, self._corner_visibility)
    end
end

function FakeEHITrackerManager:UpdateCornerVisibility(visibility)
    self._corner_visibility = visibility
    if self._bg_visibility then
        for _, tracker in ipairs(self._fake_trackers) do
            tracker:UpdateCornerVisibility(visibility)
        end
    end
end

function FakeEHITrackerManager:UpdateIconsPosition(position)
    self._icons_pos = position
    for _, tracker in ipairs(self._fake_trackers) do
        tracker:UpdateIconsPosition(position)
    end
end

function FakeEHITrackerManager:UpdateTrackerAlignment(alignment)
    if self._tracker_alignment == alignment then
        return
    end
    self._tracker_alignment = alignment
    self:Redraw()
end

function FakeEHITrackerManager:UpdateTrackerVerticalAnim(anim)
    if self._tracker_vertical_anim == anim then
        return
    end
    self._tracker_vertical_anim = anim
    for _, tracker in ipairs(self._fake_trackers) do
        tracker:UpdateTrackerVerticalAnim(anim)
    end
    if self._tracker_alignment <= self._ENUMS.Alignment.Vertical then
        self:_update_tracker_x()
    end
end

function FakeEHITrackerManager:Redraw()
    for _, tracker in ipairs(self._fake_trackers) do
        tracker:destroy()
    end
    self._fake_trackers = nil
    self._horizontal.x = self._x
    self._horizontal.y = self._y
    self._horizontal.x_offset = 0
    self._vertical.x = self._x
    self._vertical.y = self._y
    self._vertical.y_offset = 0
    self:AddFakeTrackers()
end

function FakeEHITrackerManager:GetTracker(id)
    for _, tracker in ipairs(self._fake_trackers) do
        if tracker:CompareID(id) then
            return tracker
        end
    end
end

function FakeEHITrackerManager:ForceReposition()
    if self._tracker_alignment >= self._ENUMS.Alignment.Horizontal then
        self:_update_x_offset_fast()
    end
end

function FakeEHITrackerManager:CallFunction(id, f, ...)
    local tracker = self:GetTracker(id)
    if tracker and tracker[f] then
        tracker[f](tracker, ...)
    end
end

dofile(EHI.LuaPath .. "menu/FakeEHITracker.lua")
