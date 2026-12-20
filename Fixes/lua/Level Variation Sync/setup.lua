local LVS = rawget(_G, "LevelVariationSync")
if not LVS then
	LVS = { loading = true, seq = 0, var = 0, var_missing = 0 }
	rawset(_G, "LevelVariationSync", LVS)
end

if not FixesMerge.once(Setup, "lvs") then
	return
end

local orig_init_finalize = Setup.init_finalize

if type(orig_init_finalize) ~= "function" then
	log("[LevelVariationSync] Setup.init_finalize not found, swaps stay synchronous for this session")

	return
end

function Setup:init_finalize(...)
	if LVS.loading then
		LVS.loading = false

		if managers.worlddefinition then
			log(string.format("[LevelVariationSync] level loaded: %d sequence material swap(s) and %d level material variation(s) done synchronously%s",
				LVS.seq, LVS.var,
				LVS.var_missing > 0 and string.format(", %d variation(s) not in the asset database left to vanilla", LVS.var_missing) or ""))
		end
	end

	return orig_init_finalize(self, ...)
end
