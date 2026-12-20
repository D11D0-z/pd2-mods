_G.XPNotifier = _G.XPNotifier or {}
XPNotifier._path = ModPath
XPNotifier._data_path = SavePath .. "xpnotifier.txt"

local function default_settings()
	return {
		show_total = true,
		show_base = false,
		debug_log = false,
		round_thousands = false
	}
end

XPNotifier.settings = XPNotifier.settings or default_settings()

function XPNotifier:ResetToDefaultValues()
	self.settings = default_settings()
end

function XPNotifier:Load()
	local file = io.open(self._data_path, "r")

	if not file then
		return
	end

	local content = file:read("*all")
	file:close()

	local ok, data = pcall(json.decode, content)

	if ok and type(data) == "table" then
		local defaults = default_settings()

		for k, v in pairs(data) do

			if defaults[k] ~= nil and type(v) == "boolean" then
				self.settings[k] = v
			end
		end
	end
end

function XPNotifier:Save()
	local file = io.open(self._data_path, "w+")

	if file then
		file:write(json.encode(self.settings))
		file:close()
	end
end
