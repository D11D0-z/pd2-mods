local G = _G

local F = rawget(G, "BlackCatStartFix")

if not F then
	F = {}
	rawset(G, "BlackCatStartFix", F)
end

F.DEPENDENCIES = F.DEPENDENCIES or {
	chca = {
		[149625] = "seq_setup (keycard door 149634)",
		[150375] = "seq_setup (keycard door 150403)",
		[149640] = "enable_card_reader (door 149634)",
		[150390] = "enable_card_reader (door 150403)"
	}
}
F.executed = F.executed or {}
F.present = F.present or {}

local function wrap(element, id)
	rawset(element, "_bcst_wrapped", true)

	local on_executed = element.on_executed

	local function done(enabled, ...)
		if enabled then
			F.executed[id] = true
		end

		return ...
	end

	rawset(element, "on_executed", function(e, ...)
		return done((rawget(e, "_values") or {}).enabled, on_executed(e, ...))
	end)
end

for level, watch in pairs(F.DEPENDENCIES) do
	G.FixesMerge.level_patch(level, {
		name = "Black Cat Start Fix",
		ready = function(mm)
			for id in pairs(watch) do
				local element = mm:get_element_by_id(id)

				if element and rawget(element, "_bcst_wrapped") == nil then
					F.present[id] = true
					wrap(element, id)
				end
			end
		end
	})
end
