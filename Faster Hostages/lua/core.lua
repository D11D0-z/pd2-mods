if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

FasterHostages = FasterHostages or {}
local FH = FasterHostages

FH.settings = FH.settings or ModKit.settings(SavePath .. "faster_hostages.json", {
	enabled = true,
	max_speed = 18,
	catchup_start = 3,
	catchup_full = 10,
	max_following = 5
})

function FH:active()
	return self.settings.enabled and Network and Network:is_server()
end

FH.vanilla_max_following = FH.vanilla_max_following
	or (tweak_data and tweak_data.player and tweak_data.player.max_nr_following_hostages) or 1

function FH:apply_follow_limit()
	if not (tweak_data and tweak_data.player) then
		return
	end
	local n = math.floor(tonumber(self.settings.max_following) or 5)
	tweak_data.player.max_nr_following_hostages = self.settings.enabled and math.max(1, n) or self.vanilla_max_following
end
FH:apply_follow_limit()

local function following(data)
	local obj = data and data.objective
	return data and data.is_tied and obj and obj.type == "follow" and alive(obj.follow_unit) and obj or nil
end
FH.following = following

local script = RequiredScript

if script == "lib/units/enemies/cop/copmovement" and not FH.hooked_movement then
	FH.hooked_movement = true

	local orig_speed_modifier = CopMovement.speed_modifier
	function CopMovement:speed_modifier(...)
		local mul = self._fh_catchup
		if not mul then
			return orig_speed_modifier(self, ...)
		end
		local final = (orig_speed_modifier(self, ...) or 1) * mul
		return final ~= 1 and final
	end

	local boosted, seen = {}, {}
	ModKit.every("FasterHostages", 0.25, function()
		if not next(boosted) and not FH:active() then
			return
		end

		local gs = managers.groupai and managers.groupai:state()
		if gs and gs.all_player_criminals and FH:active() then
			FH:update_speeds(gs, seen)
		end
		for key, unit in pairs(boosted) do
			if not seen[key] then
				if alive(unit) and unit:movement() then
					unit:movement()._fh_catchup = nil
				end
				boosted[key] = nil
			end
		end
		for key, unit in pairs(seen) do
			boosted[key] = unit
			seen[key] = nil
		end
	end, "game")

	function FH:update_speeds(gs, seen)

		local s = FH.settings
		local max_mul = math.max(1, (tonumber(s.max_speed) or 18) / 10)
		local d0 = (tonumber(s.catchup_start) or 3) * 100
		local d1 = math.max(d0 + 50, (tonumber(s.catchup_full) or 10) * 100)

		for _, record in pairs(gs:all_player_criminals() or {}) do
			local owner = record.unit
			local list = alive(owner) and gs:get_following_hostages(owner)
			if list then
				for _, hostage in pairs(list) do
					if alive(hostage) and hostage:movement() then
						local dis = mvector3.distance(hostage:movement():m_pos(), owner:movement():m_pos())
						local k = math.clamp((dis - d0) / (d1 - d0), 0, 1)
						hostage:movement()._fh_catchup = k > 0 and math.lerp(1, max_mul, k) or nil
						seen[hostage:key()] = hostage
					end
				end
			end
		end
	end

elseif script == "lib/units/civilians/civilianbrain" and not FH.hooked_brain then
	FH.hooked_brain = true

	local orig_search = CivilianBrain.search_for_path
	function CivilianBrain:search_for_path(search_id, to_pos, prio, ...)
		if not prio and FH:active() and following(self._logic_data) then
			prio = 5
		end
		return orig_search(self, search_id, to_pos, prio, ...)
	end

elseif script == "lib/units/civilians/logics/civilianlogictravel" and not FH.hooked_travel then
	FH.hooked_travel = true

	local info = debug.getinfo(CivilianLogicTravel.update, "S")
	local update_replaced = info and info.source and info.source:lower():find("mods[/\\]") ~= nil

	local function all_vectors(path)
		for i = 1, #path do
			if type(path[i]) ~= "userdata" or path[i].x == nil then
				return false
			end
		end
		return true
	end

	local function travel_update(data)
		local obj = following(data)
		local my_data = obj and data.internal_data
		if not my_data or not FH:active() then
			return
		end

		if my_data.advancing or my_data.processing_advance_path or my_data.processing_coarse_path
			or my_data.has_old_action or my_data.old_action_advancing then
			return
		end

		local path = my_data.advance_path
		if path and update_replaced and my_data.fh_optimized ~= path and #path > 2 and all_vectors(path)
			and CivilianLogicTravel._optimize_path then
			local ok, new_path = pcall(CivilianLogicTravel._optimize_path, path)
			if ok and new_path then
				my_data.advance_path = new_path
				my_data.fh_optimized = new_path
			else
				my_data.fh_optimized = path
			end
			return
		end

		local coarse = my_data.coarse_path
		if not path and coarse and (my_data.coarse_path_index or 0) >= #coarse then
			local owner = obj.follow_unit
			local dis = mvector3.distance(data.m_pos, owner:movement():m_pos())
			if dis > (obj.distance or 175) + 50 then
				local tracker = owner:movement():nav_tracker()
				obj.nav_seg = tracker and tracker:nav_segment() or obj.nav_seg
				obj.in_place = nil
				my_data.coarse_path = nil
				my_data.coarse_path_index = nil
				my_data.going_to_index = nil
			end
		end
	end

	local travel_update_original = CivilianLogicTravel.update

	function CivilianLogicTravel.update(data, ...)
		travel_update(data)

		return travel_update_original(data, ...)
	end

elseif script == "lib/managers/menumanager" and not FH.hooked_menu then
	FH.hooked_menu = true

	ModKit.menu({
		id = "fasterhostages_menu",
		title = "Faster Hostages",
		desc = "Make following hostages keep up with you.",
		settings = FH.settings,
		on_change = function()
			FH:apply_follow_limit()
		end,
		items = {
			{ type = "toggle", id = "fh_enabled", key = "enabled", title = "Enabled", desc = "Turn all of the mod's changes on or off. Only works when you host or play solo." },
			{ type = "slider", id = "fh_follow", key = "max_following", min = 1, max = 10, round = true, title = "Max Following Hostages", desc = "How many hostages can follow you at once. Vanilla: 1. Default: 5. Host or solo only." },
			{ type = "slider", id = "fh_max", key = "max_speed", min = 10, max = 25, round = true, title = "Catch-up Speed (x0.1)", desc = "How fast a hostage moves when it's far behind you. 18 = 1.8x normal. Default: 18." },
			{ type = "slider", id = "fh_start", key = "catchup_start", min = 1, max = 10, round = true, title = "Catch-up Starts At (m)", desc = "Hostages closer than this walk at normal speed. Default: 3." },
			{ type = "slider", id = "fh_full", key = "catchup_full", min = 4, max = 25, round = true, title = "Full Speed At (m)", desc = "Hostages this far behind or more move at full catch-up speed. Default: 10." }
		}
	})
end
