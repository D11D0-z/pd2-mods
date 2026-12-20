local BB = _G.BigBankDepositPatternHighlighter

local runtime_config = BB.shared.config.runtime
local SCAN_INTERVAL = runtime_config.SCAN_INTERVAL
local SCREEN_MARKER_UPDATE_INTERVAL = runtime_config.SCREEN_MARKER_UPDATE_INTERVAL
local UPDATE_INTERVAL = runtime_config.UPDATE_INTERVAL
local DISCOVERED_SCAN_INTERVAL = runtime_config.DISCOVERED_SCAN_INTERVAL or 120

local PROBE_GUIDE_REFRESH_INTERVAL = runtime_config.PROBE_GUIDE_REFRESH_INTERVAL or 0

function BB:TickProbeGuide(t)
	if not self.RefreshProbeGuideEvidence then
		return
	end

	if PROBE_GUIDE_REFRESH_INTERVAL > 0 then
		local timers = self.state.timers

		if t < (timers.next_probe_refresh_t or 0) then
			return
		end

		self:SetTimer("next_probe_refresh_t", t + PROBE_GUIDE_REFRESH_INTERVAL)
	end

	self:RefreshProbeGuideEvidence()
end

function BB:TickScreenMarkers(t)
	local timers = self.state.timers

	if t >= (timers.next_screen_marker_update_t or 0) then
		self:SetTimer("next_screen_marker_update_t", t + SCREEN_MARKER_UPDATE_INTERVAL)
		self:UpdateScreenMarkers()
	end
end

local function count_entries(tbl)
	local n = 0

	for _ in pairs(tbl or {}) do
		n = n + 1
	end

	return n
end

function BB:TickDiscovery(t)
	self:WatchWorld()
	self.last_world_scan_t = t
end

function BB:TickMarkers(t)
	local timers = self.state.timers

	if t >= (timers.next_update_t or 0) then
		self:SetTimer("next_update_t", t + UPDATE_INTERVAL)
		self:ApplyMarkers()
	end
end

function BB:Update(t)
	local level_id = self.shared.util.current_level_id()
	local timers = self.state.timers

	if timers.last_level_id ~= level_id then
		self:SetTimer("last_level_id", level_id)
		self:ResetDiscoveryState()
	elseif timers.last_update_t and t and t + 1 < timers.last_update_t then
		self:ResetDiscoveryState()
	end

	self:SetTimer("last_update_t", t)

	if level_id ~= "big" then

		if not self.idle_reset_done then
			self.idle_reset_done = true
			self:ResetDiscoveryState()
		end

		return
	end

	self.idle_reset_done = false
	self.current_t = t or 0

	self:TickProbeGuide(self.current_t)
	self:TickScreenMarkers(t)
	self:TickDiscovery(t)
	self:TickMarkers(t)
end
