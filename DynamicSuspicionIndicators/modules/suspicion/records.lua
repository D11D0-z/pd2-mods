if not DynamicSuspicionIndicatorsManager then
	return
end
local DI = DynamicSuspicionIndicatorsManager
DI.Records = DI.Records or {}
local R = DI.Records
local G = DI.Game
local alive = G.alive
local U = DI.Units

R.records = R.records or {}
R._smooth = R._smooth or {}
R._smooth_phase = R._smooth_phase or {}
R._alert_flash = R._alert_flash or {}
R._target_alerts = R._target_alerts or {}
R._target_peaks = R._target_peaks or {}
R._prev = R._prev or {}

local FLASH_HOLD_SEC = 1.0
R.TARGET_ALERT_HOLD_SEC = 3.0
local TARGET_ALERT_HOLD_SEC = R.TARGET_ALERT_HOLD_SEC
local TARGET_PEAK_STALE_SEC = 1.0
local FLASH_PROMOTE_P = 0.6
R.RISE_SPEED_MUL = 5
local put_observers = {}
local roles, allowed = {}, {}

-- Record tables are recycled: R.clear() runs every collect (20 Hz host, every frame
-- on clients / while loud), and nothing keeps a record past the frame it is read in.
local free_recs, FREE_MAX = {}, 256

local function _new_rec()
	local n = #free_recs
	if n > 0 then
		local rec = free_recs[n]
		free_recs[n] = nil
		return rec
	end
	return {}
end

local function _wipe(t)
	for f in pairs(t) do
		t[f] = nil
	end
end

local function _key(unit, kind)
	if kind == "obj" then
		return "obj:" .. tostring(unit:key())
	end
	return unit:key()
end

local function _observer_can_hold_target_alert(observer)
	return alive(observer) and not U.pacified(observer)
end

local function _target_marker_expired(marker, now_t, max_age)
	return now_t - marker.t > max_age or not alive(marker.unit) or not _observer_can_hold_target_alert(marker.observer)
end

function R.clear()
	local recs = R.records
	for k, rec in pairs(recs) do
		recs[k] = nil
		if #free_recs < FREE_MAX then
			_wipe(rec)
			free_recs[#free_recs + 1] = rec
		end
	end
	for k in pairs(put_observers) do
		put_observers[k] = nil
	end
end

local function _mark_target_alert(target, observer, now_t)
	if not (alive(target) and _observer_can_hold_target_alert(observer)) then
		return
	end
	local k = _key(target, "obj")
	R._target_alerts[k] = {
		unit = target,
		observer = observer,
		t = now_t or G.now(),
	}
end

function R.put(unit, progress, kind, phase, source_observer, detected_target)
	if not unit then
		return
	end
	local k = _key(unit, kind)
	if kind == "obj" and type(progress) == "number" and progress > 0.01 then
		R._target_alerts[k] = nil
		local source_active = false
		if alive(source_observer) then
			source_active = put_observers[source_observer]
			if source_active == nil then
				source_active = not U.pacified(source_observer)
				put_observers[source_observer] = source_active
			end
		end
		if source_active then
			local peak = R._target_peaks[k] or {}
			peak.unit = unit
			peak.observer = source_observer
			peak.armed = phase == DI.Phase.ALERTED and progress >= 1
			peak.t = G.now()
			R._target_peaks[k] = peak
		end
	end

	local target = detected_target or (kind == "obj" and unit)
	if type(progress) == "number" and phase == DI.Phase.UNCOVER and target and alive(target) and target.base then
		local base = target:base()
		local settings = base and base.suspicion_settings and base:suspicion_settings()
		local offset = settings and settings.hud_offset
		if type(offset) == "number" then
			progress = math.clamp(progress, 0, 1) * (1 - offset) + offset
		end
	end
	local cur = R.records[k]
	if cur then
		if cur.phase == DI.Phase.ALERTED and not cur._target_alert then
			return
		end
		if progress == nil then
			return
		end
		if cur.progress ~= nil and progress <= cur.progress then
			return
		end
	end
	local rec
	if cur then
		rec = cur
		_wipe(rec)
	else
		rec = _new_rec()
	end
	rec.unit = unit
	rec.progress = (progress ~= nil) and math.clamp(progress, 0, 1) or nil
	rec.kind = kind
	rec.phase = phase or DI.Phase.UNCOVER
	R.records[k] = rec
end

local function _record_allowed(rec, cfg)
	if rec.kind == "obj" then
		if rec._target_alert then
			return cfg.show_targets
		end
		return cfg.show_targets and (cfg.show_target_fill or (cfg.show_numeric_values and cfg.show_numeric_targets))
	end
	return cfg.show_numeric_values
		and cfg.show_numeric_observers
		and (cfg.show_numeric_observer_waypoints or cfg.show_numeric_observer_units)
end

function R.tick(now_t, dt, cfg)
	for k, f in pairs(R._target_peaks) do
		if _target_marker_expired(f, now_t, TARGET_PEAK_STALE_SEC) then
			R._target_peaks[k] = nil
		elseif not R.records[k] and f.armed then
			_mark_target_alert(f.unit, f.observer, now_t)
			R._target_peaks[k] = nil
		end
	end

	for k, f in pairs(R._target_alerts) do
		if _target_marker_expired(f, now_t, TARGET_ALERT_HOLD_SEC) then
			R._target_alerts[k] = nil
		end
	end
	for k, f in pairs(R._target_alerts) do
		if not R.records[k] then
			local rec = _new_rec()
			rec.unit, rec.kind, rec.phase, rec._target_alert = f.unit, "obj", DI.Phase.ALERTED, true
			R.records[k] = rec
		end
	end

	for k, f in pairs(R._alert_flash) do
		if now_t - f.t > FLASH_HOLD_SEC or not alive(f.unit) then
			R._alert_flash[k] = nil
		end
	end
	for k, prev in pairs(R._prev) do
		if
			prev.kind ~= "obj"
			and not R.records[k]
			and prev.progress
			and prev.progress >= FLASH_PROMOTE_P
			and alive(prev.unit)
			and prev.phase == DI.Phase.ALERTED
		then
			R._alert_flash[k] = { unit = prev.unit, kind = prev.kind, t = now_t }
		end
	end
	for k, f in pairs(R._alert_flash) do
		if not R.records[k] then
			local rec = _new_rec()
			rec.unit, rec.progress, rec.kind, rec.phase, rec._flash = f.unit, 1.0, f.kind, DI.Phase.ALERTED, true
			R.records[k] = rec
		end
	end

	local prev = R._prev
	for k in pairs(prev) do
		if not R.records[k] or R.records[k]._flash then
			prev[k] = nil
		end
	end
	for k, rec in pairs(R.records) do
		if not rec._flash then
			local p = prev[k] or {}
			p.unit, p.kind, p.progress, p.phase = rec.unit, rec.kind, rec.progress, rec.phase
			prev[k] = p
		end
	end

	local speed = (cfg and cfg.smooth_speed) or DI.smooth_speed or 5
	local kbase = math.min(1, dt * speed)
	local krise = math.min(1, dt * speed * R.RISE_SPEED_MUL)
	for key, rec in pairs(R.records) do
		if rec.progress == nil then
			R._smooth[key] = nil
			R._smooth_phase[key] = nil
			rec.display = nil
		else
			local phase = rec.phase or DI.Phase.UNCOVER
			local d = R._smooth[key]
			if R._smooth_phase[key] ~= phase then
				d = rec.progress
			else
				d = d or rec.progress
			end
			d = d + (rec.progress - d) * (rec.progress > d and krise or kbase)
			R._smooth[key] = d
			R._smooth_phase[key] = phase
			rec.display = d
		end
	end
	for key in pairs(R._smooth) do
		if not R.records[key] then
			R._smooth[key] = nil
			R._smooth_phase[key] = nil
		end
	end

	for _, r in pairs(roles) do
		r.used = false
	end
	for _, rec in pairs(R.records) do
		if alive(rec.unit) then
			local uk = rec.unit:key()
			local r = roles[uk] or {}
			if not r.used then
				r.target, r.observer, r.used = false, false, true
			end
			if rec.kind == "obj" then
				r.target = true
			else
				r.observer = true
			end
			roles[uk] = r
		end
	end
	for uk, r in pairs(roles) do
		if not r.used then
			roles[uk] = nil
		end
	end
	for key in pairs(allowed) do
		allowed[key] = nil
	end
	if cfg then
		for key, rec in pairs(R.records) do
			if _record_allowed(rec, cfg) then
				allowed[key] = true
			end
		end
	end
	return roles, allowed
end
