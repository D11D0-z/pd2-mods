function ExperienceManager:get_max_prestige_xp()
	return 23336400
end

Hooks:Add("LocalizationManagerPostInit", "GIAOFIP.loc", function(...)
	LocalizationManager:add_localized_strings({
		menu_GIAOFIP = "Go Infamous automatically on full Infamy Pool",
		allow_overflow = "Keep an extra experience",
		allow_overflow_desc = "Transfer an extra experience to the next Infamy pool.",
		allow_rewards_unlock = "Allow Rewards Unlock",
		allow_rewards_unlock_desc = "The rewards of the new rank will be unlocked automatically. (Only if the rank was raised by overflowing the Infamy pool)",
	})

	if Idstring("russian"):key() == SystemInfo:language():key() then
		LocalizationManager:add_localized_strings({
			allow_overflow = "Сохранять остаток опыта",
			allow_overflow_desc = "Перенос остатка опыта в следующий пул Бесславия.",
			allow_rewards_unlock = "Разрешить получение наград",
			allow_rewards_unlock_desc = "Награды за новый ранг будут открываться автоматически. (Только если ранг был повышен переполнением пула Бесславия)",
		})
	end
end)

if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

_G.GIAOFIP = _G.GIAOFIP or {}
GIAOFIP._mod_path = GIAOFIP._mod_path or ModPath

if not GIAOFIP.settings then
	GIAOFIP.settings = ModKit.settings(SavePath .. "GIAOFIP.json", {
		allow_overflow = true,
		allow_rewards_unlock = true
	})

	ModKit.menu({
		id = "GIAOFIP_options",
		title_id = "menu_GIAOFIP",
		desc_id = "menu_GIAOFIP",
		settings = GIAOFIP.settings,
		items = {
			{ type = "toggle", id = "allow_overflow", key = "allow_overflow", title_id = "allow_overflow", desc_id = "allow_overflow_desc" },
			{ type = "toggle", id = "allow_rewards_unlock", key = "allow_rewards_unlock", title_id = "allow_rewards_unlock", desc_id = "allow_rewards_unlock_desc" }
		}
	})
end

local function increase_infamous_with_prestige_overflow()
	local rank = managers.experience:current_rank() + 1
	local offshore_cost = managers.money:get_infamous_cost(rank)
	local max_rank = type(tweak_data.infamy.ranks) == "table" and #tweak_data.infamy.ranks or tweak_data.infamy.ranks or 500
	if managers.experience:current_level() < 100 or offshore_cost > managers.money:offshore() or max_rank <= managers.experience:current_rank() then
		return false
	end

	managers.experience:set_current_rank(rank)
	managers.experience:set_current_prestige_xp(0)

	if offshore_cost > 0 then
		managers.money:deduct_from_total(managers.money:total(), TelemetryConst.economy_origin.increase_infamous)
		managers.money:deduct_from_offshore(offshore_cost)
	end

	if managers.menu_component then
		managers.menu_component:refresh_player_profile_gui()
	end

	local active_menu = managers.menu and managers.menu:active_menu()
	local logic = active_menu and active_menu.logic
	if logic then
		logic:refresh_node()
		logic:select_item("crimenet")
	end

	managers.savefile:save_progress()
	managers.savefile:save_setting(true)
	managers.menu:post_event("infamous_stinger_generic")

	if GIAOFIP.settings.allow_rewards_unlock then
		for _, item in pairs(tweak_data.infamy.tree) do
			if not managers.infamy:owned(item) and managers.infamy:available(item) then
				managers.infamy:unlock_item(item)
			end
		end
	end

	if type(SystemInfo.distribution) ~= "nil" and SystemInfo:distribution() == Idstring("STEAM") then
		managers.statistics:publish_level_to_steam()
	end

	return true
end

Hooks:PostHook(ExperienceManager, "set_current_prestige_xp", "ExperienceManager.set_current_prestige_xp.add_infamy_on_pool_overflow", function(self, amount)
	if self:get_prestige_xp_percentage_progress() >= 1 then
		local remains = amount - self:get_max_prestige_xp()
		if increase_infamous_with_prestige_overflow() then
			local function go_infamous_multiple_time_no_freeze(o)
				for i = 0, 10 do
					coroutine.yield()
				end

				if GIAOFIP.settings.allow_overflow then
					self:set_current_prestige_xp(remains)
				end
			end

			local active_menu = managers.menu and managers.menu:active_menu()
			local panel = active_menu and active_menu.renderer and active_menu.renderer.ws and active_menu.renderer.ws:panel()
			if panel then
				panel:animate(go_infamous_multiple_time_no_freeze)
			elseif GIAOFIP.settings.allow_overflow then

				DelayedCalls:Add("GIAOFIP_overflow_" .. tostring(remains), 0.5, function()
					self:set_current_prestige_xp(remains)
				end)
			end

		end
	end
end)
