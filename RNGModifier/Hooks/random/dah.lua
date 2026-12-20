local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[103929] = "_randomize_spawn",
	[101655] = "_rnd_Security_Rooms",
	[103088] = "_Randomize_Hackboxes",
	[103304] = "_cfo",
	[103052] = { flag = "_laptops", rand = 2 },
	[103054] = { flag = "_laptops", rand = 5 },
	[103053] = { flag = "_laptops", rand = 4 },
	[103267] = { flag = "_easy_code", rand = 1 },
	[103268] = { flag = "_easy_code", rand = 1 },
	[103269] = { flag = "_easy_code", rand = 1 }
}
