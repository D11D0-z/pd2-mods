if rawget(_G, "CivDetectLog") then
	return
end

local STUCK_AFTER = 4
local LOG_PATH = "logs/civ_detection.log"

local L = { civs = {}, count = 0 }
CivDetectLog = L

local file
local react_names

local function now()
	local tm = TimerManager and TimerManager:game()

	return tm and tm:time() or 0
end

local function write(line)
	if not file then
		file = io.open(LOG_PATH, "a")

		if not file then
			return
		end

		file:write(string.format("\n==== %s level %s ====\n", os.date("%Y-%m-%d %H:%M:%S"), tostring(FixesMerge.level_id())))
	end

	file:write(string.format("[%8.2f] %s\n", now(), line))
	file:flush()
end

L.write = write

local function react_name(r)
	if not react_names then
		react_names = {}

		for k, v in pairs(AIAttentionObject or {}) do
			if type(k) == "string" and type(v) == "number" and k:sub(1, 6) == "REACT_" and k ~= "REACT_MIN" and k ~= "REACT_MAX" then
				react_names[v] = k:sub(7):lower()
			end
		end
	end

	return r and (react_names[r] or tostring(r)) or "nil"
end

local function is_civ(unit)
	local enemy = managers.enemy

	return enemy and enemy.is_civilian and enemy:is_civilian(unit) or false
end

local function label(unit)
	if not alive(unit) then
		return "dead"
	end

	local base = unit:base()

	if base and base.is_local_player then
		return "local"
	end

	if base and base.is_husk_player then
		local session = managers.network:session()
		local peer = session and session:peer_by_unit(unit)

		return peer and ("peer" .. peer:id()) or "husk"
	end

	return tostring(base and base._tweak_table or "unit")
end

local function record(unit)
	local key = unit:key()
	local rec = L.civs[key]

	if not rec then
		L.count = L.count + 1
		rec = { id = string.format("civ%d(%s)", L.count, label(unit)), unit = unit, p = {} }
		L.civs[key] = rec
	end

	return rec
end

function L.note(key, text)
	local rec = L.civs[key]

	if rec then
		write(rec.id .. " " .. text)
	end
end

local function dis(a, b)
	if not alive(a) or not alive(b) then
		return -1
	end

	return mvector3.distance(a:position(), b:position())
end

local function state_str(unit)
	local brain = unit:brain()
	local data = brain and brain._logic_data
	local mov = unit:movement()
	local parts = { "logic=" .. tostring(brain and brain._current_logic_name), "cool=" .. tostring(mov and mov:cool()) }
	local obj = data and data.objective

	if obj then
		local action = type(obj.action) == "table" and obj.action.variant
		parts[#parts + 1] = "obj=" .. tostring(obj.type) .. (action and ("/" .. tostring(action)) or "") .. (obj.interrupt_dis and ("@" .. tostring(obj.interrupt_dis)) or "") .. (obj.is_default and "(default)" or "")
	else
		parts[#parts + 1] = "obj=none"
	end

	local internal = data and data.internal_data

	if internal and internal.acting then
		parts[#parts + 1] = "acting"
	end

	local anim = unit:anim_data()

	if anim then
		if anim.act then
			parts[#parts + 1] = "anim_act"
		end

		if anim.act_idle then
			parts[#parts + 1] = "anim_act_idle"
		end
	end

	if data and data.is_tied then
		parts[#parts + 1] = "tied"
	end

	if brain and brain._ignore_suspicion then
		parts[#parts + 1] = "ignore_suspicion"
	end

	return table.concat(parts, " ")
end

local function att_str(data, player_key)
	local att = data and data.detected_attention_objects and data.detected_attention_objects[player_key]

	if not att then
		return "player_att=none"
	end

	local t = now()
	local settings = att.settings or {}

	return string.format("player_att[%s react=%s ident=%s verified=%s dis=%.0f pause=%s stare=%s]", tostring(settings.id), react_name(settings.reaction), tostring(att.identified), tostring(att.verified), att.dis or -1, att.pause_expire_t and string.format("%.1f", att.pause_expire_t - t) or "-", att.stare_expire_t and string.format("%.1f", att.stare_expire_t - t) or "-")
end

local function att_list(data)
	local out = {}

	for _, a in pairs(data and data.detected_attention_objects or {}) do
		if a.identified then
			out[#out + 1] = string.format("%s:%s:%.0f", label(a.unit), react_name(a.reaction or a.settings and a.settings.reaction), a.dis or -1)
		end
	end

	local cur = data and data.attention_obj

	return string.format("focus=%s identified={%s}", cur and (label(cur.unit) .. ":" .. react_name(cur.reaction)) or "none", table.concat(out, ","))
end

local function pick_str(probe, player_key)
	local pick = probe.pick

	if pick == nil then
		return "pick=?"
	end

	if pick == false then
		return "pick=none"
	end

	local who = pick.u_key == player_key and "player" or label(pick.unit)
	local scared = probe.pick_r and probe.pick_r >= AIAttentionObject.REACT_SCARED

	return string.format("pick=%s:%s:%.0f%s", who, react_name(probe.pick_r), pick.dis or -1, scared and "(scares)" or "")
end

local function diag(rec, data, probe)
	local t = now()

	for pk, p in pairs(rec.p) do
		if p.phase == "identified" then
			local parts = { pick_str(probe, pk) }

			if probe.allow ~= nil then
				parts[#parts + 1] = "allow_trans=" .. tostring(probe.allow) .. " obj_failed=" .. tostring(probe.failed)
			end

			if probe.alert then
				parts[#parts + 1] = "alert=" .. tostring(probe.alert) .. "x" .. tostring(probe.alert_n) .. " obstructed=" .. tostring(probe.alert_obstructed)
			end

			parts[#parts + 1] = state_str(data.unit)
			parts[#parts + 1] = att_str(data, pk)

			local s = table.concat(parts, " ")

			if s ~= p.last then
				p.last = s
				write(string.format("%s upd %s +%.1fs %s", rec.id, p.who, t - p.t, s))
			end

			p.last_upd = t
		end
	end
end

local function watching(rec)
	for _, p in pairs(rec.p) do
		if p.phase == "identified" then
			return true
		end
	end
end

local function sweep()
	local t = now()

	for key, rec in pairs(L.civs) do
		local unit = rec.unit

		if not alive(unit) then
			write(rec.id .. " unit removed")
			L.civs[key] = nil
		else
			local mov = unit:movement()
			local brain = unit:brain()
			local data = brain and brain._logic_data

			for pk, p in pairs(rec.p) do
				if p.phase == "identified" and not p.stuck and t - p.t >= STUCK_AFTER and mov and mov:cool() then
					p.stuck = true
					write(string.format("%s STUCK %s identified %.1fs ago, still cool; last upd %s; %s; %s; %s", rec.id, p.who, t - p.t, p.last_upd and string.format("%.1fs ago", t - p.last_upd) or "never", state_str(unit), att_str(data, pk), att_list(data)))
				end
			end
		end
	end
end

local function install_logic_hooks()
	if L.installed then
		return
	end

	L.installed = true

	local CLI = rawget(_G, "CivilianLogicIdle")
	local CLB = rawget(_G, "CopLogicBase")
	local cur

	if CLI and CLB then
		local orig_upd = CLI._upd_detection

		CLI._upd_detection = function(data, ...)
			local rec = L.civs[data.key]

			if not rec or not watching(rec) then
				return orig_upd(data, ...)
			end

			local probe = { data = data }
			cur = probe

			orig_upd(data, ...)

			if cur == probe then
				cur = nil
			end

			diag(rec, data, probe)
		end

		local orig_prio = CLI._get_priority_attention

		CLI._get_priority_attention = function(data, ...)
			local a, r = orig_prio(data, ...)

			if cur and cur.data == data and cur.pick == nil then
				cur.pick = a or false
				cur.pick_r = r
			end

			return a, r
		end

		local orig_obstructed = CLB.is_obstructed

		CLB.is_obstructed = function(data, ...)
			local a, b = orig_obstructed(data, ...)

			if cur and cur.data == data and cur.allow == nil then
				cur.allow = a or false
				cur.failed = b or false
			end

			return a, b
		end

		local orig_alert = CLI.on_alert

		CLI.on_alert = function(data, alert, ...)
			if cur and cur.data == data then
				cur.alert = alert and alert[1]
				cur.alert_n = (cur.alert_n or 0) + 1
				cur.in_alert = true
			end

			return orig_alert(data, alert, ...)
		end

		local orig_alert_obstructed = CLB._chk_alert_obstructed

		CLB._chk_alert_obstructed = function(...)
			local r = orig_alert_obstructed(...)

			if cur and cur.in_alert and cur.alert_obstructed == nil then
				cur.alert_obstructed = r and true or false
			end

			return r
		end
	end

	local CB = rawget(_G, "CivilianBrain")

	if CB then
		Hooks:PostHook(CB, "on_cool_state_changed", "CivDetectLog_cool", function(self, state)
			local rec = L.civs[self._unit:key()]

			if rec and not state then
				local p_age = {}

				for _, p in pairs(rec.p) do
					if p.phase == "identified" then
						p_age[#p_age + 1] = string.format("%s +%.1fs", p.who, now() - p.t)
					end
				end

				write(string.format("%s UNCOOL giveaway=%s identified_by=[%s]", rec.id, tostring(self._unit:movement()._coolness_giveaway), table.concat(p_age, ",")))
			end
		end)
	end

	local CopB = rawget(_G, "CopBrain")

	if CopB then
		Hooks:PreHook(CopB, "set_logic", "CivDetectLog_logic", function(self, name)
			local rec = L.civs[self._unit:key()]

			if rec and name ~= self._current_logic_name then
				write(string.format("%s logic %s -> %s", rec.id, tostring(self._current_logic_name), tostring(name)))
			end
		end)
	end

	local GS = rawget(_G, "GroupAIStateBase")

	if GS then
		Hooks:PreHook(GS, "on_criminal_suspicion_progress", "CivDetectLog_groupai", function(self, suspect, observer, status)
			if type(status) == "string" and alive(observer) then
				L.note(observer:key(), "groupai " .. status)
			end
		end)
	end

	if ModKit and ModKit.every then
		ModKit.every("CivDetectLog", 1, sweep, "game")
	end
end

local PM = rawget(_G, "PlayerMovement")

if PM and FixesMerge.once(PM, "fd_log") then
	local orig = PM.on_suspicion

	function PM:on_suspicion(obs, status)
		if not obs or not alive(obs) or not Network:is_server() or not is_civ(obs) then
			return orig(self, obs, status)
		end

		local gs = managers.groupai and managers.groupai:state()

		if not gs or not gs:whisper_mode() then
			return orig(self, obs, status)
		end

		install_logic_hooks()

		local rec = record(obs)
		local player = self._unit
		local pk = player:key()
		local p = rec.p[pk]
		local t = now()
		local line

		if type(status) == "number" then
			if not p or p.phase ~= "notice" then
				line = string.format("notice %s p=%.2f dis=%.0f %s%s", label(player), status, dis(obs, player), state_str(obs), p and p.phase == "identified" and " (was identified)" or "")
				p = { phase = "notice", who = label(player), t = t, peak = status }
				rec.p[pk] = p
			else
				p.peak = math.max(p.peak, status)
			end
		elseif status == true then
			if not p or p.phase ~= "identified" then
				local brain = obs:brain()
				line = string.format("IDENTIFIED %s dis=%.0f %s %s", label(player), dis(obs, player), state_str(obs), att_str(brain and brain._logic_data, pk))
				p = { phase = "identified", who = label(player), t = t, peak = 1 }
				rec.p[pk] = p
			end
		elseif p then
			line = string.format("cleared %s after %.1fs phase=%s peak=%.2f %s", p.who, t - p.t, p.phase, p.peak or 0, state_str(obs))
			rec.p[pk] = nil
		end

		local result = orig(self, obs, status)

		if line then
			local hold = self._fd_hold

			if status == true and hold and hold[obs:key()] then
				line = line .. " [fix holds 99%]"
			end

			write(rec.id .. " " .. line)
		end

		return result
	end
end
