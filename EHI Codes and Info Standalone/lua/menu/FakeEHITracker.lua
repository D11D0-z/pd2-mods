local EHI = EHI_CAI
local GetIcon = tweak_data.ehi_cai.default.tracker.get_icon

local function HUDBGBox_create(panel, params, config)
    local box_panel = panel:panel(params)
    local corner_visible = config.bg_visible and config.corner_visible
    local w, h = box_panel:size()

    box_panel:rect({
        blend_mode = "normal",
        name = "bg",
        halign = "grow",
        alpha = 0.25,
        layer = -1,
        valign = "grow",
        color = Color(1, 0, 0, 0),
        visible = config.bg_visible
    })

    box_panel:bitmap({
        texture = "guis/textures/pd2/hud_corner",
        name = "left_top",
        visible = corner_visible,
        halign = "left",
        valign = "top",
        color = Color.white,
        blend_mode = "add"
    })
    box_panel:bitmap({
        texture = "guis/textures/pd2/hud_corner",
        name = "left_bottom",
        visible = corner_visible,
        halign = "left",
        rotation = -90,
        valign = "bottom",
        color = Color.white,
        blend_mode = "add"
    }):set_bottom(h)
    box_panel:bitmap({
        texture = "guis/textures/pd2/hud_corner",
        name = "right_top",
        visible = corner_visible,
        halign = "right",
        rotation = 90,
        valign = "top",
        color = Color.white,
        blend_mode = "add"
    }):set_right(w)
    box_panel:bitmap({
        texture = "guis/textures/pd2/hud_corner",
        name = "right_bottom",
        visible = corner_visible,
        halign = "right",
        rotation = 180,
        valign = "bottom",
        color = Color.white,
        blend_mode = "add"
    }):set_rightbottom(w, h)

    return box_panel
end

FakeEHITracker = class()
FakeEHITracker._text_color = Color.white
FakeEHITracker._parent_class = FakeEHITrackerManager
FakeEHITracker._format = FakeEHITrackerManager._tracker_format_data
FakeEHITracker._gap = tweak_data.ehi_cai.default.tracker.gap
FakeEHITracker._icon_size = tweak_data.ehi_cai.default.tracker.size_h
FakeEHITracker._icon_gap_size = FakeEHITracker._icon_size + FakeEHITracker._gap
FakeEHITracker._init_create_text = true

function FakeEHITracker:init(panel, params)
    self:pre_init(params)
    self._first = params.first
    self._tracker_alignment = params.tracker_alignment
    self.__adjust_pos_on_horizon_right_to_left = self._tracker_alignment == 4
    self._tracker_vertical_anim_left = params.tracker_vertical_anim == 2
    self._corners_visible = params.corners
    self._icons = {}
    self._n_of_icons = 0
    self.__icon_pos_left = params.icon_pos == 1
    if params.icons then
        self._n_of_icons = #params.icons
    end
    self._n = self._n_of_icons
    self._all_text = {}
    self._all_text_n = 1
    self._panel = panel:panel({
        x = params.x,
        y = params.y,
        w = (self._parent_class._tweak_data.size_w + (self._icon_gap_size * self._n_of_icons)) * params.scale,
        h = self._icon_size_scaled,
        alpha = 1,
        visible = true
    })
    self._time = params.time or 0
    self._bg_box = HUDBGBox_create(self._panel, {
        x = self.__icon_pos_left and (self._icon_gap_size_scaled * self._n_of_icons) or 0,
        w = self._default_bg_size,
        h = self._icon_size_scaled
    }, {
        bg_visible = params.bg,
        corner_visible = self._corners_visible
    })
    self:UpdateCornerVisibility(params.bg and self._corners_visible)
    if params.extend then
        self:SetBGSize()
    elseif params.extend_half then
        self:SetBGSize(self._bg_box:w() / 2)
    end
    if self._init_create_text then
        self._text = self:CreateText({
            text = self:Format(),
            w = params.extend_half and self._bg_box:w() or self._default_bg_size,
            FitTheText = true
        })
    end
    if self._n_of_icons > 0 then
        if params.first_icon_pos and params.icons[params.first_icon_pos] then
            self._first_icon_pos = params.first_icon_pos
        end
        local start = self.__icon_pos_left and 0 or self._bg_box:w()
        local icon_gap = self.__icon_pos_left and 0 or self._gap_scaled
        for i, v in ipairs(params.icons) do
            if type(v) == "string" then
                local texture, rect = GetIcon(v)
                self:CreateIcon(i, texture, rect, start + icon_gap, true, Color.white, 1)
            else
                local texture, rect = GetIcon(v.icon)
                self:CreateIcon(i, texture, rect, start + icon_gap,
                    v.visible ~= false,
                    v.color,
                    v.alpha or 1)
            end
            start = start + self._icon_size_scaled
            icon_gap = icon_gap + self._gap_scaled
        end
    end
    self._id = params.ids or params.id
    self:post_init(params)
end

function FakeEHITracker:pre_init(params)
end

function FakeEHITracker:post_init(params)
end

function FakeEHITracker:CreateText(params)
    params = params or {}
    local text = self._bg_box:text({
        text = params.text or "",
        align = "center",
        vertical = "center",
        x = params.x or params.left  ,
        w = params.w or self._bg_box:w(),
        h = params.h or self._bg_box:h(),
        font = tweak_data.menu.pd2_large_font,
        font_size = self._panel:h() * self._text_scale,
        color = params.color or self._text_color,
        visible = params.visible ~= false
    })
    if params.FitTheText then
        self:FitTheText(text)
    end
    self._all_text[self._all_text_n] = text
    self._all_text_n = self._all_text_n + 1
    return text
end

function FakeEHITracker:CreateIcon(i, texture, texture_rect, x, visible, color, alpha)
    self._icons[i] = self._panel:bitmap({
        texture = texture,
        texture_rect = texture_rect,
        color = color or Color.white,
        alpha = alpha or 1,
        visible = visible ~= false,
        x = x,
        w = self._icon_size_scaled,
        h = self._icon_size_scaled
    })
end

function FakeEHITracker:GetBGBoxRight()
    return self._bg_box:right() - self._bg_box:x()
end

function FakeEHITracker:SetBGSize(w, type, dont_recalculate_panel_w, dont_move_icons)
    if self._tracker_vertical_anim_left and self._tracker_alignment <= 2 then
        self._panel:move(-(w or self._bg_box:w()), 0)
    end
    local original_w = self._bg_box:w()
    w = w or original_w
    if not type or type == "add" then
        self._bg_box:grow(w, 0)
    elseif type == "sub" then
        self._bg_box:grow(-w, 0)
    else
        self._bg_box:set_w(w)
    end
    if not dont_recalculate_panel_w then
        self._panel:set_w(self:GetTrackerSize())
        if not dont_move_icons then
            self:_set_icons_x()
        end
    end
end

function FakeEHITracker:FitTheText(text)
    text = text or self._text
    text:set_font_size(self._panel:h() * self._text_scale)
    local w = select(3, text:text_rect())
    if w > text:w() then
        text:set_font_size(text:font_size() * (text:w() / w) * self._text_scale)
    end
end

function FakeEHITracker:Format()
    return self._time
end

function FakeEHITracker:SetX(x)
    self._panel:set_x(x)
    if self.__adjust_pos_on_horizon_right_to_left then

    elseif self._tracker_vertical_anim_left then
        if self._bg_box:w() > self._default_bg_size then
            self._panel:set_x(self._panel:x() - (self._bg_box:w() - self._default_bg_size))
        elseif self.__icon_pos_left and self._n_of_icons > 1 and self._n > 1 then
            local n_of_icons = self._n_of_icons - 1
            self._panel:set_x(self._panel:x() - (self._icon_gap_size_scaled * n_of_icons))
        end
    end
end

function FakeEHITracker:SetY(y)
    self._panel:set_y(y)
end

function FakeEHITracker:SetPos(x, y)
    self:SetX(x)
    self:SetY(y)
end

function FakeEHITracker:UpdateBGVisibility(visibility, corners)
    self._bg_box:child("bg"):set_visible(visibility)
    self:UpdateCornerVisibility(visibility and corners)
end

function FakeEHITracker:UpdateCornerVisibility(visibility)
    self._corners_visible = visibility
    self._bg_box:child("left_top"):hide()
    self._bg_box:child("left_bottom"):hide()
    self._bg_box:child("right_top"):hide()
    self._bg_box:child("right_bottom"):hide()
    if visibility then
        self._bg_box:child("left_top"):show()
        self._bg_box:child("left_bottom"):show()
        self._bg_box:child("right_top"):show()
        self._bg_box:child("right_bottom"):show()
    elseif not self._first then
        return
    elseif self._tracker_alignment == 2 then
        if self._tracker_vertical_anim_left then
            self._bg_box:child("right_bottom"):show()
        else
            self._bg_box:child("left_bottom"):show()
        end
    elseif self._tracker_alignment <= 2 and self._tracker_vertical_anim_left then
        self._bg_box:child("right_top"):show()
    else
        self._bg_box:child("left_top"):show()
    end
end

function FakeEHITracker:_set_icon_x(previous_icon, icon)
    icon = icon or self._icons[1]
    if icon then
        local x = previous_icon and previous_icon:right() or (self.__icon_pos_left and 0 or self._bg_box:w())
        local gap = previous_icon and self._gap_scaled or (self.__icon_pos_left and 0 or self._gap_scaled)
        icon:set_x(x + gap)
    end
end

function FakeEHITracker:_set_icons_x()
    local previous_icon
    for _, icon in ipairs(self._icons) do
        self:_set_icon_x(previous_icon, icon)
        previous_icon = icon
    end
end

function FakeEHITracker:UpdateIconsPosition(pos)
    local left_pos = pos == 1
    self.__icon_pos_left = left_pos
    self._bg_box:set_x(left_pos and (self._icon_gap_size_scaled * self._n_of_icons) or 0)
    self:_set_icons_x()
end

function FakeEHITracker:UpdateTextScale()
    for _, text in ipairs(self._all_text) do
        self:FitTheText(text)
    end
end

function FakeEHITracker:UpdateTrackerVerticalAnim(anim)
    local vertical = anim == 2
    if self._tracker_vertical_anim_left == vertical then
        return
    end
    self._tracker_vertical_anim_left = vertical
    if self._tracker_alignment >= 3 then
        return
    elseif self._first then
        self._parent_class:_update_border_color(self._bg_box)
    end
    self:UpdateCornerVisibility(self._bg_box:child("bg"):visible() and self._corners_visible)
end

function FakeEHITracker:GetTrackerSize()
    return self._bg_box:w() + self._icon_gap_size_scaled
end

function FakeEHITracker:Reposition()
    self._parent_class:ForceReposition()
end

function FakeEHITracker:CompareID(id)
    if type(self._id) == "string" then
        return id == self._id
    end
    return table.contains(self._id, id)
end

function FakeEHITracker:destroy()
    if alive(self._panel) then
        self._panel:parent():remove(self._panel)
    end
end

FakeEHICodeTracker = class(FakeEHITracker)
function FakeEHICodeTracker:pre_init(params)
    self._code = tostring(math.random(0, 9999))
end

function FakeEHICodeTracker:Format()
    return self._code
end

FakeEHIColoredCodesTracker = class(FakeEHITracker)
FakeEHIColoredCodesTracker._init_create_text = false
function FakeEHIColoredCodesTracker:post_init(params)
    local third = self._bg_box:w() / 3
    self._red = self:CreateText({
        text = tostring(math.random(0, 9)),
        w = third,
        h = self._icon_size_scaled,
        color = Color.red
    })
    self._green = self:CreateText({
        text = tostring(math.random(0, 9)),
        w = third,
        h = self._icon_size_scaled,
        color = Color.green,
        left = self._red:right()
    })
    self._blue = self:CreateText({
        text = tostring(math.random(0, 9)),
        w = third,
        h = self._icon_size_scaled,
        color = tweak_data.ehi_cai:ColorRedirect(Color.blue),
        left = self._green:right()
    })
end

FakeEHICorrectCablesTracker = class(FakeEHITracker)
FakeEHICorrectCablesTracker._codes =
{
    { "r", Color.red },
    { "g", Color.green },
    { "b", tweak_data.ehi_cai:ColorRedirect(Color.blue) },
    { "y", Color.yellow }
}
function FakeEHICorrectCablesTracker:post_init(params)
    self._text:set_w(self._bg_box:w() / 2)
    local first_code = math.random(1, 4)
    local code = self._codes[first_code]
    self._text:set_text(managers.localization:text(string.format("ehi_cai_color_%s", code[1])))
    self._text:set_color(code[2])
    local remaining_codes = table.exclude(self._codes, code)
    local second = remaining_codes[math.random(1, 3)]
    self._text2 = self:CreateText({
        w = self._text:w(),
        text = managers.localization:text(string.format("ehi_cai_color_%s", second[1])),
        left = self._text:right(),
        color = second[2],
        FitTheText = true
    })
end
