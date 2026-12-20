

if not _G.HeistRunTimes then
	dofile(ModPath .. "lua/core.lua")
end

local H = _G.HeistRunTimes

local function try(fn, ...)
	local ok, result = pcall(fn, ...)

	return ok and result or nil
end

local function job_name(job_id)
	local job = tweak_data.narrative and tweak_data.narrative.jobs and tweak_data.narrative.jobs[job_id]
	local name = job and job.name_id and try(managers.localization.text, managers.localization, job.name_id)

	return name or tostring(job_id)
end

local function collect_xp(state, params)
	if state._success ~= true or not managers.experience then
		return nil
	end

	local get = state._get_xp_dissected and function(...) return state:_get_xp_dissected(...) end
		or function(...) return managers.experience:get_xp_dissected(...) end
	local ok, total, dissection = pcall(get, state._success, params and params.num_winners, params and params.personal_win)

	if not ok or type(total) ~= "number" or type(dissection) ~= "table" then
		return nil
	end

	local xp = H.xp_from_dissection(total, dissection, H.loot_xp)

	pcall(H.split_skill_xp, xp)

	return xp
end

local function collect_bags()
	local loot = managers.loot
	local amount = loot and try(loot.get_secured_bags_amount, loot)

	return tonumber(amount) or 0
end

local function collect_ghost(state)
	local job = managers.job
	local active = try(job.get_ghost_bonus, job) or 0
	local earned = 0

	local whisper = managers.groupai and managers.groupai:state() and managers.groupai:state():whisper_mode()
	local agb = job._global and job._global.accumulated_ghost_bonus

	if state._success == true and whisper and agb and agb.job_id == job:current_job_id()
		and job:current_job_id() ~= "chill" and try(job.stage_success, job) then
		local stage_data = try(job.current_stage_data, job)
		local level_data = try(job.current_level_data, job)
		local stage_ghost = agb[job:current_stage()]

		if not (stage_ghost and (stage_ghost.stage_success or stage_ghost.level_id ~= job:current_level_id())) then
			earned = stage_data and stage_data.ghost_bonus or level_data and level_data.ghost_bonus
				or tweak_data.narrative.DEFAULT_GHOST_BONUS or 0
		end
	end

	return tonumber(active) or 0, tonumber(earned) or 0
end

local function collect(state, params)
	local job = managers.job

	if not job or not job:has_active_job() then
		return nil
	end

	if managers.crime_spree and try(managers.crime_spree.is_active, managers.crime_spree) then
		return nil
	end

	local job_id = job:current_real_job_id() or job:current_job_id()

	if not job_id or job_id == "safehouse" or job:current_job_id() == "safehouse" then
		return nil
	end

	local session = managers.network and managers.network:session()
	local ok, ghost_active, ghost_earned = pcall(collect_ghost, state)

	return {
		ghost_bonus = ok and ghost_active or nil,
		ghost_earned = ok and ghost_earned or nil,
		job_id = job_id,
		job_name = job_name(job_id),
		level_id = job:current_level_id(),
		stage = job:current_stage() or 1,
		last_stage = job:on_last_stage(),
		success = state._success == true,
		time = managers.game_play_central and managers.game_play_central:get_heist_timer() or 0,
		difficulty = Global.game_settings and Global.game_settings.difficulty,
		one_down = Global.game_settings and Global.game_settings.one_down or false,
		from_start = managers.statistics and managers.statistics:started_session_from_beginning() and true or false,
		stealth = managers.groupai and managers.groupai:state() and managers.groupai:state():whisper_mode() and true or false,
		players = session and try(session.amount_of_players, session) or nil,
		xp = collect_xp(state, params),
		bags = state._success == true and collect_bags() or nil,
		date = os and os.date and try(os.date, "%Y-%m-%d %H:%M") or "?"
	}
end

local function feed(text)
	if managers.chat and ChatManager then
		pcall(managers.chat.feed_system_message, managers.chat, ChatManager.GAME, text)
	end

	H.log(text)
end

local function announce_day(info, day)
	local text = string.format("%s day %s done in %s", info.job_name, tostring(day.stage), H.format_time(day.time))

	if day.bags then
		text = text .. string.format(" (%d bags)", day.bags)
	end
	local best = H.best_day(info.job_id, info.difficulty, info.one_down, day.stage, day.level_id)

	if best then
		text = text .. (day.time < best and " - new best for this day!" or (" - best: " .. H.format_time(best)))
	end

	feed(text)
end

local function announce(run, result)
	local text = string.format("%s completed in %s (%s)", run.job_name, H.format_time(run.total), H.run_settings_text(run))
	local days = H.days_text(run)

	if run.dropped_in then
		text = text .. " - not counted for records (you didn't play it from the start)"
	elseif result.new_overall then
		text = text .. " - NEW RECORD for this contract!"
	elseif result.new_best then
		text = text .. " - new best on this difficulty!"
	elseif result.previous_best then
		text = text .. " - best: " .. H.format_time(result.previous_best.total)
	end

	local xp_text

	if run.xp then
		xp_text = "XP earned: " .. H.format_xp(run.xp.total)

		local parts = H.xp_part_lines(run.xp, " ")

		if #parts > 0 then
			xp_text = xp_text .. " (" .. table.concat(parts, ", ") .. ")"
		end
	end

	feed(text)

	if days then
		feed("Days: " .. days)
	end

	if run.bags then
		feed("Bags secured: " .. run.bags)
	end

	if xp_text then
		feed(xp_text)
	end
end

ModKit.on_heist_end("HeistRunTimes", function(state, ending)
	local info = collect(state, ending.params)

	if not info then
		return
	end

	local run, result, day = H.on_day_finished(info)

	if run then
		announce(run, result)
	elseif day then
		announce_day(info, day)
	end
end, "before")
