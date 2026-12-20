dofile(ModPath .. "lua/core.lua")

local H = HLControl
local HEISTS = "hlc_heists_menu"
local CHOICES = { "hlc_choice_default", "hlc_choice_on", "hlc_choice_off" }

local function changed()
	H:SettingsChanged()
end

local function named_levels()
	local lt = tweak_data and tweak_data.levels
	local loc = managers.localization
	if not lt or not loc then
		return {}
	end
	local ids = lt.get_level_index and lt:get_level_index()
	if not ids then
		ids = {}
		for id, data in pairs(lt) do
			if type(data) == "table" and data.name_id then
				ids[#ids + 1] = id
			end
		end
	end
	local levels, seen = {}, {}
	for _, id in ipairs(ids) do
		local data = lt[id]
		if type(data) == "table" and data.name_id and not seen[id] then
			seen[id] = true
			local ok, text = pcall(loc.text, loc, data.name_id)
			if ok and type(text) == "string" and not text:find("^ERROR") then
				levels[#levels + 1] = { id = id, name_id = data.name_id, display = text:lower() }
			end
		end
	end
	table.sort(levels, function(a, b) return a.display < b.display end)
	return levels
end

local function category_items(items, i, c)
	local base = "hlc_c" .. i
	local count = H.config_count[c.source or c.id] or 0
	local function field(name, default)
		return function()
			local v = H:CategorySettings(c.id)[name]
			return v == nil and default or v
		end
	end
	local function set(name)
		return function(v)
			H:CategorySettings(c.id)[name] = v
		end
	end

	items[#items + 1] = {
		type = "button",
		id = base .. "_head",
		title = "--- " .. c.name:upper() .. " ---",
		desc = string.format(c.source and "From '%s' (%d item types), press-to-take items only." or "From '%s' (%d item types).", c.source or c.id, count)
	}
	items[#items + 1] = {
		type = "toggle",
		id = base .. "_enabled",
		title = c.name .. ": Highlight",
		desc = "Show this category's outlines on every heist (unless a heist overrides it in Per-Heist Settings).",
		get = function()
			return H:CategorySettings(c.id).enabled ~= false
		end,
		set = set("enabled")
	}
	for _, ch in ipairs({ { "r", "Red" }, { "g", "Green" }, { "b", "Blue" } }) do
		items[#items + 1] = {
			type = "slider",
			id = base .. "_" .. ch[1],
			title = c.name .. ": " .. ch[2],
			desc = "Outline colour (0-255 per channel).",
			min = 0,
			max = 255,
			round = true,
			get = field(ch[1], 255),
			set = set(ch[1])
		}
	end
	items[#items + 1] = {
		type = "slider",
		id = base .. "_opacity",
		title = c.name .. ": Strength",
		desc = "How strong the outline is. 1 = full.",
		min = 0.1,
		max = 1,
		step = 0.05,
		get = field("opacity", 1),
		set = set("opacity")
	}
end

local function main_items()
	local items = {
		{ type = "toggle", id = "hlc_keep_rendered", key = "keep_rendered", title = "Keep Highlighted Items Rendered", desc = "Stops highlighted items being hidden by the game's occlusion culling (things behind walls), so their outline stays visible. Default: ON." },
		{ type = "toggle", id = "hlc_debug", key = "debug_log", title = "Debug Logging", desc = "Writes what the mod does with each highlighted item (and nearby interactables it ignores) to the BLT log, for troubleshooting. Default: OFF." }
	}
	if #H.categories == 0 then
		items[#items + 1] = { type = "button", id = "hlc_none", title = "No 'HL - ...' folders found", desc = "Put your HL packs in assets/mod_overrides (folder names starting with 'HL - ') and restart the game." }
	end
	for i, c in ipairs(H.categories) do
		category_items(items, i, c)
	end
	return items
end

local function heist_menu(lvl)
	return {
		id = "hlc_h_" .. lvl.id,
		parent = HEISTS,
		title_id = lvl.name_id,
		desc_id = "hlc_heist_desc",
		on_change = changed,
		items = function()
			local items = {}
			for i, c in ipairs(H.categories) do
				items[i] = {
					type = "multi",
					id = "hlc_h_" .. lvl.id .. "_" .. i,
					title = c.name,
					desc_id = "hlc_heist_desc",
					choice_ids = CHOICES,
					get = function()
						return H:HeistChoice(lvl.id, c.id)
					end,
					set = function(v)
						H:SetHeistChoice(lvl.id, c.id, v)
					end
				}
			end
			return items
		end
	}
end

ModKit.menu({
	id = "hlc_menu",
	title = "Highlight Control",
	desc = "Colour and toggle the outlines from your 'HL - ...' mod_overrides packs, globally or per heist.",
	settings = H.settings,
	save = false,
	on_change = changed,
	strings = {
		hlc_choice_default = "Default",
		hlc_choice_on = "On",
		hlc_choice_off = "Off",
		hlc_heist_desc = "Which highlight categories show on this heist."
	},
	items = main_items,
	children = function()
		local list = {
			{
				id = HEISTS,
				title = "Per-Heist Settings",
				desc = "Turn categories on or off for a specific heist. 'Default' uses the global setting above."
			}
		}
		for _, lvl in ipairs(named_levels()) do
			list[#list + 1] = heist_menu(lvl)
		end
		return list
	end
})
