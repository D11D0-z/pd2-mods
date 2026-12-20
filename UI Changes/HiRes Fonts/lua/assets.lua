if _G.HiResFonts then
	return
end

local H = {}

_G.HiResFonts = H

local FOLDERS = { "fonts", "core/fonts" }
local texture = Idstring("texture")
local created, failed = 0, 0

for _, folder in ipairs(FOLDERS) do
	local files = file.GetFiles(ModPath .. "assets/" .. folder .. "/")

	for _, name in pairs(files or {}) do
		local base = name:match("^(.+)%.texture$")

		if base then
			local path = folder .. "/" .. base
			local ok = pcall(function()
				if blt and blt.ignoretweak then
					blt.ignoretweak(Idstring(path), texture)
				end

				BLT.AssetManager:CreateEntry(Idstring(path), texture, ModPath .. "assets/" .. path .. ".texture")
			end)

			created = created + (ok and 1 or 0)
			failed = failed + (ok and 0 or 1)
		end
	end
end

H.created, H.failed = created, failed

log(string.format("[HiResFonts] font textures replaced: %d (failed: %d)", created, failed))
