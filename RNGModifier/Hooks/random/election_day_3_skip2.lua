local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101334] = "_server",
	[103166] = "_elevator",
	[102625] = "_camera",
	[103080] = "_spawn",
	[104666] = "_escape",
	[103288] = "_van",
	[103202] = { flag = "_ambush", rand = 2 },
	[103239] = { flag = "_ambush", rand = 2 },
	[103268] = { flag = "_ambush", rand = 3 },
	[103269] = { flag = "_ambush", rand = 3 }
}
