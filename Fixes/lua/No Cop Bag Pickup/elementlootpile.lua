local E = rawget(_G, "ElementLootPile")

if not E or not FixesMerge.once(E, "no_cop_bag_pickup") then
	return
end

function E:register_steal_SO()
end
