if not rawget(_G, "RecentPlayers") then
	dofile(ModPath .. "lua/core.lua")
end

local RP = _G.RecentPlayers

if RP.menu_hooked then
	return
end

RP.menu_hooked = true

local function banned(id)
	return managers.ban_list and managers.ban_list:banned(id)
end

local function details(p)
	local parts = { RP.ago(p.time) }
	local heist = RP.heist_name(p.heist) or p.heist_text

	if heist then
		parts[#parts + 1] = heist
	end

	local count = tonumber(p.count) or 0
	parts[#parts + 1] = count == 1 and "played together once" or ("played together " .. count .. " times")

	if p.platform then
		parts[#parts + 1] = tostring(p.platform) .. " " .. tostring(p.id)
	end

	if p.name_only then
		parts[#parts + 1] = "no Steam ID yet, bannable after you play with them again"
	elseif banned(p.id) then
		parts[#parts + 1] = "BANNED"
	end

	return table.concat(parts, "  |  ")
end

local function add_item(node, params, data_node)
	local item = node:create_item(data_node or {}, params)
	item:set_enabled(params.enabled ~= false)
	node:add_item(item)
end

function RP.modify_node(node)
	node:clean_items()

	if #RP.list == 0 then
		add_item(node, {
			name = "recent_players_empty",
			text_id = "recent_players_empty",
			enabled = false
		})
	end

	for i, p in ipairs(RP.list) do
		local is_banned = banned(p.id)

		add_item(node, {
			name = "recent_player_" .. i,
			text_id = (is_banned and "[BANNED]  " or "") .. tostring(p.name) .. "   (" .. RP.ago(p.time) .. (p.name_only and ", no Steam ID" or "") .. ")",
			localize = false,
			help_id = details(p),
			localize_help = false,
			callback = "recent_players_select",
			recent_player_id = p.id
		})
	end

	if #RP.list > 0 then
		add_item(node, {
			name = "recent_players_divider",
			no_text = true,
			size = 16
		}, {
			type = "MenuItemDivider",
			size = 16,
			no_text = true
		})

		add_item(node, {
			name = "recent_players_clear",
			text_id = "recent_players_clear",
			help_id = "recent_players_clear_desc",
			callback = "recent_players_clear"
		})
	end

	MenuInitiatorBase.add_back_button(MenuInitiatorBase, node)

	return node
end

local function refresh()
	local menu = managers.menu and managers.menu:active_menu()

	if menu and menu.logic then
		menu.logic:refresh_node()
	end
end

local function steam_id(id)
	return type(id) == "string" and id:match("^7656119%d%d%d%d%d%d%d%d%d%d$") ~= nil
end

local function view_profile(id)
	local url = "https://steamcommunity.com/profiles/" .. id .. "/"
	local account = managers.network and managers.network.account

	if not (account and pcall(account.overlay_activate, account, "url", url)) and Steam and Steam.overlay_activate then
		pcall(Steam.overlay_activate, Steam, "url", url)
	end
end

local function confirm(title, text, on_yes)
	managers.system_menu:show({
		title = title,
		text = text,
		button_list = {
			{ text = managers.localization:text("dialog_yes"), callback_func = on_yes },
			{ text = managers.localization:text("dialog_no"), cancel_button = true }
		}
	})
end

Hooks:Add("MenuManagerInitialize", "RecentPlayers_init", function()
	MenuCallbackHandler.recent_players_select = function(self, item)
		local id = item:parameters().recent_player_id
		local _, p = RP.find(id)

		if not p then
			return
		end

		local loc = managers.localization

		if p.name_only then
			managers.system_menu:show({
				title = tostring(p.name),
				text = "This player comes from your old heist statistics, which saved names but no Steam IDs, so they can't be banned yet. The next time you play with someone named " .. tostring(p.name) .. ", their Steam ID is added and you can ban them here.",
				button_list = { { text = loc:text("dialog_ok"), cancel_button = true } }
			})
		else
			local is_banned = banned(id)
			local buttons = {}

			if steam_id(id) then
				buttons[#buttons + 1] = {
					text = "View profile",
					callback_func = function()
						view_profile(id)
					end
				}
			end

			buttons[#buttons + 1] = {
				text = is_banned and "Unban" or "Ban",
				callback_func = function()
					if is_banned then
						managers.ban_list:unban(id)
					else
						managers.ban_list:ban(id, p.name)
					end

					pcall(managers.savefile.save_progress, managers.savefile)
					refresh()
				end
			}
			buttons[#buttons + 1] = { text = loc:text("dialog_cancel"), cancel_button = true }

			managers.system_menu:show({
				title = tostring(p.name),
				text = details(p),
				button_list = buttons
			})
		end
	end

	MenuCallbackHandler.recent_players_clear = function(self, item)
		confirm(managers.localization:text("recent_players_clear"), managers.localization:text("recent_players_clear_desc"), function()
			RP.list = {}
			RP.save()
			refresh()
		end)
	end
end)

ModKit.menu({
	id = "recent_players_menu",
	title = "Recent Players",
	desc = "Players you played with recently. Select one to view their Steam profile or ban/unban them.",
	strings = {
		recent_players_empty = "No players yet",
		recent_players_clear = "Clear list",
		recent_players_clear_desc = "Forget every player in this list. The ban list is not changed."
	},
	on_build = function(node)
		node:parameters().modifier = { RP.modify_node }
		node:parameters().refresh = { RP.modify_node }
	end
})
