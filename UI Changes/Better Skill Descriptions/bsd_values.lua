if _G.BSDValues then
	return
end

local V = {
	enabled = true,
	cache = {},
	desc_to_skill = nil
}

_G.BSDValues = V

V.SAVE_FILE = (SavePath or "") .. "better_skill_descriptions.txt"

function V.load_settings()
	local file = io.open(V.SAVE_FILE, "r")

	if not file then
		return
	end

	local ok, data = pcall(json.decode, file:read("*all"))
	file:close()

	if ok and type(data) == "table" and type(data.show_exact_values) == "boolean" then
		V.enabled = data.show_exact_values
	end
end

function V.save_settings()
	local file = io.open(V.SAVE_FILE, "w")

	if file then
		file:write(json.encode({ show_exact_values = V.enabled }))
		file:close()
	end
end

V.load_settings()

local function round(n)
	local s = string.format("%.3f", n):gsub("0+$", ""):gsub("%.$", "")

	return s == "-0" and "0" or s
end

local function percent(n)
	return round(n * 100) .. "%"
end

local function signed_percent(n)
	return (n >= 0 and "+" or "") .. percent(n)
end

local function x(n)
	return "x" .. round(n) .. " (" .. signed_percent(n - 1) .. ")"
end

local function has(key, ...)
	for i = 1, select("#", ...) do
		if key:find((select(i, ...)), 1, true) then
			return true
		end
	end

	return false
end

local function word_in(key, set)
	for word in key:gmatch("[^_]+") do
		if set[word] then
			return true
		end
	end

	return false
end

local DISTANCE_WORDS = { radius = true, area = true, range = true, distance = true, rad = true, aura = true }
local TIME_WORDS = { time = true, duration = true, timer = true, cooldown = true, interval = true, delay = true }

local function is_time_factor(key)
	if has(key, "damage") then
		return false
	end

	return has(key, "interaction", "interact", "deploy", "drill_speed", "saw_speed", "time_mul", "timer",
		"regen_time", "faster")
end

local function is_multiplier(key, value)
	if type(value) ~= "number" or value <= 0 or value >= 20 then
		return false
	end

	if has(key, "addend") then
		return false
	end

	if has(key, "multiplier", "_mul", "mul_", "dampener", "reduction", "resist", "bonus", "boost") then
		return true
	end

	return value % 1 ~= 0 and value < 5
		and has(key, "speed", "rate", "regen", "health", "time", "inc", "increase", "stability", "faster", "area")
end

local function format_number(key, value)

	if has(key, "health_ratio") then
		return "up to " .. signed_percent(value)
	end

	if key == "first_aid_kit_auto_recovery" then
		return round(value / 100) .. " m"
	end

	if key == "headshot_regen_armor_bonus" or key:match("^level_%d_armor_addend$") then
		return "+" .. round(value * 10) .. " armor"
	end

	if key == "hostage_absorption" then
		return "+" .. round(value * 10) .. " per hostage"
	end

	if key == "hostage_health_regen_addend" then
		return "+" .. percent(value) .. " health"
	end

	if key == "damage_addend" then
		return "+" .. round(value * 10)
	end

	if key == "automatic_head_shot_add" then
		return percent(value) .. " of the headshot bonus"
	end

	if key == "armor_depleted_stagger_shot" then
		return round(value) .. " s"
	end

	if key == "cost_reduction" or key == "enemy_slicer" or key == "super_syndrome" then
		return "level " .. round(value)
	end

	if value % 1 == 0 and has(key, "index", "accuracy_inc", "accuracy_increase", "stability_increase") then
		return (value >= 0 and "+" or "") .. round(value)
	end

	if value > 0 and value <= 1 and has(key, "chance", "knock_down", "autorepair") then
		return percent(value)
	end

	if is_multiplier(key, value) then
		if value == 1 then
			return "x1"
		end

		return (is_time_factor(key) and "time " or "") .. x(value)
	end

	if word_in(key, DISTANCE_WORDS) and value >= 50 then
		return round(value / 100) .. " m"
	end

	if word_in(key, TIME_WORDS) then
		return round(value) .. " s"
	end

	if has(key, "addend", "_inc", "increase", "quantity", "amount") then
		return (value >= 0 and "+" or "") .. round(value)
	end

	return round(value)
end

local format_value

local FORMATTERS = {
	automatic_faster_reload = function(v)
		return string.format("after %s kills, next reload up to %s faster; %s per bullet above %s, at least %s",
			round(v.target_enemies or 0), x(v.max_reload_increase or 1), x(v.penalty or 1), round(v.min_bullets or 0), x(v.min_reload_increase or 1))
	end,
	head_shot_ammo_return = function(v)
		return string.format("%s ammo per %s headshots within %s s", round(v.ammo or 0), round(v.headshots or 0), round(v.time or 0))
	end,
	melee_damage_stacking = function(v)
		return string.format("+%s per ranged kill, up to %s stacks", percent(v.melee_multiplier or 0), round(v.max_multiplier or 0))
	end,
	graze_damage = function(v)
		return string.format("%s of the damage (headshot kill: %s) within %s m", percent(v.damage_factor or 0), percent(v.damage_factor_headshot or 0), round((v.radius or 0) / 100))
	end,
	stacking_hit_damage_multiplier = function(v)
		return string.format("%s for %s s, max %s stack(s)", x(v.damage_bonus or 1), round(v.max_time or 0), round(v.max_stacks or 0))
	end,
	stacked_accuracy_bonus = function(v)
		return string.format("spread x%s per stack, up to %s stacks, %s s", round(v.accuracy_bonus or 1), round(v.max_stacks or 0), round(v.max_time or 0))
	end,
	panic_when_kill = function(v)
		return string.format("%s chance within %s m", percent(v.chance or 0), round((v.area or 0) / 100))
	end,
	marked_inc_dmg_distance = function(v)
		return string.format("%s beyond %s m", x(v[2] or 1), round((v[1] or 0) / 100))
	end,
	unseen_increased_crit_chance = function(v)
		return string.format("+%s for %s s after %s s without taking damage", percent((v.crit_chance or 1) - 1), round(v.max_duration or 0), round(v.min_time or 0))
	end,
	taser_malfunction = function(v)
		return string.format("%s chance every %s s", percent(v.chance_to_trigger or 0), round(v.interval or 0))
	end,
	regain_throwable_from_ammo = function(v)
		return string.format("%s per ammo box, +%s per box without one", percent(v.chance or 0), percent(v.chance_inc or 0))
	end,
	fire_trap = function(v)
		return string.format("fire duration +%s s, radius %s", round(v[1] or 0), x(v[2] or 1))
	end
}

function format_value(key, value)
	if value == true then
		return nil
	end

	if type(value) == "number" then
		return format_number(key, value)
	end

	if type(value) ~= "table" then
		return tostring(value)
	end

	local formatter = FORMATTERS[key]

	if formatter then
		local ok, text = pcall(formatter, value)

		if ok then
			return text
		end
	end

	if type(value[1]) == "number" and type(value[2]) == "number" and (value[3] == "below" or value[3] == "above") then
		return string.format("+%s per %s detection risk %s %s (max %s)", percent(value[1]), round(value[2]), value[3],
			round(value[4] or 0), percent(value[5] or 0))
	end

	if #value == 2 and type(value[1]) == "number" and type(value[2]) == "number" and value[2] >= 1 then
		local amount = is_multiplier(key .. "_mul", value[1]) and x(value[1]) or format_number(key, value[1])

		return amount .. " for " .. round(value[2]) .. " s"
	end

	local parts = {}

	for index = 1, #value do
		parts[#parts + 1] = type(value[index]) == "table" and "{...}" or format_value(key, value[index]) or "yes"
	end

	local names = {}

	for name in pairs(value) do
		if type(name) ~= "number" then
			names[#names + 1] = name
		end
	end

	table.sort(names)

	for _, name in ipairs(names) do
		parts[#parts + 1] = name:gsub("_", " ") .. " " .. (format_value(name, value[name]) or "yes")
	end

	return table.concat(parts, ", ")
end

local CATEGORY_NAMES = {
	assault_rifle = "Assault rifle", snp = "Sniper rifle", smg = "SMG", lmg = "LMG", pistol = "Pistol",
	shotgun = "Shotgun", akimbo = "Akimbo", saw = "OVE9000 saw", weapon = "Weapon", sentry_gun = "Sentry gun",
	trip_mine = "Trip mine", shape_charge = "Shaped charge", ecm_jammer = "ECM", first_aid_kit = "First aid kit",
	doctor_bag = "Doctor bag", ammo_bag = "Ammo bag", bodybags_bag = "Body bag case", cable_tie = "Cable tie",
	carry = "Bag", armor = "Armor", damage = "Damage", melee = "Melee", grenade = "Throwable"
}

local SILENT_CATEGORIES = { player = true, temporary = true, cooldown = true, team = true }

local LABELS = {
	spread_index_addend = "accuracy index", recoil_index_addend = "stability index",
	single_spread_index_addend = "single-fire accuracy index", move_spread_index_addend = "moving accuracy index",
	silencer_spread_index_addend = "suppressed accuracy index", silencer_recoil_index_addend = "suppressed stability index",
	hip_fire_accuracy_inc = "hip-fire accuracy index", weapon_accuracy_increase = "accuracy index",
	not_moving_accuracy_increase = "standing-still accuracy index", stability_increase_bonus = "stability index",
	single_shot_accuracy_inc = "single-fire ADS spread", steelsight_accuracy_inc = "ADS spread", steelsight_range_inc = "ADS range",
	weapon_movement_stability = "moving spread penalty",
	detection_risk_add_crit_chance = "crit chance", detection_risk_add_dodge_chance = "dodge chance",
	first_aid_kit_auto_recovery = "auto-use radius",
	melee_damage_health_ratio_multiplier = "melee and saw damage at low health",
	damage_health_ratio_multiplier = "ranged damage at low health",
	revive_health_boost = "revived crew health", revive_damage_reduction_level = "revived crew damage reduction",
	passive_convert_enemies_health_multiplier = "converted enemies' damage taken",
	convert_enemies_damage_multiplier = "converted enemies' damage",
	convert_enemies_interaction_speed_multiplier = "convert interaction",
	healing_reduction = "healing received", max_health_reduction = "max health", health_damage_reduction = "health damage taken",
	damage_dampener = "damage taken", melee_damage_dampener = "melee damage taken",
	interacting_damage_multiplier = "damage taken while interacting",
	armor_regen_time_mul = "armor regen delay", camouflage_bonus = "chance to be targeted",
	long_dis_revive = "revive crew by shouting", morale_boost = "shout boost on crew",
	enemy_slicer = "blade wear vs enemies", melee_damage_stacking = "melee damage",
	dmg_multiplier_outnumbered = "damage when outnumbered", dmg_dampener_outnumbered = "damage taken when outnumbered",
	headshot_regen_armor_bonus = "armor per headshot", level_2_armor_addend = "Ballistic Vest",
	level_3_armor_addend = "Lightweight Ballistic Vest", level_4_armor_addend = "Heavy Ballistic Vest",
	hostage_absorption = "damage absorption", hostage_health_regen_addend = "health regen with a hostage",
	deploy_interact_faster = "deployable interaction", single_shot_fast_reload = "reload after a single-fire headshot kill",
	knock_down = "stagger chance", drill_autorepair = "drill auto-repair chance", stacking_hit_damage_multiplier = "damage after a hit",
	stacked_accuracy_bonus = "accuracy after a hit", panic_when_kill = "panic on kill", marked_inc_dmg_distance = "damage on marked enemies",
	unseen_increased_crit_chance = "crit chance", graze_damage = "graze", automatic_faster_reload = "reload after kills",
	head_shot_ammo_return = "ammo back", regain_throwable_from_ammo = "throwable from ammo boxes", fire_trap = "fire trap",
	damage_addend = "damage", automatic_head_shot_add = "automatic-fire body shots get",
	armor_depleted_stagger_shot = "stagger lasts after armor regen", berserker_damage_multiplier = "stay up in Swan Song"
}

local function capitalize(text)
	return text:sub(1, 1):upper() .. text:sub(2)
end

local function lower_first(text)

	if text:sub(2, 2):match("%u") then
		return text
	end

	return text:sub(1, 1):lower() .. text:sub(2)
end

local function label_for(def, def_id)
	local upgrade = def.upgrade
	local key = tostring(upgrade.upgrade)
	local label = LABELS[key] or LABELS[key:gsub("_%d+$", "")]

	if not label then
		local stripped = key

		if stripped:sub(1, #upgrade.category + 1) == upgrade.category .. "_" then
			stripped = stripped:sub(#upgrade.category + 2)
		end

		label = stripped:gsub("_%d+$", ""):gsub("_multiplier", ""):gsub("_mul$", ""):gsub("^mul_", ""):gsub("_", " ")
	end

	local category_name = CATEGORY_NAMES[upgrade.category]

	if not SILENT_CATEGORIES[upgrade.category] and category_name and not label:lower():find(category_name:lower(), 1, true) then
		label = category_name .. " " .. lower_first(label)
	end

	if def.category == "team" then
		label = "Crew " .. lower_first(label)
	end

	return capitalize(label)
end

local function upgrade_values(def)
	local upgrade = def.upgrade
	local values = tweak_data.upgrades.values

	if def.category == "team" then
		local team = values.team and values.team[upgrade.category]

		return team and team[upgrade.upgrade]
	end

	return values[upgrade.category] and values[upgrade.category][upgrade.upgrade]
end

local function value_text(def, level)
	local upgrade = def.upgrade
	local key = tostring(upgrade.upgrade)
	local upgrades = tweak_data.upgrades
	local values = upgrade_values(def)
	local value = type(values) == "table" and values[level] or values

	if key == "revive_health_boost" and type(value) == "number" and upgrades.revive_health_multiplier then
		local mul = upgrades.revive_health_multiplier[value]

		return mul and x(mul)
	end

	if key == "revive_damage_reduction_level" and type(value) == "number" then
		local reduction = upgrades.values.temporary and upgrades.values.temporary.passive_revive_damage_reduction
		local entry = reduction and reduction[value]

		if type(entry) == "table" and type(entry[1]) == "number" then
			return x(entry[1]) .. " for " .. round(entry[2] or 0) .. " s"
		end
	end

	if key == "morale_boost" and value == true and upgrades.morale_boost_speed_bonus then
		return string.format("speed %s, reload %s for %s s, every %s s", x(upgrades.morale_boost_speed_bonus),
			x(upgrades.morale_boost_reload_speed_bonus or 1), round(upgrades.morale_boost_time or 0), round(upgrades.morale_boost_base_cooldown or 0))
	end

	if value == nil then
		return nil
	end

	if (def.category == "temporary" or upgrade.category == "temporary") and type(value) == "table" and #value == 2 and type(value[2]) == "number" then
		local amount = ""

		if value[1] ~= true and value[1] ~= 1 then
			amount = (type(value[1]) == "number" and is_multiplier(key .. "_mul", value[1]) and x(value[1]) or format_value(key, value[1]) or "") .. " "
		end

		return amount .. "for " .. round(value[2]) .. " s"
	end

	if (def.category == "cooldown" or upgrade.category == "cooldown") and type(value) == "table" and type(value[2]) == "number" then
		return "cooldown " .. round(value[2]) .. " s"
	end

	return format_value(key, value)
end

local function describe(def_id, def, level)
	if type(def.upgrade) ~= "table" or not def.upgrade.upgrade then

		local name = def.name_id and managers.localization:exists(def.name_id) and managers.localization:text(def.name_id)

		return "Unlocks " .. (name or def_id:gsub("_", " "))
	end

	local label = label_for(def, def_id)
	local shown = value_text(def, level)

	if not shown then
		return label, label
	end

	if shown:sub(1, 5) == "time " then
		label = label:gsub(" [Ss]peed$", ""):gsub(" [Tt]ime$", "")
	end

	local joiner = (shown:sub(1, 9) == "cooldown " or shown:sub(1, 6) == "speed ") and ", " or " "

	return label .. joiner .. shown, label
end

local incremental_sources

local function upgrade_key(def)
	local upgrade = type(def.upgrade) == "table" and def.upgrade

	return upgrade and (tostring(def.category == "team" and "team." or "") .. tostring(upgrade.category) .. "." .. tostring(upgrade.upgrade))
end

local function build_incremental_sources()
	local definitions = tweak_data.upgrades.definitions
	local sources = {}

	for _, def_id in ipairs(tweak_data.skilltree.default_upgrades or {}) do
		local def = definitions[def_id]
		local key = def and def.incremental and upgrade_key(def)

		if key then
			sources[key] = sources[key] or { total = 0, base = 0, skills = {} }
			sources[key].total = sources[key].total + 1
			sources[key].base = sources[key].base + 1
		end
	end

	for skill_id, skill in pairs(tweak_data.skilltree.skills) do
		for tier = 1, 2 do
			for _, def_id in ipairs(type(skill) == "table" and skill[tier] and skill[tier].upgrades or {}) do
				local def = definitions[def_id]
				local key = def and def.incremental and upgrade_key(def)

				if key then
					sources[key] = sources[key] or { total = 0, base = 0, skills = {} }
					sources[key].total = sources[key].total + 1
					sources[key].skills[skill_id] = true
				end
			end
		end
	end

	return sources
end

local function skill_name(skill_id)
	local skill = tweak_data.skilltree.skills[skill_id]
	local name_id = skill and skill.name_id

	if name_id and managers.localization:exists(name_id) then
		return managers.localization:text(name_id)
	end

	return tostring(skill_id)
end

local function skill_block(skill_id, skill)
	local definitions = tweak_data.upgrades.definitions
	local copies_here = {}
	local lines = {}

	incremental_sources = incremental_sources or build_incremental_sources()

	for tier = 1, 2 do
		local tier_data = skill[tier]
		local by_upgrade, order = {}, {}

		for _, def_id in ipairs(tier_data and tier_data.upgrades or {}) do
			local def = definitions[def_id]

			if def then
				local key = upgrade_key(def) or def_id
				local level = type(def.upgrade) == "table" and def.upgrade.value or 1

				if def.incremental then
					local source = incremental_sources[key]

					copies_here[key] = (copies_here[key] or 0) + 1
					level = (source and source.base or 0) + copies_here[key]
				end

				local current = by_upgrade[key]

				if not current then
					order[#order + 1] = key
				end

				if not current or level > current.level then
					by_upgrade[key] = { id = def_id, def = def, level = level, key = key }
				end
			end
		end

		local parts, labels_seen = {}, {}

		for _, key in ipairs(order) do
			local entry = by_upgrade[key]
			local ok, text, label = pcall(describe, entry.id, entry.def, entry.level)

			if ok and text and not labels_seen[label or text] then
				labels_seen[label or text] = true

				local source = entry.def.incremental and incremental_sources[key]

				if source and source.total > entry.level then
					local others = {}

					for other_id in pairs(source.skills) do
						if other_id ~= skill_id then
							others[#others + 1] = skill_name(other_id)
						end
					end

					local ok2, stacked = pcall(value_text, entry.def, source.total)

					if ok2 and stacked and #others > 0 then
						table.sort(others)
						text = text .. " (" .. stacked .. " with " .. table.concat(others, ", ") .. ")"
					end
				end

				parts[#parts + 1] = text
			end
		end

		if #parts > 0 then
			lines[#lines + 1] = (tier == 1 and "Basic: " or "Ace: ") .. table.concat(parts, "; ") .. "."
		end
	end

	if #lines == 0 then
		return ""
	end

	return "\n\n##Exact values (game data):##\n" .. table.concat(lines, "\n")
end

function V.block_for(desc_id)
	if not V.desc_to_skill then
		if not (tweak_data and tweak_data.skilltree and tweak_data.skilltree.skills and tweak_data.upgrades) then
			return nil
		end

		V.desc_to_skill = {}

		for skill_id, skill in pairs(tweak_data.skilltree.skills) do
			if type(skill) == "table" and skill.desc_id then
				V.desc_to_skill[skill.desc_id] = skill_id
			end
		end
	end

	local skill_id = V.desc_to_skill[desc_id]

	if not skill_id then
		return nil
	end

	local cached = V.cache[desc_id]

	if cached == nil then
		local ok, block = pcall(skill_block, skill_id, tweak_data.skilltree.skills[skill_id])

		cached = ok and block or ""
		V.cache[desc_id] = cached

		if not ok and log then
			log("[Better Skill Descriptions] could not build values for " .. tostring(skill_id) .. ": " .. tostring(block))
		end
	end

	return cached
end

function V.reset_cache()
	V.cache = {}
	V.desc_to_skill = nil
	incremental_sources = nil
end

if LocalizationManager and not LocalizationManager._bsd_values_hooked then
	LocalizationManager._bsd_values_hooked = true

	local text_original = LocalizationManager.text

	function LocalizationManager:text(string_id, ...)
		local text = text_original(self, string_id, ...)
		if not V.enabled or type(text) ~= "string" then return text end
		local map = V.desc_to_skill
		if map and not map[string_id] then return text end
		if type(string_id) ~= "string" then return text end
		local block = V.block_for(string_id)
		if block and block ~= "" then return text .. block end
		return text
	end
end
