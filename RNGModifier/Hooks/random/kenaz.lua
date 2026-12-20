local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100760] = "_gambler",
	[100874] = "_spiked_colour",
	[100409] = "_skylight",
	[100661] = "_boss",
	[100143] = "_stairs",
	[101140] = "_vomit_spot",
	[100055] = "_gear_location",
	[100129] = "_hotel_room",
	[100808] = "_bottle_location",
	[101018] = "random_weak_floor",
	[100332] = { flag = "_easy_code", rand = 2 },
	[100328] = { flag = "_easy_code", rand = 7 },
	[100329] = { flag = "_easy_code", rand = 9 }
}
