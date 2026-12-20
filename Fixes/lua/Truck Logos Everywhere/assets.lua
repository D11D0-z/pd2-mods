if _G.TruckLogosAssets then
	return
end

_G.TruckLogosAssets = true

local dir = ModPath
local D = "units/payday2/vehicles/str_vehicle_truck_boxvan_anim_eday/"
local FILES = {}

for _, c in ipairs({ "mat_white", "mat_red", "mat_green", "mat_blue", "mat_yellow",
	"str_vehicle_truck_boxvan_anim_eday", "str_vehicle_truck_boxvan_anim_eday_blue",
	"str_vehicle_truck_boxvan_anim_eday_green", "str_vehicle_truck_boxvan_anim_eday_red",
	"str_vehicle_truck_boxvan_anim_eday_yellow" }) do
	FILES[#FILES + 1] = { D .. c, "material_config" }
end

for _, l in ipairs({ "logo_1_avalon", "logo_2_kranich", "logo_3_omni", "logo_4_hefty" }) do
	FILES[#FILES + 1] = { D .. "str_vehicle_truck_" .. l .. "_df", "texture" }
end

local created, failed = 0, 0

for _, f in ipairs(FILES) do
	local path, ext = f[1], f[2]
	local source = dir .. "assets/" .. path .. "." .. ext

	local ok = io.file_is_readable(source) and pcall(function()
		if blt and blt.ignoretweak then
			blt.ignoretweak(Idstring(path), Idstring(ext))
		end

		BLT.AssetManager:CreateEntry(Idstring(path), Idstring(ext), source)
	end)

	created = created + (ok and 1 or 0)
	failed = failed + (ok and 0 or 1)
end

log(string.format("[TruckLogos] truck files replaced: %d (failed: %d)", created, failed))
