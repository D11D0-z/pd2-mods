if _G.ChainlinkFenceFixAssets then
	return
end

_G.ChainlinkFenceFixAssets = true

local dir = ModPath
local file = io.open(dir .. "textures.lua", "r")

if not file then
	log("[ChainlinkFenceFix] textures.lua missing")
	return
end

local chunk = loadstring(file:read("*all"), "Chainlink Fence Fix textures.lua")
file:close()

local ok, list = pcall(chunk or function() end)

if not ok or type(list) ~= "table" then
	log("[ChainlinkFenceFix] textures.lua unreadable")
	return
end

local ids_texture = Idstring("texture")
local created, failed = 0, 0

for _, path in ipairs(list) do
	local source = dir .. "assets/" .. path .. ".texture"

	local done = io.file_is_readable(source) and pcall(function()
		if blt and blt.ignoretweak then
			blt.ignoretweak(Idstring(path), ids_texture)
		end

		BLT.AssetManager:CreateEntry(Idstring(path), ids_texture, source)
	end)

	created = created + (done and 1 or 0)
	failed = failed + (done and 0 or 1)
end

log(string.format("[ChainlinkFenceFix] fence textures replaced: %d (failed: %d)", created, failed))
