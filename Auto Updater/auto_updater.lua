if rawget(_G, "AutoUpdaterLoaded") or not rawget(_G, "BLTDownloadManager") then
	return
end

AutoUpdaterLoaded = true

local PREFIX = "https://github.com/D11D0-z/pd2-mods/releases/download/updates/"
local add_pending_download = BLTDownloadManager.add_pending_download

function BLTDownloadManager:add_pending_download(update, ...)
	local meta = update.provider and update.provider.meta

	if type(meta) ~= "string" or meta:sub(1, #PREFIX) ~= PREFIX then
		return add_pending_download(self, update, ...)
	end

	if file.DirectoryExists("mods/.git") then
		return false
	end

	local added = add_pending_download(self, update, ...)

	if added then
		self:start_download(update)
	end

	return added
end
