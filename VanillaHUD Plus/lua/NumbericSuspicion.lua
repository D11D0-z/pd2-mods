local H = VHUDPlus.settings.HUDSuspicion
if not H.ENABLED or VoidUI and VoidUI.options.enable_suspicion then
	return
end

local CALM, ALERT = Color(0, 0.71, 1), Color(0.99, 0.08, 0)
local labels, colors = {}, {}

local function percent_style(pct)
	local text = labels[pct]
	if not text then
		text = pct .. "%"
		labels[pct] = text
		colors[pct] = math.lerp(CALM, ALERT, pct / 100)
	end
	return text, colors[pct]
end

local init = HUDSuspicion.init
function HUDSuspicion:init(...)
	init(self, ...)
	self._scale = 1
	local panel = self._suspicion_panel
	self._suspicion_text_panel = panel:panel({ name = "suspicion_text_panel", w = panel:w(), h = panel:h(), layer = 1 })
	self._suspicion_text = OutlinedText:new(self._suspicion_text_panel, {
		name = "suspicion_text",
		text = "",
		valign = "center",
		align = "center",
		layer = 2,
		color = Color.white,
		font = tweak_data.menu.pd2_large_font,
		font_size = 28,
		h = 64,
	})
	self._suspicion_text:set_y(math.round(self._suspicion_text_panel:h() / 4))
end

function HUDSuspicion:_is_detected()
	local detected = self._suspicion_panel and self._suspicion_panel:child("suspicion_detected")
	return self._discovered or self._suspicion_value and self._suspicion_value >= 1 or detected and detected:visible() and detected:alpha() > 0
end

function HUDSuspicion:set_detection(text_item, detection)
	local text, color = percent_style(math.floor(math.clamp(detection, 0, 1) * 100))
	text_item:set_color(color)
	text_item:set_text(text)
end

function HUDSuspicion:_animate_text(panel, text_item)
	while true do
		self:set_detection(text_item, self:_is_detected() and 1 or self._suspicion_value or 0)
		coroutine.yield()
	end
end

local STEALTH_PARTS = { "hud_stealthmeter_bg", "hud_stealth_eye", "hud_stealth_exclam" }

local animate_eye = HUDSuspicion.animate_eye
function HUDSuspicion:animate_eye(...)
	local was_animating = self._eye_animation and true or false
	animate_eye(self, ...)
	if was_animating or not self._eye_animation or H.CUSTOM_HUDS_SUPPORT then
		return
	end
	self:rescale()
	local bars = H.SHOW_BARS
	self._suspicion_panel:child("suspicion_left"):set_visible(bars)
	self._suspicion_panel:child("suspicion_right"):set_visible(bars)
	for _, name in ipairs(STEALTH_PARTS) do
		self._misc_panel:child(name):set_visible(bars)
	end
	if H.SHOW_PERCENTAGE and not self._text_animation then
		self._suspicion_text:set_outlines_visible(H.SHOW_PERCENTAGE_OUTLINE)
		self._text_animation = self._suspicion_text_panel:animate(callback(self, self, "_animate_text"), self._suspicion_text)
	end
end

local hide = HUDSuspicion.hide
function HUDSuspicion:hide(...)
	if self._text_animation then
		self._suspicion_text_panel:stop()
		self._text_animation = nil
	end
	if self._suspicion_panel then
		self._suspicion_panel:set_visible(false)
	end
	return hide(self, ...)
end

function HUDSuspicion:rescale()
	local scale = H.SCALE
	if self._scale == scale then
		return
	end
	local factor = scale / self._scale
	local function resize(item)
		item:set_size(item:w() * factor, item:h() * factor)
		return item
	end
	local left = resize(self._suspicion_panel:child("suspicion_left"))
	local right = resize(self._suspicion_panel:child("suspicion_right"))
	local bg = resize(self._misc_panel:child("hud_stealthmeter_bg"))
	local eye = resize(self._misc_panel:child("hud_stealth_eye"))
	local exclam = resize(self._misc_panel:child("hud_stealth_exclam"))
	local detected = self._suspicion_panel:child("suspicion_detected")
	detected:set_font_size(detected:font_size() * factor)
	self._suspicion_text:set_font_size(self._suspicion_text:font_size() * factor)
	left:set_center(self._suspicion_panel:w() / 2, self._suspicion_panel:h() / 2)
	right:set_center(left:center())
	bg:set_center(left:center())
	eye:set_center(left:center_x(), left:bottom() - 4)
	exclam:set_center(left:center_x(), left:top() - 4)
	self._suspicion_text:set_y(left:top() + (left:center_y() - left:top()) / 2 - self._suspicion_text:font_size() / 2)
	self._scale = scale
end
