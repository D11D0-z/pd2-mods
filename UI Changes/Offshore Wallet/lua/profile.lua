if not _G.OffshoreWallet then
	dofile(ModPath .. "lua/money.lua")
end

local W = _G.OffshoreWallet

if W.profile_hooked or not rawget(_G, "PlayerProfileGuiObject") then
	return
end

W.profile_hooked = true

local function install()
	if W.profile_installed or not rawget(_G, "ExperienceManager") or not rawget(_G, "MoneyManager") then
		return
	end

	W.profile_installed = true

	local cash_string_original = ExperienceManager.cash_string

	function ExperienceManager:cash_string(cash, cash_sign, ...)
		if W.profile_active and type(cash) == "number" and cash >= 1000000000 then
			local sign = type(cash_sign) == "string" and cash_sign or self._cash_sign

			return sign .. W.compact(cash)
		end

		return cash_string_original(self, cash, cash_sign, ...)
	end

	local total_string_original = MoneyManager.total_string

	function MoneyManager:total_string(...)
		local total = math.round(self:total())

		if W.profile_active and total >= 1000000000 then
			return self._cash_sign .. W.compact(total)
		end

		return total_string_original(self, ...)
	end
end

local ICONS = {
	{ id = "cash", texture = "guis/textures/offshore_wallet/cash_symbol" },
	{ id = "offshore", texture = "guis/textures/offshore_wallet/offshore_symbol" },
	{ id = "coins", texture = "guis/textures/offshore_wallet/coins_symbol" }
}

local function ends_with(text, value)
	return #value > 0 and text:sub(-#value) == value
end

local function replace_labels(self)
	local panel = self._panel

	if not alive(panel) then
		return
	end

	local values = {
		cash = managers.money:total_string(),
		offshore = managers.experience:cash_string(managers.money:offshore()),
		coins = managers.experience:cash_string(math.floor(managers.custom_safehouse:coins()), "")
	}

	local texts = {}

	for _, child in ipairs(panel:children()) do
		if child.text and child.set_text and child:visible() and child:text():find(":", 1, true) then
			texts[#texts + 1] = child
		end
	end

	table.sort(texts, function(a, b)
		return a:top() < b:top()
	end)

	local used = {}
	local rows = {}

	for _, text in ipairs(texts) do
		for _, icon in ipairs(ICONS) do
			local value = values[icon.id]

			if not used[icon.id] and ends_with(text:text(), value) then
				used[icon.id] = true

				local left, center_y = text:left(), text:center_y()
				local size = math.round(text:h() * 0.8)

				text:set_text(value)

				local _, _, w, h = text:text_rect()

				text:set_size(w, h)

				local bitmap = panel:bitmap({
					texture = icon.texture,
					w = size,
					h = size,
					layer = text:layer()
				})

				bitmap:set_left(left)
				bitmap:set_center_y(center_y)
				text:set_left(math.round(bitmap:right() + 4))
				text:set_center_y(center_y)
				text:set_position(math.round(text:x()), math.round(text:y()))
				bitmap:set_position(math.round(bitmap:x()), math.round(bitmap:y()))

				rows[icon.id] = { text = text, bitmap = bitmap }

				break
			end
		end
	end

	local cash, offshore = rows.cash, rows.offshore

	if cash and offshore then
		local cash_y, offshore_y = cash.text:y(), offshore.text:y()
		local cash_icon_y, offshore_icon_y = cash.bitmap:y(), offshore.bitmap:y()

		cash.text:set_y(offshore_y)
		cash.bitmap:set_y(offshore_icon_y)
		offshore.text:set_y(cash_y)
		offshore.bitmap:set_y(cash_icon_y)
	end
end

local init_original = PlayerProfileGuiObject.init

function PlayerProfileGuiObject:init(...)
	install()

	W.profile_active = true

	local ok, err = pcall(init_original, self, ...)

	if ok then
		local done, message = coroutine.resume(coroutine.create(replace_labels), self)

		if not done and log then
			log("[OffshoreWallet] profile icons: " .. tostring(message))
		end
	end

	W.profile_active = false

	if not ok then
		error(err or "PlayerProfileGuiObject:init failed", 0)
	end
end
