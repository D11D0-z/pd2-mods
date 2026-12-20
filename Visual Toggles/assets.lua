dofile(ModPath .. "core.lua")

local VT = VisualToggles

if VT.assets_done or not (BLT and BLT.AssetManager) then
	return
end

VT.assets_done = true

local dir = VT.path

local function load_list(name)
	local file = io.open(dir .. name, "r")

	if not file then
		return {}
	end

	local chunk = loadstring(file:read("*all"), "Visual Toggles " .. name)
	file:close()

	local ok, list = VT.call(chunk or function() end)

	return ok and type(list) == "table" and list or {}
end

local function register(path, ext)
	local source = dir .. "assets/" .. path .. "." .. ext

	if not (io.file_is_readable and io.file_is_readable(source)) then
		return false
	end

	return VT.call(function()
		local ids_ext = Idstring(ext)

		if blt and blt.ignoretweak then
			blt.ignoretweak(Idstring(path), ids_ext)
		end

		BLT.AssetManager:CreateEntry(Idstring(path), ids_ext, source)
	end)
end

local function register_all(list_name, ext)
	local done, failed = 0, 0

	for _, item in ipairs(load_list(list_name)) do
		local ok

		if type(item) == "table" then
			ok = register(item[1], item[2])
		else
			ok = register(item, ext)
		end

		if ok then
			done = done + 1
		else
			failed = failed + 1
		end
	end

	return done, failed
end

if VT.settings.lights then
	VT.log(string.format("lamp halo textures replaced: %d (failed: %d)", register_all("textures_lights.lua", "texture")))
end

if VT.settings.reflections then
	local cubes, cubes_failed = register_all("textures_reflections.lua", "texture")
	local kept, kept_failed = register_all("keep.lua")
	local plain, plain_failed = register_all("nocube.lua", "material_config")

	VT.log(string.format("reflection cubemaps replaced: %d (failed: %d); loot reflections kept: %d (failed: %d); non-reflective materials: %d (failed: %d)", cubes, cubes_failed, kept, kept_failed, plain, plain_failed))
end
