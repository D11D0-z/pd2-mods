local function move_to(x, y, z)
	return function(data)
		data.unit_data.position = Vector3(x, y, z)
	end
end

local function shift(x, y, z)
	local offset = Vector3(x, y, z)
	return function(data)
		mvector3.add(data.unit_data.position, offset)
	end
end

local function skip()
	return false
end

local function fix_body(unit)
	unit:body(0):set_fixed(true)
end

local patches = {
	arm_fac = {
		statics = {
			[100101] = move_to(1767, -3664, 207.39),
			[100226] = move_to(577, -3475, 207.39),
			[100227] = move_to(-800, -3600, 207.39)
		}
	},
	cage = {
		statics = { [104218] = skip, [104264] = skip, [104273] = skip, [104303] = skip, [105068] = skip, [105143] = skip }
	},
	dah = Network:is_server() and {
		statics = { [105182] = move_to(-2080, -4925, 775.001) }
	} or nil,
	mad = {
		statics = { [136936] = shift(40, 0, 0), [136937] = shift(40, 0, 0) }
	},
	mex = {
		statics = { [147353] = shift(20, 0, 0) }
	},
	mia_1 = {
		statics = { [101331] = shift(0, 20, 0), [101333] = shift(0, 20, 0), [101334] = shift(0, 20, 0) }
	},
	skm_mallcrasher = {
		create = function(world, layer)
			if layer == "all" then
				table.insert(world._continent_definitions.mission_turf_war.statics, {
					unit_data = {
						rotation = Rotation(0, 0, 0),
						position = Vector3(-2490, -1200, 0),
						name_id = "door_blocker_itr_vase",
						continent = "mission_turf_war",
						name = "units/dev_tools/level_tools/door_blocker/door_blocker",
						unit_id = 600000
					}
				})
			end
		end
	},
	wwh = {
		spawned = { [100139] = fix_body, [100142] = fix_body }
	}
}

for level, spec in pairs(patches) do
	if Iter.settings["map_change_" .. level] then
		spec.name = "Iter " .. level
		FixesMerge.level_patch(level, spec)
	end
end
