local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101137] = "_radio",
	[101153] = "_computer_side",
	[101698] = "_keycard1",
	[100142] = "_keycard2",
	[101268] = "_keycard3",
	[102611] = "_captain_number",
	[100545] = "_spawn",
	[100221] = "_activate_bomb",
	[100205] = "_bomb_location",
	[103590] = "_loot_container",
	[104949] = "_meth_lab",
	[104581] = "_gate",
	[105521] = "_crowbar",
	[102817] = { flag = "_manifest", rand = 1 },
	[101956] = { flag = "_manifest", rand = 1 }
}
