local VHP = {
	mod_path = ModPath,
	save_path = SavePath,
	settings = {},
	options = {},
	hidden_defaults = {},
}
VHUDPlus = VHP

local SETTINGS_FILE = SavePath .. "VanillaHUD_v3.json"
local ROOT_MENU = "wolfhud_main_options_menu"
local CHANGED_CLBK = "vhp_option_changed"
local GREY = Color(0.6, 0.6, 0.6)

local function patch_color_choices()
	Hooks:PostHook(MenuItemMultiChoice, "setup_gui", "VHUDPlus_ColorChoice", function(self, node, row_item)
		local option = self:selected_option()
		if option and option:parameters().color and row_item.choice_text then
			row_item.choice_text:set_blend_mode("normal")
		end
	end)
end

local HOOK_FILES = {
	["lib/setups/setup"] = { "GameInfoManager.lua", "WaypointsManager.lua" },
	["lib/managers/menumanager"] = { "MenuTweaks.lua", "FastNet.lua", patch_color_choices },
	["lib/managers/menumanagerdialogs"] = { "MenuTweaks.lua" },
	["lib/managers/chatmanager"] = { "MenuTweaks.lua" },
	["lib/managers/crimenetmanager"] = { "MenuTweaks.lua", "FastNet.lua" },
	["lib/managers/localizationmanager"] = { "AdvAssault.lua" },
	["lib/managers/crimespreemanager"] = { "TabStats.lua" },
	["lib/managers/hudmanager"] = { "EnemyHealth.lua", "CustomWaypoints.lua" },
	["lib/managers/hudmanagerpd2"] = { "VanillaHUD.lua", "HUDChat.lua", "HUDList.lua", "KillCounter.lua", "DownCounter.lua", "DrivingHUD.lua", "WaypointsManager.lua", "Interaction.lua", "Scripts.lua", "BurstFire.lua", "AdvAssault.lua", "TabStats.lua", "CustomHUD.lua", "ForceReady.lua" },
	["lib/managers/statisticsmanager"] = { "KillCounter.lua", "Scripts.lua", "EnemyHealth.lua" },
	["lib/managers/playermanager"] = { "GameInfoManager.lua", "VanillaHUD.lua" },
	["lib/managers/hud/huddriving"] = { "DrivingHUD.lua" },
	["lib/managers/hud/hudteammate"] = { "VanillaHUD.lua", "KillCounter.lua", "DownCounter.lua", "BurstFire.lua", "CustomHUD.lua" },
	["lib/managers/hud/hudtemp"] = { "CustomHUD.lua" },
	["lib/managers/hud/hudassaultcorner"] = { "Scripts.lua", "AdvAssault.lua" },
	["lib/managers/hud/hudobjectives"] = { "EnhancedObjective.lua" },
	["lib/managers/hud/hudheisttimer"] = { "EnhancedObjective.lua" },
	["lib/managers/hud/hudchat"] = { "HUDChat.lua" },
	["lib/managers/hud/newhudstatsscreen"] = { "TabStats.lua", "EnhancedCrewLoadout.lua" },
	["lib/managers/hud/hudinteraction"] = { "Interaction.lua" },
	["lib/managers/hud/hudsuspicion"] = { "NumbericSuspicion.lua" },
	["lib/managers/hud/hudhitdirection"] = { "DamageIndicator.lua" },
	["lib/managers/hud/hudwaitinglegend"] = { "CustomHUD.lua" },
	["lib/managers/enemymanager"] = { "GameInfoManager.lua", "VanillaHUD.lua" },
	["lib/managers/group_ai_states/groupaistatebase"] = { "GameInfoManager.lua", "PacifiedCivs.lua" },
	["lib/managers/menu/blackmarketgui"] = { "MenuTweaks.lua" },
	["lib/managers/menu/contractboxgui"] = { "MenuTweaks.lua", "EnhancedCrewLoadout.lua" },
	["lib/managers/menu/crimespreedetailsmenucomponent"] = { "EnhancedCrewLoadout.lua" },
	["lib/managers/menu/missionbriefinggui"] = { "EnhancedCrewLoadout.lua" },
	["lib/managers/menu/stageendscreengui"] = { "MenuTweaks.lua", "Scripts.lua" },
	["lib/managers/menu/lootdropscreengui"] = { "MenuTweaks.lua" },
	["lib/managers/menu/skilltreeguinew"] = { "MenuTweaks.lua" },
	["lib/managers/menu/renderers/menunodeskillswitchgui"] = { "MenuTweaks.lua" },
	["lib/managers/objectinteractionmanager"] = { "GameInfoManager.lua", "Scripts.lua", "Interaction.lua" },
	["lib/managers/player/smokescreeneffect"] = { "GameInfoManager.lua" },
	["lib/modifiers/boosts/gagemodifiermeleeinvincibility"] = { "GameInfoManager.lua" },
	["lib/modifiers/boosts/gagemodifierlifesteal"] = { "GameInfoManager.lua" },
	["lib/network/handlers/unitnetworkhandler"] = { "GameInfoManager.lua" },
	["lib/units/props/timergui"] = { "GameInfoManager.lua" },
	["lib/units/props/digitalgui"] = { "GameInfoManager.lua" },
	["lib/units/props/drill"] = { "GameInfoManager.lua" },
	["lib/units/props/securitylockgui"] = { "GameInfoManager.lua" },
	["lib/units/civilians/civiliandamage"] = { "Scripts.lua", "DamagePopup.lua" },
	["lib/units/enemies/cop/copdamage"] = { "GameInfoManager.lua", "KillCounter.lua", "DamagePopup.lua", "Scripts.lua" },
	["lib/units/equipment/ammo_bag/ammobagbase"] = { "GameInfoManager.lua" },
	["lib/units/equipment/bodybags_bag/bodybagsbagbase"] = { "GameInfoManager.lua" },
	["lib/units/equipment/doctor_bag/doctorbagbase"] = { "GameInfoManager.lua" },
	["lib/units/equipment/first_aid_kit/firstaidkitbase"] = { "GameInfoManager.lua" },
	["lib/units/equipment/ecm_jammer/ecmjammerbase"] = { "GameInfoManager.lua", "EquipmentTweaks.lua" },
	["lib/units/equipment/grenade_crate/grenadecratebase"] = { "GameInfoManager.lua" },
	["lib/units/equipment/sentry_gun/sentrygunbase"] = { "GameInfoManager.lua", "KillCounter.lua" },
	["lib/units/equipment/sentry_gun/sentrygundamage"] = { "GameInfoManager.lua" },
	["lib/units/interactions/interactionext"] = { "GameInfoManager.lua", "Interaction.lua", "EquipmentTweaks.lua" },
	["lib/units/weapons/akimboweaponbase"] = { "BurstFire.lua" },
	["lib/units/weapons/sentrygunweapon"] = { "GameInfoManager.lua", "EquipmentTweaks.lua", "WeaponGadgets.lua" },
	["lib/units/weapons/weapongadgetbase"] = { "WeaponGadgets.lua" },
	["lib/units/weapons/weaponlaser"] = { "WeaponGadgets.lua" },
	["lib/units/weapons/weaponflashlight"] = { "WeaponGadgets.lua" },
	["lib/units/weapons/raycastweaponbase"] = { "Scripts.lua", "WeaponGadgets.lua" },
	["lib/units/weapons/newraycastweaponbase"] = { "WeaponGadgets.lua", "BurstFire.lua" },
	["lib/units/weapons/npcraycastweaponbase"] = { "WeaponGadgets.lua" },
	["lib/units/weapons/newnpcraycastweaponbase"] = { "WeaponGadgets.lua" },
	["lib/units/props/securitycamera"] = { "GameInfoManager.lua" },
	["lib/units/beings/player/playerdamage"] = { "GameInfoManager.lua", "DamageIndicator.lua", "VanillaHUD.lua" },
	["lib/units/beings/player/playermovement"] = { "GameInfoManager.lua" },
	["lib/units/beings/player/playerinventory"] = { "GameInfoManager.lua" },
	["lib/units/beings/player/states/playercivilian"] = { "Interaction.lua" },
	["lib/units/beings/player/states/playerdriving"] = { "Interaction.lua", "WeaponGadgets.lua" },
	["lib/units/beings/player/states/playerstandard"] = { "GameInfoManager.lua", "EnemyHealth.lua", "Interaction.lua", "VanillaHUD.lua" },
	["lib/units/beings/player/states/playermaskoff"] = { "GameInfoManager.lua", "WeaponGadgets.lua", "Interaction.lua" },
	["lib/units/vehicles/vehicledrivingext"] = { "CustomWaypoints.lua" },
	["lib/utils/temporarypropertymanager"] = { "GameInfoManager.lua" },
	["lib/player_actions/skills/playeractionbloodthirstbase"] = { "GameInfoManager.lua" },
	["lib/player_actions/skills/playeractionexperthandling"] = { "GameInfoManager.lua" },
	["lib/player_actions/skills/playeractionshockandawe"] = { "GameInfoManager.lua" },
	["lib/player_actions/skills/playeractiondireneed"] = { "GameInfoManager.lua" },
	["lib/player_actions/skills/playeractionunseenstrike"] = { "GameInfoManager.lua" },
	["lib/player_actions/skills/playeractiontriggerhappy"] = { "GameInfoManager.lua" },
	["lib/states/ingamedriving"] = { "DrivingHUD.lua" },
	["lib/states/ingamearrested"] = { "EnemyHealth.lua" },
	["lib/states/ingamewaitingforplayers"] = { "MenuTweaks.lua" },
	["lib/tweak_data/tweakdata"] = { "MenuTweaks.lua" },
	["lib/tweak_data/guitweakdata"] = { "MenuTweaks.lua" },
	["lib/tweak_data/timespeedeffecttweakdata"] = { "Scripts.lua" },
	["core/lib/managers/menu/items/coremenuitemslider"] = { "MenuTweaks.lua" },
	["core/lib/managers/subtitle/coresubtitlepresenter"] = { "Scripts.lua" },
	["lib/units/contourext"] = { "Scripts.lua" },
	["lib/managers/menu/items/contractbrokerheistitem"] = { "MenuTweaks.lua" },
	["lib/network/base/hostnetworksession"] = { "MenuTweaks.lua" },
	["lib/managers/hud/hudplayercustody"] = { "VanillaHUD.lua" },
	["lib/tweak_data/weapontweakdata"] = { "Scripts.lua" },
	["lib/tweak_data/levelstweakdata"] = { "Scripts.lua" },
	["lib/network/matchmaking/networkmatchmakingsteam"] = { "FastNet.lua" },
	["lib/managers/menu/nodes/menunodeserverlist"] = { "FastNet.lua" },
	["lib/managers/menu/renderers/menunodetablegui"] = { "FastNet.lua" },
	["core/lib/managers/menu/reference_input/coremenuinput"] = { "Scripts.lua" },
	["lib/managers/menu/menucomponentmanager"] = { "MenuTweaks.lua" },
	["lib/network/matchmaking/networkmatchmakingepic"] = { "FastNet.lua" },
	["lib/entry"] = { "Utils/QuickInputMenu.lua", "Utils/LoadoutPanel.lua", "Utils/OutlinedText.lua" },
	["lib/managers/systemmenumanager"] = { "Utils/InputDialog.lua" },
	["lib/managers/dialogs/specializationdialog"] = { "Utils/InputDialog.lua" },
	["lib/managers/menu/specializationboxgui"] = { "Utils/InputDialog.lua" },
}

local chunks = {}

local function chunk_of(name)
	local chunk = chunks[name]
	if not chunk then
		local path = VHP.mod_path .. "lua/" .. name
		local f = io.open(path, "rb")
		local err
		chunk, err = loadstring(f:read("*a"), "@" .. path)
		f:close()
		if not chunk then
			log("[VHUDPlus] " .. tostring(err))
			chunk = function() end
		end
		chunks[name] = chunk
	end
	return chunk
end

function VHP.run(script)
	local files = HOOK_FILES[script:lower()]
	if files then
		for i = 1, #files do
			local f = files[i]
			if type(f) == "function" then
				f()
			else
				local chunk = chunk_of(f)
				setfenv(chunk, _G)
				chunk()
			end
		end
	end
end

function VHP:print_log(fmt, ...)
	local n = select("#", ...)
	local level = n > 0 and select(n, ...) or "info"
	if level ~= "info" then
		local ok, msg = pcall(string.format, tostring(fmt), ...)
		log("[VHUDPlus] " .. string.upper(tostring(level)) .. ": " .. tostring(ok and msg or fmt))
	end
end

local COLOR_TABLE = {
	{ "white", "FFFFFF" }, { "light_yellow", "F2F250" }, { "light_orange", "F2C24E" }, { "light_red", "E55858" },
	{ "light_purple", "CC55CC" }, { "light_green", "00FF00" }, { "light_blue", "00FFFF" }, { "light_gray", "BABABA" },
	{ "yellow", "FFFF00" }, { "orange", "FFA500" }, { "red", "FF0000" }, { "purple", "800080" },
	{ "green", "008000" }, { "blue", "0000FF" }, { "gray", "808080" }, { "black", "000000" },
	{ "debuff", "FF7575" }, { "team", "75FF75" }, { "rainbow" },
}
local colors = {}
for _, c in ipairs(COLOR_TABLE) do
	colors[c[1]] = c[2] and Color(c[2])
end

local function rainbow(frequency)
	local r = Application:time() * 360 * (frequency or 1)
	return Color((1 + math.sin(r)) / 2, (1 + math.sin(r + 120)) / 2, (1 + math.sin(r + 240)) / 2)
end

function VHP:getColor(name, frequency)
	if name == "rainbow" then
		return rainbow(frequency)
	end
	return colors[name]
end

local CHARACTER_NAMES = {
	civilian = { default = "wolfhud_enemy_civilian" },
	civilian_female = { default = "wolfhud_enemy_civilian" },
	civilian_mariachi = { default = "wolfhud_enemy_mariachi" },
	captain = { default = "wolfhud_enemy_civilian" },
	civilian_no_penalty = { default = "wolfhud_enemy_civilian" },
	gangster = { default = "wolfhud_enemy_gangster" },
	triad = { default = "wolfhud_enemy_triad" },
	biker = { default = "wolfhud_enemy_biker" },
	biker_escape = { default = "wolfhud_enemy_biker" },
	bolivian_indoors = { default = "wolfhud_enemy_bolivian_security" },
	bolivian_indoors_mex = { default = "wolfhud_enemy_bolivian_security_mex" },
	bolivian = { default = "wolfhud_enemy_bolivian_thug" },
	mobster = { default = "wolfhud_enemy_mobster" },
	security = { default = "wolfhud_enemy_security" },
	deathvox_lmgdozer = { default = "wolfhud_enemy_tank" },
	deathvox_medicdozer = { default = "wolfhud_enemy_tank_medic" },
	deathvox_cloaker = { default = "wolfhud_enemy_spooc" },
	deathvox_taser = { default = "wolfhud_enemy_taser" },
	deathvox_shield = { default = "wolfhud_enemy_shield" },
	deathvox_sniper = { default = "wolfhud_enemy_sniper" },
	deathvox_medic = { default = "wolfhud_enemy_medic" },
	deathvox_grenadier = { default = "wolfhud_enemy_boom" },
	deathvox_guard = { default = "wolfhud_enemy_security" },
}

function VHP:getCharacterName(character_id, to_upper)
	local names = CHARACTER_NAMES[character_id]
	if not names then
		return character_id or "UNKNOWN"
	end
	local name_id = names[managers.job and managers.job:current_level_id() or "default"] or names.default
	return to_upper and managers.localization:to_upper_text(name_id) or managers.localization:text(name_id)
end

function VHP.damage_source(attacker, resolve_minions)
	if attacker:in_slot(2) or attacker:in_slot(3) or attacker:in_slot(5) then
		return attacker
	elseif attacker:in_slot(16) then
		local minion = resolve_minions and managers.gameinfo and managers.gameinfo:get_minions(tostring(attacker:key()))
		if minion then
			return minion.owner and managers.criminals:character_unit_by_peer_id(minion.owner)
		end
		return attacker
	elseif attacker:in_slot(12) then
		return nil
	elseif attacker:in_slot(25) then
		local owner = attacker:base():get_owner_id()
		return owner and managers.criminals:character_unit_by_peer_id(owner)
	end
	local base = attacker:base()
	return base.thrower_unit and base:thrower_unit()
end

function VHP:truncateNameTag(name)
	local truncated = name:gsub("^%b[]", ""):gsub("^%b==", ""):gsub("^%s*(.-)%s*$", "%1")
	if truncated:len() > 0 and name ~= truncated then
		return utf8.char(1031) .. truncated
	end
	return name
end

local function split(path)
	local keys = {}
	for k in path:gmatch("[^.]+") do
		keys[#keys + 1] = k
	end
	return keys
end

local function lookup(root, path)
	for i = 1, #path do
		root = root[path[i]]
	end
	return root
end

local function parse_cond(s)
	if not s then
		return nil
	end
	local reqs = {}
	for part in s:gmatch("[^&%s]+") do
		local neg, path, rest = part:match("^(!?)([%w_.]+)(.*)$")
		local req = { path = split(path), neg = neg == "!" }
		if rest:sub(1, 2) == "==" then
			local v = rest:sub(3)
			req.equal = tonumber(v) or v
		elseif rest ~= "" then
			local lo, hi = rest:match("^%[(.-),(.-)%]$")
			req.min, req.max = tonumber(lo), tonumber(hi)
		end
		reqs[#reqs + 1] = req
	end
	return reqs
end

local function passes(reqs)
	if reqs then
		for i = 1, #reqs do
			local req = reqs[i]
			local a = lookup(VHP.settings, req.path)
			if req.equal ~= nil then
				if a ~= req.equal then
					return false
				end
			elseif type(a) == "boolean" then
				if a == req.neg then
					return false
				end
			elseif type(a) == "number" and (a < (req.min or a) or a > (req.max or a)) then
				return false
			end
		end
	end
	return true
end

local menus = {}
local nodes_by_id = {}
local defaults = {}

local function set_default(path, value)
	local t = defaults
	for k = 1, #path - 1 do
		local key = path[k]
		t[key] = t[key] or {}
		t = t[key]
	end
	t[path[#path]] = value
end

local function compile(rows, menu_id, parent_id)
	local menu = { id = menu_id, parent = parent_id, items = {} }
	menus[#menus + 1] = menu
	for _, row in ipairs(rows) do
		local kind = row[1]
		local node = { kind = kind }
		if type(kind) == "number" then
			node.kind, node.size = "divider", kind
		elseif kind == "menu" then
			local name = row.name or row[2]
			node.menu_id = "wolfhud_" .. row[2] .. "_options_menu"
			node.name_id = "wolfhud_" .. name .. "_options_name"
			node.desc_id = "wolfhud_" .. name .. "_options_help"
			compile(row[3], node.menu_id, menu_id)
		elseif kind == "button" then
			node.name_id = "wolfhud_" .. row[2] .. "_title"
			node.desc_id = "wolfhud_" .. row[2] .. "_desc"
			node.clbk = row.clbk
		else
			node.path = split(row[2])
			node.default = row[3]
			set_default(node.path, row[3])
			if row.hidden then
				node = nil
			else
				node.name_id = "wolfhud_" .. row[4] .. "_title"
				node.desc_id = row.desc or ("wolfhud_" .. row[4] .. "_desc")
				if kind == "slider" then
					node.min, node.max, node.step = row[5], row[6], row[7]
				elseif kind == "choice" then
					node.list = row[5]
				end
				node.rainbow = row.rainbow
				node.inv = row.inv
				node.vis = parse_cond(row.vis or row.when)
				node.en = parse_cond(row.en or row.when)
				node.id = menu_id .. "_" .. node.name_id .. "_" .. kind
				nodes_by_id[node.id] = node
			end
		end
		menu.items[#menu.items + 1] = node
	end
end

local function assign(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			dst[k] = type(dst[k]) == "table" and dst[k] or {}
			assign(dst[k], v)
		else
			dst[k] = v
		end
	end
end

local function merge_saved(dst, src)
	local clean = true
	for k, v in pairs(src) do
		local cur = dst[k]
		if type(cur) ~= type(v) then
			clean = false
		elseif type(v) == "table" then
			clean = merge_saved(cur, v) and clean
		else
			dst[k] = v
		end
	end
	return clean
end

local function validate_colors()
	for _, node in pairs(nodes_by_id) do
		if node.kind == "color" then
			local value = lookup(VHP.settings, node.path)
			if not colors[value] and value ~= "rainbow" then
				local t = lookup(VHP.settings, { unpack(node.path, 1, #node.path - 1) })
				t[node.path[#node.path]] = node.default
			end
		end
	end
end

function VHP:Reset()
	assign(self.settings, defaults)
	assign(self.settings, self.hidden_defaults)
end

function VHP:Save()
	local f = io.open(SETTINGS_FILE, "w+")
	if f then
		f:write(json.encode(self.settings))
		f:close()
	end
end

function VHP:Load()
	local f = io.open(SETTINGS_FILE, "r")
	if not f then
		return
	end
	local saved = json.decode(f:read("*all"))
	f:close()
	if type(saved) ~= "table" or not merge_saved(self.settings, saved) then
		self:Save()
	end
	validate_colors()
end

function VHP:setSetting(path, value)
	local t = lookup(self.settings, { unpack(path, 1, #path - 1) })
	local key = path[#path]
	if t and type(t[key]) == type(value) then
		t[key] = value
		return true
	end
end

local function apply_hudlist(path, value)
	local list, category, option = path[2], path[3], path[#path]
	if list == "BUFF_LIST" and category ~= "show_buffs" then
		managers.hud:change_bufflist_setting(option, value)
	elseif list == "RIGHT_LIST" and category == "SHOW_PICKUP_CATEGORIES" then
		managers.hud:change_pickuplist_setting(option, value)
	else
		managers.hud:change_list_setting_new(option, value)
	end
end

local APPLIERS = {
	CustomHUD = function(path, value)
		if managers.hud.change_hud_setting then
			managers.hud:change_hud_setting(path[2], { unpack(path, 3) }, value)
		end
	end,
	HUDList = function(path, value)
		if HUDListManager then
			apply_hudlist(path, value)
		end
	end,
	EnemyHealthbar = function(path, value)
		if managers.hud.change_enemyhealthbar_setting then
			managers.hud:change_enemyhealthbar_setting(path[#path], value)
		end
	end,
	TabStats = function(path, value)
		if managers.hud.change_tabstats_setting then
			managers.hud:change_tabstats_setting(path[#path], value)
		end
	end,
	DrivingHUD = function(path, value)
		if managers.hud.change_drivinghud_setting then
			managers.hud:change_drivinghud_setting(path[#path], value)
		end
	end,
	GADGETS = function(path, value)
		if WeaponGadgetBase and WeaponGadgetBase.update_theme_setting and #path >= 5 then
			WeaponGadgetBase.update_theme_setting(path[2], path[3], path[4], path[5], value)
		end
	end,
}

local function apply(node, value)
	local applier = APPLIERS[node.path[1]]
	if applier and managers.hud then
		applier(node.path, VHP:getColor(value) or value)
	end
end

local function item_value(node)
	local value = lookup(VHP.settings, node.path)
	if node.kind == "toggle" then
		if node.inv then
			value = not value
		end
		return value and "on" or "off"
	end
	return value
end

local function refresh_enabled(items)
	for _, item in pairs(items) do
		local node = item._vhp
		if node then
			item:set_enabled(passes(node.en))
		end
	end
end

local settings_changed = false

local function register_callbacks()
	MenuCallbackHandler[CHANGED_CLBK] = function(self, item)
		local node = nodes_by_id[item:name()]
		local value = item:value()
		if node.kind == "toggle" then
			value = value == "on"
			if node.inv then
				value = not value
			end
		end
		if lookup(VHP.settings, node.path) ~= value and VHP:setSetting(node.path, value) then
			settings_changed = true
			apply(node, value)
		end
		local gui = item:parameters().gui_node
		if gui then
			if item._type ~= "slider" then
				gui:refresh_gui(gui.node)
				gui:highlight_item(item, true)
			end
			for _, row in pairs(gui.row_items) do
				local other = row.item
				if other ~= item and other._vhp then
					other:set_enabled(passes(other._vhp.en))
					gui:reload_item(other)
				end
			end
		end
	end

	MenuCallbackHandler.vhp_visible = function(self, item)
		return passes(item._vhp.vis)
	end

	MenuCallbackHandler.vhp_enabled = function(item)
		return passes(item._vhp.en)
	end

	MenuCallbackHandler.vhp_back = function()
		if settings_changed then
			settings_changed = false
			VHP:Save()
		end
	end

	MenuCallbackHandler.vhp_focus = function(node, focus)
		if focus then
			refresh_enabled(node._items)
		end
	end

	MenuCallbackHandler.wolfhud_reset_clbk = function()
		QuickMenu:new(managers.localization:text("wolfhud_reset_options_title"), managers.localization:text("wolfhud_reset_options_confirm"), {
			{
				text = managers.localization:text("dialog_yes"),
				callback = function()
					VHP:Reset()
					for _, node in pairs(nodes_by_id) do
						local value = lookup(VHP.settings, node.path)
						apply(node, value)
						if node.item then
							node.item:set_value(item_value(node))
						end
					end
					managers.viewport:resolution_changed()
					settings_changed = true
				end,
			},
			{ text = managers.localization:text("dialog_no"), is_cancel_button = true },
		}, true)
	end
	end

local function color_options(node)
	local options = {}
	for _, c in ipairs(COLOR_TABLE) do
		local name = c[1]
		if node.rainbow or name ~= "rainbow" then
			local text = managers.localization:text("wolfhud_colors_" .. name)
			if text:lower():find("error") then
				text = name:upper()
			end
			local option = { _meta = "option", text_id = text, value = name, localize = false, color = colors[name] }
			if name == "rainbow" then
				local hues = { Color("FE0E31"), Color("FB9413"), Color("F7F90F"), Color("3BC529"), Color("00FFFF"), Color("475DE7"), Color("B444E4"), Color("F46FE6") }
				option.color = hues[1]
				for k = 0, text:len() do
					option["color" .. k] = hues[k % #hues + 1]
					option["color_start" .. k] = k
					option["color_stop" .. k] = k + 1
				end
			end
			options[#options + 1] = option
		end
	end
	return options
end

local function add_item(menu_id, node, priority)
	local callback = CHANGED_CLBK
	local item
	if node.kind == "divider" then
		MenuHelper:AddDivider({ id = menu_id .. "_divider_" .. priority, size = node.size, menu_id = menu_id, priority = priority })
		return
	elseif node.kind == "menu" then
		return
	elseif node.kind == "button" then
		item = MenuHelper:AddButton({ id = menu_id .. "_" .. node.name_id .. "_button", title = node.name_id, desc = node.desc_id, callback = node.clbk, menu_id = menu_id, priority = priority, disabled_color = GREY })
	elseif node.kind == "toggle" then
		item = MenuHelper:AddToggle({ id = node.id, title = node.name_id, desc = node.desc_id, callback = callback, value = item_value(node) == "on", menu_id = menu_id, priority = priority, disabled_color = GREY })
	elseif node.kind == "slider" then
		item = MenuHelper:AddSlider({ id = node.id, title = node.name_id, desc = node.desc_id, callback = callback, value = item_value(node), min = node.min, max = node.max, step = node.step, show_value = true, menu_id = menu_id, priority = priority, disabled_color = GREY })
	elseif node.kind == "choice" then
		item = MenuHelper:AddMultipleChoice({ id = node.id, title = node.name_id, desc = node.desc_id, callback = callback, items = node.list, value = item_value(node), menu_id = menu_id, priority = priority })
	else
		local menu = MenuHelper:GetMenu(menu_id)
		local data = color_options(node)
		data.type = "MenuItemMultiChoice"
		item = menu:create_item(data, { name = node.id, text_id = node.name_id, help_id = node.desc_id, callback = callback, filter = true })
		item._priority = priority
		item:set_value(item_value(node))
		menu._items_list = menu._items_list or {}
		table.insert(menu._items_list, item)
	end
	if node.path then
		item._vhp = node
		item._visible_callback_name_list = { "vhp_visible" }
		item._enabled_callback_name_list = { "vhp_enabled" }
		node.item = item
	end
end

Hooks:Add("MenuManagerSetupCustomMenus", "VHUDPlus_SetupMenus", function()
	register_callbacks()
	for _, menu in ipairs(menus) do
		MenuHelper:NewMenu(menu.id)
	end
end)

Hooks:Add("MenuManagerPopulateCustomMenus", "VHUDPlus_PopulateMenus", function()
	for _, menu in ipairs(menus) do
		local count = #menu.items
		for i, node in ipairs(menu.items) do
			add_item(menu.id, node, count - i)
		end
	end
end)

Hooks:Add("MenuManagerBuildCustomMenus", "VHUDPlus_BuildMenus", function(menu_manager, nodes)
	local blt_root = BLT and BLT.Mods.Constants:LuaModOptionsMenuID() or "blt_options"
	for _, menu in ipairs(menus) do
		nodes[menu.id] = MenuHelper:BuildMenu(menu.id, { back_callback = "vhp_back", focus_changed_callback = "vhp_focus" })
	end
	MenuHelper:AddMenuItem(nodes[blt_root], ROOT_MENU, "wolfhud_options_name", "wolfhud_options_help", 3)
	for _, menu in ipairs(menus) do
		for i, node in ipairs(menu.items) do
			if node.menu_id then
				MenuHelper:AddMenuItem(nodes[menu.id], node.menu_id, node.name_id, node.desc_id, i)
			end
		end
	end
end)

Hooks:Add("LocalizationManagerPostInit", "VHUDPlus_Localization", function(loc)
	loc:load_localization_file(VHP.mod_path .. "loc/english.json")
	local s = VHP.settings
	local strings = { cash_sign = "$" }
	if s.MISCHUD.MASK_INSTRUCT then
		strings.hud_instruct_mask_on = ""
	end
	if s.HUDSuspicion.SHOW_PERCENTAGE then
		strings.hud_suspicion_detected = ""
	end
	if s.SkipIt.SKIP_BLACKSCREEN then
		strings.hud_skip_blackscreen = ""
	end
	if LobbySettings then
		strings.menu_cn_premium_buy_fee_short = ""
	end
	local add_value, blank = not s.INTERACTION.HIDEBAGVALUE, not s.INTERACTION.HIDEINTERACTIONINSTRUCTIONS
	for _, data in pairs(tweak_data.interaction) do
		if type(data) == "table" and data.text_id and not data.verify_owner then
			if add_value then
				strings[data.text_id] = loc:text(data.text_id, { BTN_INTERACT = "$BTN_INTERACT" }) .. "$VALUE"
			end
			if blank then
				strings[data.text_id] = ""
			end
		end
	end
	loc:add_localized_strings(strings)
end)

local textures = VHP.mod_path .. "assets/guis/textures/"
for _, name in pairs(file.GetFiles(textures)) do
	DB:create_entry(Idstring("texture"), Idstring("assets/guis/textures/" .. name:gsub("%.texture$", "")), textures .. name)
end

dofile(VHP.mod_path .. "lua/Options.lua")
compile(VHP.options, ROOT_MENU)
VHP:Reset()
VHP:Load()
