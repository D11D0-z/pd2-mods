local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101205] = "_escape",
	[103591] = "_time",
	[101106] = "_spawn",
	[103518] = "_escape_day",
	[101800] = { flag = "_force_loot", rand = 1 },
	[101799] = { flag = "_force_loot", rand = 1 },
	[101798] = { flag = "_force_loot", rand = 1 },
	[101797] = { flag = "_force_loot", rand = 1 },
	[101796] = { flag = "_force_loot", rand = 2 }
}
