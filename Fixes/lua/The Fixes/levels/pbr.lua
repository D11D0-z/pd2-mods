TheFixesPreventer = TheFixesPreventer or {}
if TheFixesPreventer.heist_pbr then
	return
end

if Network:is_client() then
    return
end

local function GetFinalID(id, instance_start_index)
    return id + 30000 + instance_start_index
end

local green_dozer = "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_2/ene_murkywater_bulldozer_2"
local black_dozer = "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_3/ene_murkywater_bulldozer_3"
local skull_dozer = "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_4/ene_murkywater_bulldozer_4"

local elem = managers.mission:get_element_by_id(GetFinalID(100044, 400))
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100066, 400))
if elem then
    elem._enemy_name = green_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100079, 400))
if elem then
    elem._enemy_name = skull_dozer
end

local sniper = "units/pd2_dlc_bph/characters/ene_murkywater_sniper/ene_murkywater_sniper"
elem = managers.mission:get_element_by_id(GetFinalID(100000, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(100011, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(100013, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(100014, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(100015, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(101466, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(101468, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(101469, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(101470, 10950))
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(GetFinalID(101471, 10950))
if elem then
    elem._enemy_name = sniper
end

for i = 100214, 100221, 1 do
    elem = managers.mission:get_element_by_id(GetFinalID(i, 10950))
    if elem then
        elem._enemy_name = sniper
    end
end

elem = managers.mission:get_element_by_id(GetFinalID(100244, 10950))
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100253, 10950))
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100256, 10950))
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100271, 10950))
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100273, 10950))
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100275, 10950))
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(GetFinalID(100277, 10950))
if elem then
    elem._enemy_name = black_dozer
end

elem = managers.mission:get_element_by_id(100605)
if elem then
    elem._enemy_name = sniper
end
elem = managers.mission:get_element_by_id(100606)
if elem then
    elem._enemy_name = sniper
end

for i = 101236, 101239, 1 do
    elem = managers.mission:get_element_by_id(i)
    if elem then
        elem._enemy_name = sniper
    end
end

local shield = "units/pd2_dlc_bph/characters/ene_murkywater_shield/ene_murkywater_shield"
elem = managers.mission:get_element_by_id(101122)
if elem then
    elem._enemy_name = shield
end
for i = 100400, 100403, 1 do
    elem = managers.mission:get_element_by_id(i)
    if elem then
        elem._enemy_name = shield
    end
end
elem = managers.mission:get_element_by_id(101498)
if elem then
    elem._enemy_name = shield
end
elem = managers.mission:get_element_by_id(101595)
if elem then
    elem._enemy_name = shield
end
elem = managers.mission:get_element_by_id(101596)
if elem then
    elem._enemy_name = shield
end
for i = 101601, 101606, 1 do
    elem = managers.mission:get_element_by_id(i)
    if elem then
        elem._enemy_name = shield
    end
end

elem = managers.mission:get_element_by_id(100371)
if elem then
    elem._enemy_name = green_dozer
end
elem = managers.mission:get_element_by_id(100372)
if elem then
    elem._enemy_name = black_dozer
end
elem = managers.mission:get_element_by_id(100373)
if elem then
    elem._enemy_name = skull_dozer
end
