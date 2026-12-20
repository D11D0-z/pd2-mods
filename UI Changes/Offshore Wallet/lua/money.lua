if not _G.OffshoreWallet then
	local W = {}
	_G.OffshoreWallet = W

	local SUFFIXES = { "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

	function W.compact(value)
		value = math.floor(tonumber(value) or 0)

		if value < 1000000000 then
			return nil
		end

		local scaled = value / 1000000000
		local index = 1

		while scaled >= 1000 and index < #SUFFIXES do
			scaled = scaled / 1000
			index = index + 1
		end

		local text = string.format("%.2f", math.floor(scaled * 100) / 100)

		text = text:gsub("0+$", ""):gsub("%.$", "")

		return text .. SUFFIXES[index]
	end
end

local W = _G.OffshoreWallet

if W.money_hooked or not rawget(_G, "MoneyManager") then
	return
end

W.money_hooked = true

local total_string_no_currency_original = MoneyManager.total_string_no_currency

function MoneyManager:total_string_no_currency(...)
	return W.compact(self:total()) or total_string_no_currency_original(self, ...)
end
