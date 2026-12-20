local EHI = EHI_CAI

local function visibility(o, end_a)
    local t, TOTAL_T = 0, 0.18
    local start_a = o:alpha()
    while TOTAL_T > t do
        local dt = coroutine.yield()
        t = math.min(t + dt, TOTAL_T)
        o:set_alpha(math.lerp(start_a, end_a, t / TOTAL_T))
    end
end

local function top(o, target_y)
    local t, total = 0, 0.18
    local from_y = o:y()
    while t < total do
        t = t + coroutine.yield()
        o:set_y(math.lerp(from_y, target_y, t / total))
    end
    o:set_y(target_y)
end

local function top_left(o, target_x, target_y)
    local t, total = 0, 0.18
    local from_x, from_y = o:position()
    while t < total do
        t = t + coroutine.yield()
        local lerp = t / total
        o:set_position(math.lerp(from_x, target_x, lerp), math.lerp(from_y, target_y, lerp))
    end
    o:set_position(target_x, target_y)
end

local function left(o, target_x)
    local t, total = 0, 0.18
    local from_x = o:x()
    while t < total do
        t = t + coroutine.yield()
        o:set_x(math.lerp(from_x, target_x, t / total))
    end
    o:set_x(target_x)
end
local panel_w
if EHI:GetOption("tracker_alignment") == EHI.Const.Trackers.Alignment.Horizontal_RightToLeft or EHI:IsVerticalAlignmentAndOption("tracker_vertical_w_anim") == EHI.Const.Trackers.Vertical.WidthAnim.RightToLeft then
    if EHI:GetOption("show_tracker_bg") then

        panel_w = function(o, target_w)
            local TOTAL_T = 0.18
            local from_x, from_w = o:x(), o:w()
            local abs = -(from_w - target_w)
            local target_x = from_x + -(target_w - from_w)
            local t = (1 - abs / abs) * TOTAL_T
            while TOTAL_T > t do
                local dt = coroutine.yield()
                t = math.min(t + dt, TOTAL_T)
                local lerp = t / TOTAL_T
                o:set_x(math.lerp(from_x, target_x, lerp))
                o:set_w(math.lerp(from_w, target_w, lerp))
            end
        end
    else

        panel_w = function(o, target_w)
            local from_w = o:w()
            o:set_x(o:x() + -(target_w - from_w))
            o:set_w(target_w)
        end
    end
elseif EHI:GetOption("show_tracker_bg") then

    panel_w = function(o, target_w)
        local TOTAL_T = 0.18
        local from_w = o:w()
        local abs = -(from_w - target_w)
        local t = (1 - abs / abs) * TOTAL_T
        while TOTAL_T > t do
            local dt = coroutine.yield()
            t = math.min(t + dt, TOTAL_T)
            o:set_w(math.lerp(from_w, target_w, t / TOTAL_T))
        end
    end
else

    panel_w = function(o, target_w)
        o:set_w(target_w)
    end
end

local function icon_x(o, target_x)
    local TOTAL_T = 0.18
    local from_x = o:x()
    local t = (1 - math.abs(from_x - target_x) / math.abs(from_x - target_x)) * TOTAL_T
    while TOTAL_T > t do
        local dt = coroutine.yield()
        t = math.min(t + dt, TOTAL_T)
        o:set_x(math.lerp(from_x, target_x, t / TOTAL_T))
    end
end

local function text_move_x_w(o, target_x, target_w, fit_the_text_after_anim, self)
    local t, TOTAL_T = 0, 0.18
    local from_x, from_w = o:x(), o:w()
    while TOTAL_T > t do
        local dt = coroutine.yield()
        t = math.min(t + dt, TOTAL_T)
        local lerp = t / TOTAL_T
        o:set_x(math.lerp(from_x, target_x, lerp))
        o:set_w(math.lerp(from_w, target_w, lerp))
    end
    if fit_the_text_after_anim then
        self:FitTheText(o)
    end
end

local function destroy(o, skip_anim, self)
    if not skip_anim then
        visibility(o, 0)
    end
    o:parent():remove(o)
end
local GetIcon = tweak_data.ehi_cai.default.tracker.get_icon
local Color = Color

local bg_visibility = EHI:GetOption("show_tracker_bg")
local corner_visibility = EHI:GetOption("show_tracker_corners")

local function CreateHUDBGBox(panel, params)
    local box_panel = panel:panel(params)
	box_panel:rect({
		blend_mode = "normal",
		name = "bg",
		halign = "grow",
		alpha = 0.25,
		layer = -1,
		valign = "grow",
		color = Color(1, 0, 0, 0),
        visible = bg_visibility
	})
    if bg_visibility and corner_visibility then
        local w, h = box_panel:size()
        box_panel:bitmap({
            texture = "guis/textures/pd2/hud_corner",
            visible = true,
            halign = "left",
            valign = "top",
            blend_mode = "add"
        })
        box_panel:bitmap({
            texture = "guis/textures/pd2/hud_corner",
            visible = true,
            halign = "left",
            rotation = -90,
            valign = "bottom",
            blend_mode = "add"
        }):set_bottom(h)
        box_panel:bitmap({
            texture = "guis/textures/pd2/hud_corner",
            visible = true,
            halign = "right",
            rotation = 90,
            valign = "top",
            blend_mode = "add"
        }):set_right(w)
        box_panel:bitmap({
            texture = "guis/textures/pd2/hud_corner",
            visible = true,
            halign = "right",
            rotation = 180,
            valign = "bottom",
            blend_mode = "add"
        }):set_rightbottom(w, h)
    end
	return box_panel
end

EHITracker = class()
EHITracker._needs_update = true
EHITracker._fade_time = 5
EHITracker._scale = EHI:GetOption("scale")
EHITracker._text_scale = EHI:GetOption("text_scale")

EHITracker._icon_gap_size = tweak_data.ehi_cai.default.tracker.size_h + tweak_data.ehi_cai.default.tracker.gap

EHITracker._icon_gap_size_scaled = EHITracker._icon_gap_size * EHITracker._scale

EHITracker._icon_size_scaled = tweak_data.ehi_cai.default.tracker.size_h * EHITracker._scale

EHITracker._gap_scaled = tweak_data.ehi_cai.default.tracker.gap * EHITracker._scale
EHITracker._default_bg_size = tweak_data.ehi_cai.default.tracker.size_w * EHITracker._scale
EHITracker._default_bg_size_half = EHITracker._default_bg_size / 2
EHITracker._text_color = Color.white
EHITracker._init_create_text = true
if EHI:GetOption("show_icon_position") == EHI.Const.Trackers.IconStartPosition.Left then
    EHITracker._ICON_LEFT_SIDE_START = true
end

EHITracker.__default_panel_size = EHITracker._default_bg_size + EHITracker._icon_gap_size_scaled

EHITracker._anim_params = {
    IconCreated = 1,
    IconDeleted = 2,
    PanelSizeIncrease = 3,
    PanelSizeIncreaseHalf = 4,
    PanelSizeDecrease = 5,
    PanelSizeDecreaseHalf = 6
}
EHITracker._make_fine_text = BlackMarketGui.make_fine_text

function EHITracker:init(panel, params)
    self:pre_init(params)
    self._id = params.id
    self._icons = {}
    local n_of_icons = 0
    local tracker_icons = self._forced_icons or params.icons
    if type(tracker_icons) == "table" then
        n_of_icons = #tracker_icons
        if self._ICON_LEFT_SIDE_START and self._VERTICAL_ANIM_W_LEFT and n_of_icons > 1 and not self._HORIZONTAL_ALIGNMENT then
            self.__vertical_anim_w_left_diff = -(self._icon_gap_size_scaled * (n_of_icons - 1))
        end
    end
    self._panel = panel:panel({
        w = (64 + (self._icon_gap_size * n_of_icons)) * self._scale,
        h = self._icon_size_scaled,
        alpha = 0,
        visible = true
    })
    self._bg_box = CreateHUDBGBox(self._panel, {
        x = self._ICON_LEFT_SIDE_START and (self._icon_gap_size_scaled * n_of_icons) or 0,
        w = self._default_bg_size,
        h = self._icon_size_scaled
    })
    if self._init_create_text then
        self._text = self._bg_box:text({
            text = self:Format(),
            align = "center",
            vertical = "center",
            w = self._bg_box:w(),
            h = self._icon_size_scaled,
            font = tweak_data.menu.pd2_large_font,
            font_size = self._panel:h() * self._text_scale,
            color = self._text_color
        })
        self:FitTheText()
    end
    if n_of_icons > 0 then
        self:CreateIcons(tracker_icons, params.first_icon_pos)
    end
    self:OverridePanel()
    self._flash_times = params.flash_times or 3
    self._anim_flash = params.flash_bg ~= false
    self._remove_on_alarm = params.remove_on_alarm
    self._update_on_alarm = params.update_on_alarm
    self:post_init(params)
end

function EHITracker:pre_init(params)
end

function EHITracker:post_init(params)
end

function EHITracker:OverridePanel()
end

function EHITracker:Format()
    return ""
end

function EHITracker:SetMovement(anim_type, adjust_text_w)
    if anim_type == self._anim_params.IconCreated then
        self:_set_icons_x()
        if self._ICON_LEFT_SIDE_START and not self._VERTICAL_ANIM_W_LEFT then
            self._bg_box:set_x(self._bg_box:x() + self._icon_gap_size_scaled)
            if self._HORIZONTAL_RIGHT_TO_LEFT then
                self._panel:set_x(self._panel:x() - self._icon_gap_size_scaled)
            end
        end
        self:_change_tracker_width(self:GetTrackerSize(), true)
    elseif anim_type == self._anim_params.IconDeleted then
    elseif anim_type == self._anim_params.PanelSizeIncrease or anim_type == self._anim_params.PanelSizeIncreaseHalf then
        local size = anim_type == self._anim_params.PanelSizeIncrease and self._default_bg_size or self._default_bg_size_half
        self:SetBGSize(size, "add")
        self:_change_tracker_width()
        if self._VERTICAL_ANIM_W_LEFT or self._HORIZONTAL_RIGHT_TO_LEFT then
            self._panel:set_x(self._panel:x() - size)
        end
        if adjust_text_w then
            self._text:set_w(self._bg_box:w())
            self:FitTheText()
        end
    elseif anim_type == self._anim_params.PanelSizeDecrease or anim_type == self._anim_params.PanelSizeDecreaseHalf then
        local size = anim_type == self._anim_params.PanelSizeDecrease and self._default_bg_size or self._default_bg_size_half
        self:SetBGSize(size, "sub")
        self:_change_tracker_width()
        if self._VERTICAL_ANIM_W_LEFT or self._HORIZONTAL_RIGHT_TO_LEFT then
            self._panel:set_x(self._panel:x() + size)
        end
        if adjust_text_w then
            self._text:set_w(self._bg_box:w())
            self:FitTheText()
        end
    end
end

function EHITracker:AnimateMovement(anim_type)
    if anim_type == self._anim_params.IconCreated then
        self:_anim_icons_x(self._VERTICAL_ANIM_W_LEFT and 0 or self._icon_gap_size_scaled)
        if self._ICON_LEFT_SIDE_START and not self._VERTICAL_ANIM_W_LEFT then
            self:_animate_bg_left(self._bg_box:x() + self._icon_gap_size_scaled)
        end
        self:_change_tracker_width(self:GetTrackerSize(), true)
    elseif anim_type == self._anim_params.IconDeleted then
        self:_anim_icons_x(self._VERTICAL_ANIM_W_LEFT and self._icon_gap_size_scaled or 0)
        if self._ICON_LEFT_SIDE_START and not self._VERTICAL_ANIM_W_LEFT then
            self:_animate_bg_left(self._bg_box:x() - self._icon_gap_size_scaled)
        end
        self:_change_tracker_width(self:GetTrackerSize(), true)
        if self._ICON_LEFT_SIDE_START and not self._VERTICAL_ANIM_W_LEFT then
            return
        end
    elseif anim_type == self._anim_params.PanelSizeIncrease or anim_type == self._anim_params.PanelSizeIncreaseHalf then
        local size = anim_type == self._anim_params.PanelSizeIncrease and self._default_bg_size or self._default_bg_size_half
        self:SetBGSize(size, "add", true)
        local new_panel_w = self:GetTrackerSize()
        if not (self._VERTICAL_ANIM_W_LEFT and self._HORIZONTAL_RIGHT_TO_LEFT) then
            self:_anim_icons_x()
        end
        self:_animate_panel_w(new_panel_w)
        self:_change_tracker_width(new_panel_w)
    elseif anim_type == self._anim_params.PanelSizeDecrease or anim_type == self._anim_params.PanelSizeDecreaseHalf then
        local size = anim_type == self._anim_params.PanelSizeDecrease and self._default_bg_size or self._default_bg_size_half
        self:SetBGSize(size, "sub", true)
        local new_panel_w = self:GetTrackerSize()
        if not (self._VERTICAL_ANIM_W_LEFT and self._HORIZONTAL_RIGHT_TO_LEFT) then
            self:_anim_icons_x()
        end
        self:_animate_panel_w(new_panel_w)
        self:_change_tracker_width(new_panel_w)
    end
end

function EHITracker:AnimateOrSetMovement(anim_type, set_movement_condition)
    if set_movement_condition then
        self:SetMovement(anim_type)
    else
        self:AnimateMovement(anim_type)
    end
end

function EHITracker:PosAndSetVisible(x, y)
    if self.__vertical_anim_w_left_diff then
        x = x + self.__vertical_anim_w_left_diff
        if not self._hide_on_delete then
            self.__vertical_anim_w_left_diff = nil
        end
    end
    self._panel:set_position(x, y)
    self:SetPanelAlpha(1)
end

function EHITracker:SetPanelAlpha(alpha)
    if self._anim_visibility then
        self._panel:stop(self._anim_visibility)
    end
    self._anim_visibility = self._panel:animate(visibility, alpha)
end

function EHITracker:AnimateTop(target_y)
    if self._anim_move then
        self._panel:stop(self._anim_move)
    end
    self._anim_move = self._panel:animate(top, target_y)
end

function EHITracker:AnimateTopLeft(target_x, target_y, panel_width)
    if self._VERTICAL_ANIM_W_LEFT then
        local diff = panel_width - self.__default_panel_size
        if diff ~= 0 then
            target_x = target_x - diff
        end
    end
    if self._anim_move then
        self._panel:stop(self._anim_move)
    end
    self._anim_move = self._panel:animate(top_left, target_x, target_y)
end

function EHITracker:AnimateLeft(target_x)
    if self._anim_move then
        self._panel:stop(self._anim_move)
    end
    self._anim_move = self._panel:animate(left, target_x)
end

function EHITracker:_animate_panel_w(target_w)
    if self._anim_set_w then
        self._panel:stop(self._anim_set_w)
    end
    self._anim_set_w = self._panel:animate(panel_w, target_w)
end

function EHITracker:AnimateTextPositionLeft(target_x, text)
    text = text or self._text
    local key = text:key()
    self.__text_anims = self.__text_anims or {}
    if self.__text_anims[key] then
        text:stop(self.__text_anims[key])
    end
    self.__text_anims[key] = text:animate(left, target_x)
end

function EHITracker:AnimateTextPosition(target_x, target_w, text, fit_the_text_after_anim)
    text = text or self._text
    local key = text:key()
    self.__text_anims = self.__text_anims or {}
    if self.__text_anims[key] then
        text:stop(self.__text_anims[key])
    end
    self.__text_anims[key] = text:animate(text_move_x_w, target_x, target_w, fit_the_text_after_anim, self)
end

function EHITracker:_set_icon_x(previous_icon, icon)
    icon = icon or self._icons[1]
    if icon then
        local x = previous_icon and previous_icon:right() or (self._ICON_LEFT_SIDE_START and 0 or self._bg_box:w())
        local gap = previous_icon and self._gap_scaled or (self._ICON_LEFT_SIDE_START and 0 or self._gap_scaled)
        icon:set_x(x + gap)
    end
end

function EHITracker:_set_icons_x()
    local previous_icon
    for _, icon in ipairs(self._icons) do
        self:_set_icon_x(previous_icon, icon)
        previous_icon = icon
    end
end

function EHITracker:_anim_icons_x(x_offset)
    local x = (self._ICON_LEFT_SIDE_START and 0 or self._bg_box:w() + self._gap_scaled) + (x_offset or 0)
    self._icon_anims = self._icon_anims or {}
    for i, icon in ipairs(self._icons) do
        if self._icon_anims[i] then
            icon:stop(self._icon_anims[i])
        end
        local pos = i - 1
        self._icon_anims[i] = icon:animate(icon_x, x + (self._icon_gap_size_scaled * pos))
    end
end

function EHITracker:_animate_bg_left(target_x)
    if self._anim_bg_left then
        self._bg_box:stop(self._anim_bg_left)
    end
    self._anim_bg_left = self._bg_box:animate(left, target_x)
end

function EHITracker:CreateIcons(tracker_icons, first_icon_pos)
    local icon_pos = self._ICON_LEFT_SIDE_START and 0 or (self._bg_box:w() + self._gap_scaled)
    for i, v in ipairs(tracker_icons) do
        if type(v) == "string" then
            local texture, rect = GetIcon(v)
            self:CreateIcon(i, i, texture, rect, icon_pos)
        elseif type(v) == "table" then
            local texture, rect = GetIcon(v.icon or "default")
            self:CreateIcon(i, i, texture, rect, icon_pos, v.visible, v.color, v.alpha)
        end
        icon_pos = icon_pos + self._icon_gap_size_scaled
    end
end

function EHITracker:CreateIcon(i, i_pos, texture, texture_rect, x, visible, color, alpha, layer)
    self._icons[i] = self._panel:bitmap({
        texture = texture,
        texture_rect = texture_rect,
        color = color or Color.white,
        alpha = alpha or 1,
        layer = layer or 0,
        visible = visible ~= false,
        x = x,
        w = self._icon_size_scaled,
        h = self._icon_size_scaled
    })
end

function EHITracker:CreateText(params)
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
        visible = params.visible
    })
    if params.FitTheText then
        self:FitTheText(text, params.FitTheText_FontSize)
    end
    return text
end

if EHI:GetOption("tracker_alignment") <= EHI.Const.Trackers.Alignment.Vertical_BottomToTop then
    EHITracker._VERTICAL_ALIGNMENT = true
    EHITracker._VERTICAL_ANIM_W_LEFT = EHI:GetOption("tracker_vertical_w_anim") == EHI.Const.Trackers.Vertical.WidthAnim.RightToLeft
else
    EHITracker._HORIZONTAL_RIGHT_TO_LEFT = EHI:GetOption("tracker_alignment") == EHI.Const.Trackers.Alignment.Horizontal_RightToLeft
    EHITracker._HORIZONTAL_ALIGNMENT = true
end

function EHITracker:SetBGSize(w, type, dont_recalculate_panel_w, dont_move_icons)
    local original_w = self._bg_box:w()
    w = w or original_w
    if not type or type == "add" then
        self._bg_box:set_w(self._bg_box:w() + w)
    elseif type == "sub" then
        self._bg_box:set_w(self._bg_box:w() - w)
    else
        self._bg_box:set_w(w)
    end
    if not dont_recalculate_panel_w then
        self._panel:set_w(self:GetTrackerSize())
        if not dont_move_icons then
            self:_set_icons_x()
        end
    end
    if self._VERTICAL_ANIM_W_LEFT and self._panel:alpha() <= 0 then

        self.__vertical_anim_w_left_diff = (self.__vertical_anim_w_left_diff or 0) + original_w - self._bg_box:w()
    end
end

function EHITracker:update(dt)
end

function EHITracker:update_fade(dt)
    self._fade_time = self._fade_time - dt
    if self._fade_time <= 0 then
        self:delete()
    end
end

function EHITracker:FitTheText(text, font_size)
    text = text or self._text
    text:set_font_size(font_size or self._panel:h() * self._text_scale)
    local w = select(3, text:text_rect())
    if w > text:w() then
        text:set_font_size(text:font_size() * (text:w() / w) * self._text_scale)
    end
end

function EHITracker:SetAndFitTheText(text_string, text)
    text = text or self._text
    text:set_text(text_string or self:Format())
    self:FitTheText(text)
end

if bg_visibility then
    EHITracker._BG_START_COLOR = Color(1, 0, 0, 0)

    EHITracker._anim_bg_attention = function(bg, total_t, start_color)
        local color = Color.white
        local t = total_t or 3
        while t > 0 do
            t = t - coroutine.yield()
            local cv = math.abs(math.sin(t * 180 * 1))
            bg:set_color(Color(1, color.r * cv, color.g * cv, color.b * cv))
        end
        bg:set_color(start_color)
    end

    function EHITracker:AnimateBG(t)
        t = t or self._flash_times
        if self._anim_flash and t > 0 then
            local bg = self._bg_box:child("bg")
            bg:stop()
            bg:set_color(self._BG_START_COLOR)
            bg:animate(self._anim_bg_attention, t, self._BG_START_COLOR)
        end
    end
else

    function EHITracker:AnimateBG(t)
    end
end

function EHITracker:SetTextColor(color, text)
    text = text or self._text
    text:set_color(color or self._text_color)
end

function EHITracker:StopAndSetTextColor(color, text)
    text = text or self._text
    text:stop()
    self:SetTextColor(color, text)
end

function EHITracker:SetIcon(new_icon, icon)
    icon = icon or self._icons[1]
    if icon then
        local texture, texture_rect = GetIcon(new_icon)
        if texture_rect then
            icon:set_image(texture, unpack(texture_rect))
        else
            icon:set_image(texture)
        end
    end
end

function EHITracker:SetIconColor(color, icon)
    icon = icon or self._icons[1]
    if icon then
        icon:set_color(color)
    end
end

function EHITracker:_change_tracker_width(w, move_the_tracker)
    self._parent_class:_change_tracker_width(self._id, w or self:GetTrackerSize(), move_the_tracker)
end

function EHITracker:CleanupOnHide()
end

function EHITracker:StopPanelAnims()
    self._panel:stop()
end

function EHITracker:pre_destroy()
end

function EHITracker:delete()
    self:pre_destroy()
    if alive(self._panel) then
        for _, icon in ipairs(self._icons) do
            icon:stop()
        end
        self:StopPanelAnims()
        self._panel:animate(destroy, skip_anim, self)
    end
    self._parent_class:_destroy_tracker(self._id)
end

function EHITracker:Refresh()
end

function EHITracker:ForceDelete()
    self._hide_on_delete = nil
    self._refresh_on_delete = nil
    self:delete()
end

function EHITracker:PlayerSpawned()
end

function EHITracker:SwitchToLoudMode()
    if self._remove_on_alarm then
        self:ForceDelete()
    elseif self._update_on_alarm then
        self._update_on_alarm = nil
        self:OnAlarm()
    end
end

function EHITracker:OnAlarm()
end

function EHITracker:GetTrackerSize()
    local n = 0
    for _, icon in ipairs(self._icons) do
        if icon:visible() then
            n = n + 1
        end
    end
    return self._bg_box:w() + (n * self._icon_gap_size_scaled)
end

EHICodeTracker = class(EHITracker)
EHICodeTracker._needs_update = false
EHICodeTracker._forced_icons = { "code" }
function EHICodeTracker:post_init(params)
    if params.show_empty_digits then
        self._code_parts = { "-", "-", "-", "-" }
        self:SetCodeFromParts(true)
    end
end

function EHICodeTracker:Format(code)
    if code then
        return tostring(code)
    end
    return "?"
end

function EHICodeTracker:SetCode(code, from_init)
    self._text:set_text(self:Format(code))
    self:FitTheText(self._text)
    if not from_init then
        self:AnimateBG()
    end
end

function EHICodeTracker:SetCodeFromParts(from_init)
    local s = ""
    for _, c in ipairs(self._code_parts) do
        s = s .. c
    end
    self:SetCode(s, from_init)
end

function EHICodeTracker:SetCodePart(pos, code, n_of_code_parts)
    self._code_parts = self._code_parts or {}
    self._code_parts[pos] = code
    if pos == n_of_code_parts then
        self:SetCodeFromParts()
        self._code_parts = nil
    end
end

function EHICodeTracker:SetCodeDigitPart(pos, code, n_of_code_parts)
    if not self._code_parts then
        return
    end
    self._code_parts[pos] = code
    local all = pos == n_of_code_parts
    self:SetCodeFromParts(not all)
    if all then
        self._code_parts = nil
    end
end

function EHICodeTracker:SetSplitCodePart(type, pos, pos2)
    local first_pos, second_pos
    if type == "first" then
        first_pos, second_pos = 1, 2
    else
        first_pos, second_pos = 3, 4
    end
    if self._code_parts then
        self._code_parts[first_pos] = pos
        self._code_parts[second_pos] = pos2
    else
        local first_code = type == "first"
        self._code_parts = {
            first_code and pos or "-",
            first_code and pos2 or "-",
            first_code and "-" or pos,
            first_code and "-" or pos2
        }
    end
    self:SetCodeFromParts()
    self._parts = (self._parts or 0) + 1
    if self._parts == 2 then
        self._code_parts = nil
    end
end

EHIColoredCodesTracker = class(EHICodeTracker)
EHIColoredCodesTracker._init_create_text = false
function EHIColoredCodesTracker:OverridePanel()
    local third = self._bg_box:w() / 3
    self._colors = {}
    self._colors.red = self:CreateText({
        text = "?",
        w = third,
        color = Color.red
    })
    self._colors.green = self:CreateText({
        text = "?",
        w = third,
        color = Color.green,
        left = self._colors.red:right()
    })
    self._colors.blue = self:CreateText({
        text = "?",
        w = third,
        color = tweak_data.ehi_cai:ColorRedirect(Color.blue),
        left = self._colors.green:right()
    })
end

function EHIColoredCodesTracker:SetCode(color, code, from_init)
    local text = self._colors[color]
    text:set_text(self:Format(code))
    self:FitTheText(text)
    if not from_init then
        self:AnimateBG()
    end
end

EHICorrectCablesTracker = class(EHITracker)
EHICorrectCablesTracker._forced_icons = { "C_Classics_H_NoMercy_OrWasIt" }
EHICorrectCablesTracker._needs_update = false
EHICorrectCablesTracker._color_map =
{
    r = Color.red,
    g = Color.green,
    b = tweak_data.ehi_cai:ColorRedirect(Color.blue),
    y = Color.yellow
}

function EHICorrectCablesTracker:post_init(params)
    self._text:set_w(self._bg_box:w() / 2)
    self._text2 = self:CreateText({
        w = self._text:w(),
        text = "0.00",
        left = self._text:right(),
        FitTheText = true
    })
end

function EHICorrectCablesTracker:OnAlarm()
    if self._codes_hidden and self._codes_hidden > 0 then
        self._codes_hidden = nil
        local w = self._bg_box:w() / 2
        if self._text:visible() then
            self:AnimateTextPosition(0, w, self._text, true)
            self._text2:show()
        else
            self:AnimateTextPosition(w, w, self._text2, true)
            self._text:show()
        end
        self:AnimateBG()
    end
end

function EHICorrectCablesTracker:SetCode(color_text)
    local text = self._code_index == nil and self._text or self._text2
    text:set_text(managers.localization:text(string.format("ehi_cai_color_%s", color_text)))
    text:set_color(self._color_map[color_text])
    self:FitTheText(text)
    self._code_index = self._code_index or {}
    self._code_index[color_text] = text
end

function EHICorrectCablesTracker:RemoveCode(color_text)
    local text = self._code_index and self._code_index[color_text]
    if text then
        self._code_index[color_text] = nil
        local _, other_text = next(self._code_index)
        if other_text then
            text:parent():remove(text)
            self:AnimateTextPosition(0, self._bg_box:w(), other_text, true)
            self:AnimateBG()
        else
            self:delete()
        end
    end
end

function EHICorrectCablesTracker:HideCode(color_text)
    local text = self._code_index and self._code_index[color_text]
    if text then
        text:hide()
        self._codes_hidden = (self._codes_hidden or 0) + 1
        if self._codes_hidden == 2 then
            self:delete()
            return
        end
        local other_text = text == self._text and self._text2 or self._text
        self:AnimateTextPosition(0, self._bg_box:w(), other_text, true)
        self:AnimateBG()
    end
end

EHINameTracker = class(EHITracker)
EHINameTracker._needs_update = false
function EHINameTracker:pre_init(params)
    self._name = params.name
end

function EHINameTracker:post_init(params)
    if params.double_size then
        self:SetMovement(self._anim_params.PanelSizeIncrease, true)
    elseif params.half_size then
        self:SetMovement(self._anim_params.PanelSizeIncreaseHalf, true)
    end
end

function EHINameTracker:Format(name)
    return tostring(name or self._name)
end

function EHINameTracker:SetName(name)
    self:SetAndFitTheText(name)
end
