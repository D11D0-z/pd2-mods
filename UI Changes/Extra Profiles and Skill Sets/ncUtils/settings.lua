ncUtils.Settings = {}

function ncUtils.Settings:exists(Mod)
	local save_file = Mod and Mod.meta and Mod.meta.save_file
	if not save_file then
		return
	end
	return ncUtils.FileIO:file_exists(save_file)
end

function ncUtils.Settings:save(Mod)
	local save_file = Mod and Mod.meta and Mod.meta.save_file
	local settings = Mod and Mod.settings
	if not save_file or not settings then
		return
	end

	return ncUtils.FileIO:save_json(save_file, settings, true)
end

function ncUtils.Settings:load(Mod)
	local save_file = Mod and Mod.meta and Mod.meta.save_file
	local settings = Mod and Mod.settings
	if not save_file or not settings then
		return
	end

	local data = ncUtils.FileIO:load_json(save_file)

	local migrated = false
	if Mod.save_migration then
		data, migrated = self:_migrate(data, Mod)
	end

	if type(data) ~= "table" then
		return
	end

	for k, default_value in pairs(settings) do
		local value = data[k]
		if type(value) == type(default_value) then
			settings[k] = value
		end
	end

	if migrated then
		ncUtils.FileIO:save_json(save_file, settings, true)
	end
end

function ncUtils.Settings:_migrate(data, Mod)

	local loaded_save = data and Mod.meta.save_file

	local migrated = false
	for _, migration in ipairs(Mod.save_migration) do

		if not data and migration.file then
			data = ncUtils.FileIO:load_json(migration.file)
			if data then
				loaded_save = migration.file
				migrated = true
			end
		end

		if data then

			local save_match = loaded_save == migration.file or not migration.file
			local can_migrate_keys = save_match and migration.key_map
			if can_migrate_keys then

				local key_map_only = migration.key_map_only
				if key_map_only and loaded_save == Mod.meta.save_file then
					log("[ncUtils] Settings:_migrate() key_map_only not allowed for current save: " .. Mod.meta.save_file)
					key_map_only = false
				end

				local result = {}

				if not key_map_only then
					for k, v in pairs(data) do
						result[k] = v
					end
				end

				for old_key, new_key in pairs(migration.key_map) do
					local new_value = data[new_key]
					local old_value = data[old_key]
					if new_value == nil and old_value ~= nil then
						new_value = old_value
						migrated = true
					end
					result[new_key] = new_value
				end

				data = result
			end

			break
		end
	end

	return data, migrated
end
