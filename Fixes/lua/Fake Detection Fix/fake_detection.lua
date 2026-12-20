local HOLD = 0.99
local INTERVAL = 0.25
local SYNC_MAX = 253

local RELEASE_LOGICS = {
	surrender = true,
	trade = true,
	inactive = true,
	escort = true
}

local function install()
	local PM = rawget(_G, "PlayerMovement")

	if not FixesMerge.once(PM, "fd") then
		return PM
	end

	local orig = PM.on_suspicion

	local function logic_data(unit)
		local brain = unit.brain and unit:brain()

		return brain, brain and brain._logic_data
	end

	local function still_sees(obs, player_key)
		if not alive(obs) then
			return false
		end

		local dmg = obs.character_damage and obs:character_damage()

		if dmg and dmg.dead and dmg:dead() then
			return false
		end

		local _, data = logic_data(obs)
		local det = data and data.detected_attention_objects

		if det then
			local info = det[player_key]

			return info and info.identified and true or false
		end

		return true
	end

	local function is_civ(unit)
		return managers.enemy and managers.enemy.is_civilian and managers.enemy:is_civilian(unit) or false
	end

	local function recompute(self)
		self:_calc_suspicion_ratio_and_sync(nil, false)
		self:_feed_suspicion_to_hud()
	end

	local function drop_entry(self, key)
		local susp = self._suspicion

		if susp then
			susp[key] = nil

			if not next(susp) then
				self._suspicion = nil
			end
		end
	end

	local function note(key, text)
		local log = rawget(_G, "CivDetectLog")

		if log then
			log.note(key, text)
		end
	end

	local schedule

	local function check(self)
		self._fd_scheduled = nil

		local player = self._unit
		local gstate = managers.groupai and managers.groupai:state()

		if not alive(player) or not gstate or not gstate:whisper_mode() then
			self._fd_hold = nil
			self._fd_true = nil

			return
		end

		local player_key = player:key()
		local hold = self._fd_hold
		local trues = self._fd_true
		local dirty = false

		if hold then
			for key, obs in pairs(hold) do
				if not still_sees(obs, player_key) then
					note(key, "fix: released hold, observer dead or lost the player")
					hold[key] = nil
					drop_entry(self, key)
					dirty = true
				else
					local brain = logic_data(obs)
					local logic = brain and brain._current_logic_name

					if RELEASE_LOGICS[logic] then
						note(key, "fix: released hold, logic " .. tostring(logic))
						hold[key] = nil
						drop_entry(self, key)
						dirty = true
					elseif logic == "flee" then
						note(key, "fix: promoted to detected, logic flee")
						hold[key] = nil
						trues = trues or {}
						self._fd_true = trues
						trues[key] = obs

						drop_entry(self, key)
						self:_calc_suspicion_ratio_and_sync(obs, true)
						self:_feed_suspicion_to_hud()
					end
				end
			end
		end

		local true_left = false

		if trues then
			for key, obs in pairs(trues) do
				if still_sees(obs, player_key) then
					true_left = true
				else
					trues[key] = nil
				end
			end
		end

		if self._suspicion_ratio == true then
			if not true_left then
				recompute(self)
			end
		elseif dirty then
			recompute(self)
		end

		if hold and next(hold) or trues and next(trues) then
			schedule(self)
		end
	end

	schedule = function(self)
		if self._fd_scheduled or not DelayedCalls then
			return
		end

		self._fd_scheduled = true

		DelayedCalls:Add("FakeDetectionFix_" .. tostring(self._unit:key()), INTERVAL, function()
			check(self)
		end)
	end

	function PM:on_suspicion(observer_unit, status)
		if not observer_unit or not alive(observer_unit) or not Network:is_server() then
			return orig(self, observer_unit, status)
		end

		local key = observer_unit:key()
		local hold = self._fd_hold
		local trues = self._fd_true

		if status == true then
			local mov = observer_unit:movement()

			if is_civ(observer_unit) and mov and mov.cool and mov:cool() then
				hold = hold or {}
				self._fd_hold = hold
				hold[key] = observer_unit

				if trues then
					trues[key] = nil
				end

				schedule(self)

				return orig(self, observer_unit, HOLD)
			end

			if hold then
				hold[key] = nil
			end

			trues = trues or {}
			self._fd_true = trues
			trues[key] = observer_unit

			schedule(self)

			return orig(self, observer_unit, true)
		end

		if hold then
			hold[key] = nil
		end

		if trues then
			trues[key] = nil
		end

		return orig(self, observer_unit, status)
	end

	function PM:_calc_suspicion_ratio_and_sync(observer_unit, status)
		local suspicion_sync

		if self._suspicion and status ~= true then
			local max_suspicion

			for _, val in pairs(self._suspicion) do
				if not max_suspicion or max_suspicion < val then
					max_suspicion = val
				end
			end

			if max_suspicion then
				self._suspicion_ratio = max_suspicion
				suspicion_sync = math.min(SYNC_MAX, math.ceil(max_suspicion * 254))
			else
				self._suspicion_ratio = false
				suspicion_sync = false
			end
		elseif type(status) == "boolean" then
			self._suspicion_ratio = status
			suspicion_sync = status and 255 or 0
		else
			self._suspicion_ratio = false
			suspicion_sync = 0
		end

		if suspicion_sync ~= self._synced_suspicion then
			self._synced_suspicion = suspicion_sync

			local peer = managers.network:session():peer_by_unit(self._unit)

			if peer then
				managers.network:session():send_to_peers_synched("suspicion", peer:id(), suspicion_sync)
			end
		end
	end

	return PM
end

install()
dofile(FixesMerge.root .. "lua/Fake Detection Fix/detect_log.lua")
