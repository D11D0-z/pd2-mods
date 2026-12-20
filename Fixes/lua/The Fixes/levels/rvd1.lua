TheFixesPreventer = TheFixesPreventer or {}
if TheFixesPreventer.heist_reservoir1_softlock then
	return
end

if Network:is_client() then
	return
end

local elem = managers.mission:get_element_by_id(100507)
if elem then
	if elem._values.elements and elem._values.elements[3] and elem._values.elements[3] == 101126 then
        table.remove(elem._values.elements, 3)
    end
end
