local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101511] = "_c4",
	[100475] = "_vault",
	[100427] = "_drill_heli_delay",
	[101334] = "_drill_heli",
	[101857] = "_escape",
	[100404] = { flag = "_bombguy", rand = 4 },
	[100405] = { flag = "_bombguy", rand = 4 }
}
