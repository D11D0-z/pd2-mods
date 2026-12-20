if not _G.OffshoreWallet then
	dofile(ModPath .. "lua/money.lua")
end

local W = _G.OffshoreWallet
local GAP = 10
local ICON_TEXTURE = "guis/textures/offshore_wallet/offshore_symbol"
local COINS_TEXTURE = "guis/textures/offshore_wallet/coins_symbol"
local TEXTURE_FILE = ModPath .. "assets/" .. ICON_TEXTURE .. ".texture"
local COINS_FILE = ModPath .. "assets/" .. COINS_TEXTURE .. ".texture"
local CASH_TEXTURE = "guis/textures/offshore_wallet/cash_symbol"
local CASH_FILE = ModPath .. "assets/" .. CASH_TEXTURE .. ".texture"
local LEVEL_TEXTURE = "guis/textures/offshore_wallet/level_symbol"
local LEVEL_FILE = ModPath .. "assets/" .. LEVEL_TEXTURE .. ".texture"

if DB and DB.create_entry and not DB:has(Idstring("texture"), Idstring(ICON_TEXTURE)) then
	DB:create_entry(Idstring("texture"), Idstring(ICON_TEXTURE), TEXTURE_FILE)
	DB:create_entry(Idstring("texture"), Idstring(COINS_TEXTURE), COINS_FILE)
	DB:create_entry(Idstring("texture"), Idstring(CASH_TEXTURE), CASH_FILE)
end

if DB and DB.create_entry and not DB:has(Idstring("texture"), Idstring(LEVEL_TEXTURE)) then
	DB:create_entry(Idstring("texture"), Idstring(LEVEL_TEXTURE), LEVEL_FILE)
end

local function offshore_string()
	local value = math.round(managers.money:offshore())

	return W.compact(value) or managers.experience:cash_string(value, "")
end

local NAVY = Color(1, 0.02, 0.035, 0.07)
local BLUE = Color(1, 0.06, 0.36, 0.82)
local WHITE = Color(1, 1, 1, 1)
local SLANT = 0.2
local BORDER, PAD_X, PAD_Y, ITEM_GAP = 6, 18, 8, 12
local AA_STEPS, AA_WIDTH, AA_ALPHA = 6, 2.2, 0.3
local BASE_SHAPES = { "ow_card_outline", "ow_card_stripe", "ow_card_fill" }
local SHAPES = {}
local HI_FONT = Idstring(tweak_data.menu.pd2_large_font)
local TEXT_MARGIN = 3

for _, name in ipairs(BASE_SHAPES) do
	SHAPES[#SHAPES + 1] = name

	for k = 1, AA_STEPS do
		SHAPES[#SHAPES + 1] = name .. "_aa" .. k
	end
end

local function pixel()
	local res = RenderSettings and RenderSettings.resolution

	return res and res.x > 0 and managers.gui_data:full_scaled_size().w / res.x or 0.5
end

local function para(panel, name, x, y, w, h, color)
	local s = SLANT * h
	local px = pixel() * AA_WIDTH

	for k = AA_STEPS, 0, -1 do
		local d = k * px / AA_STEPS

		panel:polygon({
			name = k == 0 and name or (name .. "_aa" .. k),
			x = x,
			y = y,
			w = w + s,
			h = h,
			layer = -1,
			color = color,
			alpha = k == 0 and 1 or AA_ALPHA,
			triangles = {
				Vector3(-d, h, 0), Vector3(w + d, h, 0), Vector3(w + s + d, 0, 0),
				Vector3(-d, h, 0), Vector3(w + s + d, 0, 0), Vector3(s - d, 0, 0)
			}
		})
	end
end

local function set_shapes_visible(panel, visible)
	for _, name in ipairs(SHAPES) do
		local shape = panel:child(name)

		if shape then
			shape:set_visible(visible)
		end
	end
end

local function restyle(panel)
	for _, name in ipairs(SHAPES) do
		local old = panel:child(name)

		if old then
			panel:remove(old)
		end
	end

	panel:child("bg_blur"):set_visible(false)

	for _, child in ipairs(panel:children()) do
		if child.text and child:visible() then
			local size = child:font_size()

			child:set_font(HI_FONT)
			child:set_font_size(size)
			child:set_align("center")

			local _, _, tw = child:text_rect()
			local cx = child:center_x()

			child:set_w(math.ceil(tw) + TEXT_MARGIN * 2)
			child:set_center_x(cx)
		end
	end

	local items = {}
	local l, t, r, b = math.huge, math.huge, -math.huge, -math.huge

	for _, child in ipairs(panel:children()) do
		if child:visible() and child:name() ~= "bg_blur" then
			items[#items + 1] = child
			l, t, r, b = math.min(l, child:left()), math.min(t, child:top()), math.max(r, child:right()), math.max(b, child:bottom())
		end
	end

	if #items == 0 then
		return
	end

	table.sort(items, function(a, c)
		return a:left() < c:left()
	end)

	local shift = BORDER + PAD_X - l
	local groups = 0

	for _, child in ipairs(items) do
		if not child.text then
			groups = groups + 1
		end

		child:move(shift + math.max(groups - 1, 0) * ITEM_GAP, 0)
		child:set_color(child.text and NAVY or BLUE)
	end

	local w = BORDER + PAD_X * 2 + (r - l) + math.max(groups - 1, 0) * ITEM_GAP
	local y, h = t - PAD_Y, b - t + PAD_Y * 2

	para(panel, BASE_SHAPES[1], -3, y - 3, w + 6, h + 6, NAVY)
	para(panel, BASE_SHAPES[2], 0, y, BORDER, h, BLUE)
	para(panel, BASE_SHAPES[3], BORDER, y, w - BORDER, h, WHITE)
end

local function layout()
	local panel = Global.wallet_panel

	if not alive(panel) then
		return
	end

	local money_text = panel:child("wallet_money_text")
	local money_icon = panel:child("wallet_money_icon")
	local icon = panel:child("wallet_offshore_icon")
	local coins_icon = panel:child("wallet_coins_icon")

	money_icon:set_image(CASH_TEXTURE)
	panel:child("wallet_level_icon"):set_image(LEVEL_TEXTURE)

	if coins_icon then
		coins_icon:set_image(COINS_TEXTURE)
	end
	local text = panel:child("wallet_offshore_text")

	if not icon then
		icon = panel:bitmap({
			name = "wallet_offshore_icon",
			texture = ICON_TEXTURE
		})
	end

	if not text then
		text = panel:text({
			name = "wallet_offshore_text",
			text = "",
			font_size = tweak_data.menu.pd2_small_font_size,
			font = tweak_data.menu.pd2_small_font,
			color = tweak_data.screen_colors.text
		})
	end

	text:set_text(offshore_string())

	local _, _, w, h = text:text_rect()

	text:set_size(w, h)
	icon:set_size(money_icon:size())

	local dx = icon:w() + 2 + math.ceil(w) + GAP

	for _, child in ipairs(panel:children()) do
		if child ~= text and child ~= icon and child:name() ~= "bg_blur" then
			child:move(dx, 0)
		end
	end

	icon:set_leftbottom(2, panel:h() - 2)
	text:set_left(icon:right() + 2)
	text:set_center_y(icon:center_y())
	text:set_y(math.round(text:y()))

	local visible = money_text:visible()

	icon:set_visible(visible)
	text:set_visible(visible)

	restyle(panel)
	WalletGuiObject.refresh_blur()
end

Hooks:PostHook(WalletGuiObject, "refresh", "OffshoreWallet_refresh", function()
	local ok, err = pcall(layout)

	if not ok and log then
		log("[OffshoreWallet] " .. tostring(err))
	end
end)

Hooks:PostHook(WalletGuiObject, "hide_wallet", "OffshoreWallet_hide", function()
	local panel = alive(Global.wallet_panel) and Global.wallet_panel

	if not panel then
		return
	end

	set_shapes_visible(panel, false)

	for _, name in ipairs({ "wallet_offshore_icon", "wallet_offshore_text" }) do
		local child = panel:child(name)

		if child then
			child:set_visible(false)
		end
	end
end)
