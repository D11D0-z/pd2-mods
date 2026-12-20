TheFixesPreventer = TheFixesPreventer or {}
if TheFixesPreventer.heist_roberts_softlock or Network:is_client() then
	return
end

local cage_none = managers.mission:get_element_by_id(104214)
if not cage_none then
    log("[TheFixes] 'cage_none' element not found, fix won't be applied!")
    return
end

cage_none._values.on_executed = { 104209, 103445 }
