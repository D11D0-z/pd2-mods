local G = _G

local LVS = rawget(_G, "LevelVariationSync")
if not LVS then
	LVS = { loading = true, seq = 0, var = 0, var_missing = 0 }
	rawset(_G, "LevelVariationSync", LVS)
end

core:module("CoreWorldDefinition")

if not G.FixesMerge.once(WorldDefinition, "lvs") then
	return
end

local orig_setup_variations = WorldDefinition._setup_variations

if type(orig_setup_variations) ~= "function" then
	G.log("[LevelVariationSync] WorldDefinition._setup_variations not found, level material variations left to vanilla")

	return
end

local IDS_MATERIAL_CONFIG = Idstring("material_config")

function WorldDefinition:_setup_variations(unit, data)
	local variation = data and data.material_variation

	if not LVS.loading or not variation or variation == "default" or Application:editor() then
		return orig_setup_variations(self, unit, data)
	end

	local ids = Idstring(variation)

	if not DB:has(IDS_MATERIAL_CONFIG, ids) then
		LVS.var_missing = LVS.var_missing + 1

		return orig_setup_variations(self, unit, data)
	end

	data.material_variation = nil
	orig_setup_variations(self, unit, data)
	data.material_variation = variation

	unit:unit_data().material = variation
	unit:set_material_config(ids, true)

	LVS.var = LVS.var + 1
end
