local orig_unload = DynamicResourceManager.unload

function DynamicResourceManager:unload(resource_type, resource_name, package_name, keep_using, ...)
	local key = OutfitStreamFix:resource_key(self, resource_type, resource_name, package_name)
	local entry = key and self._dyn_resources and self._dyn_resources[key]

	if entry and entry.ref_c == 1 and not entry.ready
		and entry.callbacks and #entry.callbacks > 0 then

		local waiting = #entry.callbacks
		local name = OutfitStreamFix:key_of(resource_name)

		entry.ref_c = entry.ref_c + 1

		local pin_id

		local function clbk()

			if self._dyn_resources and self._dyn_resources[key] == entry then
				OutfitStreamFix:close_pin(pin_id)
				orig_unload(self, resource_type, resource_name, package_name, false)
			else

				OutfitStreamFix:close_pin(pin_id, true)
			end
		end

		pin_id = OutfitStreamFix:open_pin(key, name, entry)

		table.insert(entry.callbacks, clbk)

		OutfitStreamFix:log("Pinned resource: " .. name ..
			" still loading, " .. waiting .. " receivers waiting (pin #" .. pin_id .. ")")
	end

	return orig_unload(self, resource_type, resource_name, package_name, keep_using, ...)
end

local orig_load = DynamicResourceManager.load

function DynamicResourceManager:load(resource_type, resource_name, package_name, complete_clbk, ...)
	local key = OutfitStreamFix:resource_key(self, resource_type, resource_name, package_name)
	local stale = key and self._to_unload and self._to_unload[key]

	if stale and not stale.ready then
		self._to_unload[key] = nil

		if not next(self._to_unload) then
			self._to_unload = nil
		end

		OutfitStreamFix:log("Dropped stale entry for " .. OutfitStreamFix:key_of(resource_name) ..
			", it never finished loading -- requesting it again")
	end

	return orig_load(self, resource_type, resource_name, package_name, complete_clbk, ...)
end
