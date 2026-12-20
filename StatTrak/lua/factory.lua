-- Adds the StatTrak attachment to every weapon. Runs right before the
-- factory reads its tweak data, which is after all weapons (vanilla and
-- custom BeardLib weapons) exist and before the save is loaded and checked.
dofile(ModPath .. 'lua/core.lua')

local ST = StatTrak

local function add_part()
	local factory = tweak_data.weapon.factory
	local id = ST.PART_ID

	if not factory.parts[id] then
		factory.parts[id] = {
			type = 'charm', -- sits in the Charm tab and on the charm point
			name_id = 'bm_wp_upg_stattrak',
			desc_id = 'bm_wp_upg_stattrak_desc',
			has_description = true,
			a_obj = 'a_charm',
			unit = ST.DUMMY_UNIT,
			third_unit = ST.DUMMY_UNIT,
			pcs = {},
			is_a_unlockable = true,
			exclude_from_challenge = true,
			stats = { value = 1 },
		}
	end

	-- Append to the end so the index of every existing part (used to sync
	-- blueprints to other players) stays the same.
	local count = 0
	for factory_id, data in pairs(factory) do
		if factory_id ~= 'parts' and type(data) == 'table' and type(data.uses_parts) == 'table' then
			if not table.contains(data.uses_parts, id) then
				table.insert(data.uses_parts, id)
				count = count + 1
			end
		end
	end

	-- Weapons and parts that move the charm point move ours the same way.
	-- Only placement is copied: the dummy unit has no charm body, so the
	-- charm physics skip it and it never swings.
	local ref = 'wpn_fps_upg_charm_bag'
	local function copy_override(override)
		if type(override) ~= 'table' or override[ref] == nil or override[id] ~= nil then return end
		local o = deep_clone(override[ref])
		if type(o) == 'table' then
			o.unit, o.third_unit = nil, nil
		end
		override[id] = o
	end
	for factory_id, data in pairs(factory) do
		if factory_id ~= 'parts' and type(data) == 'table' then copy_override(data.override) end
	end
	for _, part in pairs(factory.parts) do
		copy_override(part.override)
	end

	local mods = tweak_data.blackmarket.weapon_mods
	if mods and not mods[id] then
		mods[id] = {
			max_in_inventory = 1,
			pcs = {},
			name_id = 'bm_wp_upg_stattrak',
			desc_id = 'bm_wp_upg_stattrak_desc',
			value = 1,
			is_a_unlockable = true,
		}
	end

	ST:log('attachment added to', count, 'weapons')
end

Hooks:PreHook(WeaponFactoryManager, '_read_factory_data', 'StatTrak_add_part', function(self)
	local ok, err = pcall(add_part)
	if not ok then ST:log('could not add attachment:', err) end
end)

-- Never send the attachment to other players: they don't have the mod.
local orig_blueprint_to_string = WeaponFactoryManager.blueprint_to_string
function WeaponFactoryManager:blueprint_to_string(factory_id, blueprint, ...)
	if type(blueprint) == 'table' and table.contains(blueprint, ST.PART_ID) then
		local copy = {}
		for _, part_id in ipairs(blueprint) do
			if part_id ~= ST.PART_ID then table.insert(copy, part_id) end
		end
		blueprint = copy
	end
	return orig_blueprint_to_string(self, factory_id, blueprint, ...)
end
