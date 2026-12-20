local LVS = rawget(_G, "LevelVariationSync")
if not LVS then
	LVS = { loading = true, seq = 0, var = 0, var_missing = 0 }
	rawset(_G, "LevelVariationSync", LVS)
end

if not FixesMerge.once(DynamicResourceManager, "lvs") then
	return
end

local orig_change_material_config = DynamicResourceManager.change_material_config

if type(orig_change_material_config) ~= "function" then
	log("[LevelVariationSync] DynamicResourceManager.change_material_config not found, sequence material swaps left to vanilla")

	return
end

function DynamicResourceManager:change_material_config(name, unit, synchronous, ...)
	if not synchronous and LVS.loading then
		LVS.seq = LVS.seq + 1
		synchronous = true
	end

	return orig_change_material_config(self, name, unit, synchronous, ...)
end
