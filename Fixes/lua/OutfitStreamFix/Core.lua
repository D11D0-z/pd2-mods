OutfitStreamFix = OutfitStreamFix or {}

if not OutfitStreamFix.setup then
	OutfitStreamFix.setup = true

	OutfitStreamFix._path = ModPath
	OutfitStreamFix.LOG = true

	OutfitStreamFix.SAFE_UNLOAD = true

	OutfitStreamFix.LOADWATCH = true
	OutfitStreamFix.WATCH_INTERVAL = 5

	OutfitStreamFix._watches = {}

	OutfitStreamFix._pins = {}
	OutfitStreamFix._pin_seq = 0

	OutfitStreamFix._pins_skipped = 0

	OutfitStreamFix.pcall = (blt and blt.pcall) or pcall

	function OutfitStreamFix:log(msg)
		if self.LOG then
			log("[OutfitStreamFix] " .. tostring(msg))
		end
	end

	function OutfitStreamFix:load_step(msg)
		if self.LOADWATCH then
			log("[OutfitStreamFix][load] " .. tostring(msg))
		end
	end

	function OutfitStreamFix:watch(name, blocked, reason_fn)
		if not self.LOADWATCH then
			return
		end

		local now = Application:time()
		local watch = self._watches[name]

		if not blocked then
			if watch then
				self._watches[name] = nil

				if watch.reported then
					self:load_step(name .. " continues after " .. string.format("%.0f", now - watch.since) .. "s")
				end
			end

			return
		end

		if not watch then
			self._watches[name] = {
				since = now,
				next_t = now + self.WATCH_INTERVAL
			}

			return
		end

		if now < watch.next_t then
			return
		end

		watch.next_t = now + self.WATCH_INTERVAL
		watch.reported = true

		local ok, reason = self.pcall(reason_fn)

		self:load_step(name .. " blocked for " .. string.format("%.0f", now - watch.since) .. "s: " ..
			(ok and tostring(reason) or "reason unknown (" .. tostring(reason) .. ")"))
	end

	function OutfitStreamFix:peer_states()
		local session = managers.network and managers.network:session()

		if not session then
			return "no network session"
		end

		local local_peer = session:local_peer()
		local states = {}

		for peer_id, peer in pairs(session:all_peers()) do
			local issues = {}

			if peer:is_loading_outfit_assets() then
				local streaming = {}

				for _, asset_list in pairs(peer._outfit_assets or {}) do
					for _, asset_data in pairs(asset_list) do
						if asset_data.is_streaming then
							table.insert(streaming, self:key_of(asset_data.name))
						end
					end
				end

				table.insert(issues, "loading outfit assets, " .. #streaming .. " streaming" ..
					(#streaming > 0 and " (" .. table.concat(streaming, " ", 1, math.min(#streaming, 5)) .. ")" or "") ..
					(peer._all_outfit_load_requests_sent and "" or ", requests not all sent"))
			elseif not peer:is_outfit_loaded() then
				table.insert(issues, "no outfit")
			end

			if peer ~= local_peer then
				if not peer:rpc() then
					table.insert(issues, "no rpc")
				end

				if peer:has_queued_rpcs() then
					table.insert(issues, "queued rpcs")
				end

				if peer:synched() and not peer:is_streaming_complete() then
					table.insert(issues, "streaming " .. tostring(peer:streaming_status()) .. "%")
				end
			end

			if #issues > 0 then
				table.insert(states, "peer " .. peer_id .. " " .. tostring(peer:name()) .. ": " .. table.concat(issues, ", "))
			end
		end

		return #states > 0 and table.concat(states, "; ") or "all peers ok"
	end

	function OutfitStreamFix:dyn_resource_state()
		local drm = managers and managers.dyn_resource

		if not drm then
			return "no dyn_resource"
		end

		local loading = {}

		for _, entry in pairs(drm._dyn_resources or {}) do
			if not entry.ready then
				table.insert(loading, self:key_of(entry.resource_name))
			end
		end

		local to_unload = 0

		for _ in pairs(drm._to_unload or {}) do
			to_unload = to_unload + 1
		end

		return #loading .. " resource(s) loading" ..
			(#loading > 0 and " (" .. table.concat(loading, " ", 1, math.min(#loading, 5)) .. ")" or "") ..
			", " .. to_unload .. " queued for unload, " .. self:open_pin_count() .. " open pin(s)"
	end

	function OutfitStreamFix:key_of(idstring)
		local ok, key = self.pcall(function() return idstring:key() end)
		return ok and tostring(key) or tostring(idstring)
	end

	function OutfitStreamFix:resource_key(drm, resource_type, resource_name, package_name)
		local ok, key = self.pcall(function()
			return drm._get_resource_key(resource_type, resource_name, package_name)
		end)
		return ok and key or nil
	end

	function OutfitStreamFix:open_pin(key, name, entry)
		self._pin_seq = self._pin_seq + 1

		local id = self._pin_seq

		self._pins[id] = {
			key = key,
			name = name,
			entry = entry
		}

		return id
	end

	function OutfitStreamFix:close_pin(id, skipped)
		if not self._pins[id] then
			return
		end

		self._pins[id] = nil

		if skipped then
			self._pins_skipped = self._pins_skipped + 1
		end
	end

	function OutfitStreamFix:open_pin_count()
		local n = 0

		for _ in pairs(self._pins) do
			n = n + 1
		end

		return n
	end

	function OutfitStreamFix:teardown_dirty()
		local drm = managers and managers.dyn_resource

		if not drm then
			return nil
		end

		if drm._to_unload then
			self.pcall(function() drm:update() end)
		end

		local reasons = {}
		local loading = 0

		for _, entry in pairs(drm._dyn_resources or {}) do
			if not entry.ready then
				loading = loading + 1
			end
		end

		if loading > 0 then
			table.insert(reasons, loading .. " resource(s) still loading")
		end

		if drm._to_unload and next(drm._to_unload) then
			table.insert(reasons, "resources not handed back")
		end

		if self:open_pin_count() > 0 then
			table.insert(reasons, self:open_pin_count() .. " open pin(s)")
		end

		if self._pins_skipped > 0 then
			table.insert(reasons, self._pins_skipped .. " skipped pin(s) left a reference")
		end

		return #reasons > 0 and table.concat(reasons, ", ") or nil
	end

	function OutfitStreamFix:package_in_use(package)
		local drm = managers and managers.dyn_resource

		if not drm or not package then
			return nil
		end

		local package_str = tostring(package)

		for _, entry in pairs(drm._dyn_resources or {}) do
			if tostring(entry.package_name) == package_str then
				return "dyn resource " .. self:key_of(entry.resource_name) ..
					" ref_c=" .. tostring(entry.ref_c) .. " ready=" .. tostring(entry.ready and true or false)
			end
		end

		for _, entry in pairs(drm._to_unload or {}) do
			if tostring(entry.package_name) == package_str then
				return "queued for unload " .. self:key_of(entry.resource_name)
			end
		end

		for id, pin in pairs(self._pins) do
			if pin.entry and tostring(pin.entry.package_name) == package_str then
				return "open pin #" .. id .. " " .. tostring(pin.name)
			end
		end

		return nil
	end
end
