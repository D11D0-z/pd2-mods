local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101094] = "_massage_safe",
	[103022] = "_insider",
	[100697] = "_camera_room",
	[101541] = "_cabin_safe",
	[101574] = "_cabin_loot",
	[103121] = "_wires",
	[102457] = "_hack",
	[101767] = "_control",
	[100549] = "_cleaner",
	[101480] = "_gear_1",
	[103278] = "_gear_2",
	[103057] = "_gear_3",
	[102711] = "_keycard_1",
	[102712] = "_keycard_2",
	[102713] = "_keycard_3",
	[101398] = { flag = "_easy_code", rand = 1 },
	[101726] = { flag = "_easy_code", rand = 1 },
	[101736] = { flag = "_easy_code", rand = 1 },
	[101747] = { flag = "_easy_code", rand = 1 }
}
