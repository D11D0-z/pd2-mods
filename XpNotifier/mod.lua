local previous_total_xp = 0
local previous_base_xp = 0
local have_previous = false
local warned_missing = false

local function some_manager_is_missing()

	local is_missing = not managers
		or not managers.network
		or not managers.network:session()
		or not managers.experience
		or not managers.hud
		or not managers.hud._hud_hint

	if is_missing and not warned_missing then
		warned_missing = true
		log("[XpNotifier] A required manager is missing, skipping XP notifications")
	end

	return is_missing
end

local function is_crime_spree()
	return managers.crime_spree and managers.crime_spree:is_active()
end

local function get_current_total_xp()
	local mission_not_failed = true
	local num_alive_players = managers.network:session():amount_of_alive_players()
	local is_not_in_custody = not (Utils and Utils.IsInCustody and Utils:IsInCustody())
	local ok, total, dissection = pcall(managers.experience.get_xp_dissected, managers.experience,
		mission_not_failed, num_alive_players, is_not_in_custody)

	if not ok or type(total) ~= "number" then
		return nil
	end

	return total, type(dissection) == "table" and tonumber(dissection.base) or 0
end

local function xp_string(n)
	if XPNotifier.settings.round_thousands and math.abs(n) >= 1000 then
		local sign = n < 0 and -1 or 1
		return managers.experience:experience_string(sign * math.floor((math.abs(n) + 500) / 1000)) .. "K"
	end

	return managers.experience:experience_string(n)
end

local function job_name()
	local job_id = managers.job and managers.job:current_real_job_id()
	local job = job_id and tweak_data.narrative.jobs[job_id]

	if job and job.name_id and managers.localization then
		return managers.localization:text(job.name_id)
	end

	return tostring(job_id or "unknown job")
end

Hooks:PreHook(ExperienceManager, "mission_xp_award", "xp_notifier_before_xp_increase", function()
	have_previous = false

	if some_manager_is_missing() or is_crime_spree() then
		return
	end

	local total, base = get_current_total_xp()

	if total then
		previous_total_xp, previous_base_xp = total, base
		have_previous = true
	end
end)

Hooks:PostHook(ExperienceManager, "mission_xp_award", "xp_notifier_after_xp_increase", function()

	if not have_previous or some_manager_is_missing() or is_crime_spree() then
		return
	end

	have_previous = false

	local new_total_xp, new_base_xp = get_current_total_xp()

	if not new_total_xp then
		return
	end

	local xp_added = new_total_xp - previous_total_xp
	local base_xp_added = new_base_xp - previous_base_xp

	if xp_added == 0 then
		return
	end

	local settings = XPNotifier.settings
	local parts = { xp_string(xp_added), " XP gained" }

	if settings.show_total then
		parts[#parts + 1] = " (Total XP: " .. xp_string(new_total_xp) .. ")"
	end

	if settings.show_base then
		parts[#parts + 1] = " (Base XP: " .. xp_string(base_xp_added)

		if settings.show_total then
			parts[#parts + 1] = "/" .. xp_string(new_base_xp)
		end

		parts[#parts + 1] = ")"
	end

	managers.hud:show_hint({ text = table.concat(parts) })

	if settings.debug_log then
		log("[XpNotifier] XP added on " .. job_name() .. " by " .. tostring(XPNotifier.source_name or "unknown") .. ": "
			.. xp_added .. "/" .. new_total_xp .. " (Base XP: " .. base_xp_added .. "/" .. new_base_xp .. ")")
	end
end)
