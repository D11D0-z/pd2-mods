if not _G.InfamyTimer then
	dofile(ModPath .. "lua/core.lua")
end

local T = _G.InfamyTimer

ModKit.on_heist_end("InfamyTimer", function(_, ending)
	if ending.success and not ending.safehouse then
		T.on_heist_won()
	end
end)
