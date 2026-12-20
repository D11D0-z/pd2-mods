if _G.ncUtils and ncUtils.devmode then
	return
end

local version = 4

if _G.ncUtils and ncUtils.version and ncUtils.version >= version then
	return
end

_G.ncUtils = {
	version = version,
	path = ModPath .. "ncUtils/",
}

dofile(ncUtils.path .. "string.lua")
dofile(ncUtils.path .. "calc.lua")
dofile(ncUtils.path .. "file_io.lua")
dofile(ncUtils.path .. "settings.lua")
dofile(ncUtils.path .. "menu.lua")
dofile(ncUtils.path .. "localization.lua")
dofile(ncUtils.path .. "bootstrap.lua")
dofile(ncUtils.path .. "compatibility.lua")
