local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101651] = "_detector",
	[101286] = "_elevator",
	[100239] = "_van",
	[103981] = "_empty_van",
	[101041] = "_lights",
	[101969] = "_keys",
	[100697] = "_camera",
	[101804] = "_keycard",
	[101679] = "_notepad",
	[101794] = "_loot",
	[101428] = { flag = "_easy_code", rand = 2 },
	[101429] = { flag = "_easy_code", rand = 2 },
	[101454] = { flag = "_easy_code", rand = 2 },
	[101455] = { flag = "_easy_code", rand = 2 }
}
