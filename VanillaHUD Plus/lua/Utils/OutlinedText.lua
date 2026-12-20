OutlinedText = OutlinedText or class()

local OFFSETS = { -1, -1, 1, -1, -1, 1, 1, 1 }
local OUTLINE_COLOR = Color.black:with_alpha(0.5)

function OutlinedText:init(panel, params)
	self._parent = panel
	self._show_outlines = true
	self._text = panel:text(params)
	self._bgs = {}
	local bg_params = clone(params)
	bg_params.color = OUTLINE_COLOR
	bg_params.layer = self._text:layer() - 1
	for i = 1, 4 do
		bg_params.name = "bg_" .. i
		self._bgs[i] = panel:text(bg_params)
	end
	self:_place()
	self:_refresh_visibility()
end

function OutlinedText:_place()
	local x, y = self._text:x(), self._text:y()
	for i = 1, 4 do
		self._bgs[i]:set_position(x + OFFSETS[i * 2 - 1], y + OFFSETS[i * 2])
	end
end

function OutlinedText:_refresh_visibility()
	local visible = self._show_outlines and self._text:visible()
	for i = 1, 4 do
		self._bgs[i]:set_visible(visible)
	end
end

function OutlinedText:_all(method, value)
	self._text[method](self._text, value)
	for i = 1, 4 do
		local bg = self._bgs[i]
		bg[method](bg, value)
	end
end

function OutlinedText:set_outlines_visible(status)
	status = status and true or false
	if self._show_outlines ~= status then
		self._show_outlines = status
		self:_refresh_visibility()
	end
end

function OutlinedText:set_outlines_color(color)
	if color then
		color = color:with_alpha(0.5)
		for i = 1, 4 do
			self._bgs[i]:set_color(color)
		end
	end
end

function OutlinedText:remove()
	self._parent:remove(self._text)
	for i = 1, 4 do
		self._parent:remove(self._bgs[i])
	end
end

function OutlinedText:x() return self._text:x() end
function OutlinedText:y() return self._text:y() end
function OutlinedText:w() return self._text:w() end
function OutlinedText:h() return self._text:h() end
function OutlinedText:text() return self._text:text() end
function OutlinedText:font_size() return self._text:font_size() end
function OutlinedText:visible() return self._text:visible() end
function OutlinedText:color() return self._text:color() end
function OutlinedText:alpha() return self._text:alpha() end

function OutlinedText:set_x(x)
	if self._text:x() ~= x then
		self._text:set_x(x)
		self:_place()
	end
end

function OutlinedText:set_y(y)
	if self._text:y() ~= y then
		self._text:set_y(y)
		self:_place()
	end
end

function OutlinedText:set_center(x, y)
	self._text:set_center(x, y)
	self:_place()
end

function OutlinedText:set_text(text)
	if self._last_text ~= text then
		self._last_text = text
		self:_all("set_text", text)
	end
end

function OutlinedText:set_font_size(size)
	if self._text:font_size() ~= size then
		self:_all("set_font_size", size)
	end
end

function OutlinedText:set_alpha(alpha)
	if self._text:alpha() ~= alpha then
		self:_all("set_alpha", alpha)
	end
end

function OutlinedText:set_color(color)
	if self._last_color ~= color then
		self._last_color = color
		self._text:set_color(color)
	end
end

function OutlinedText:set_visible(visible)
	visible = visible and true or false
	if self._text:visible() ~= visible then
		self._text:set_visible(visible)
		self:_refresh_visibility()
	end
end

function OutlinedText:show()
	self:set_visible(true)
end

function OutlinedText:hide()
	self:set_visible(false)
end
