local CD = rawget(_G, "CarryData")

if not CD or not FixesMerge.once(CD, "no_cop_bag_pickup") then
	return
end

function CD:_chk_register_steal_SO()
end

function CD:clbk_register_steal_SO()
	self._register_steal_SO_clbk_id = nil
end
