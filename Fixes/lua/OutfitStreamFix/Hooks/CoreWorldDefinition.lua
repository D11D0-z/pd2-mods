core:module("CoreWorldDefinition")

local OutfitStreamFix = _G.OutfitStreamFix

WorldDefinition = WorldDefinition or CoreWorldDefinition.WorldDefinition

if not OutfitStreamFix._worlddefinition_hooked then
	OutfitStreamFix._worlddefinition_hooked = true

	local orig_unload_packages = WorldDefinition.unload_packages

	function WorldDefinition:unload_packages(...)
		self.fs_skip_unload = nil

		if OutfitStreamFix.SAFE_UNLOAD then
			local dirty = OutfitStreamFix:teardown_dirty()

			if dirty then
				self.fs_skip_unload = true

				OutfitStreamFix:log("WARNING: skipping level package unload, streaming not clean: " .. dirty)
			end
		end

		local result = orig_unload_packages(self, ...)

		self.fs_skip_unload = nil

		return result
	end

	local orig_unload_package = WorldDefinition._unload_package

	function WorldDefinition:_unload_package(package, ...)
		if type(package) ~= "string" or not PackageManager:package_exists(package) then
			return
		end

		if OutfitStreamFix.SAFE_UNLOAD then

			local in_use = OutfitStreamFix:package_in_use(package)

			if in_use then
				OutfitStreamFix:log("WARNING: skipping unload of package " .. tostring(package) ..
					", still in use: " .. in_use)

				return
			end
		end

		if self.fs_skip_unload then
			return
		end

		return orig_unload_package(self, package, ...)
	end

	local UNIT_STEP = 1000

	local function mark_start(name, msg)
		local orig = WorldDefinition[name]

		if not orig then
			return
		end

		WorldDefinition[name] = function(self, ...)
			OutfitStreamFix:load_step("world definition: " .. msg)

			return orig(self, ...)
		end
	end

	mark_start("_load_world_package", "loading world package")
	mark_start("parse_continents", "loading continents")
	mark_start("_load_ai_nav_graphs", "loading nav graph")
	mark_start("_load_ai_settings", "loading ai settings")
	mark_start("_create_portal", "creating portals")
	mark_start("_create_sounds", "creating sounds")
	mark_start("_create_massunit", "creating mass units")
	mark_start("_create_environment", "creating environment")
	mark_start("_create_world_cameras", "creating world cameras")
	mark_start("init_done", "init_done, unloading init packages")

	local function mark_units(name, kind)
		local orig = WorldDefinition[name]

		if not orig then
			return
		end

		WorldDefinition[name] = function(self, ...)
			self.fs_unit_counts = self.fs_unit_counts or {}

			local count = (self.fs_unit_counts[kind] or 0) + 1

			self.fs_unit_counts[kind] = count

			if count % UNIT_STEP == 1 then
				OutfitStreamFix:load_step("world definition: creating " .. kind .. " #" .. count)
			end

			return orig(self, ...)
		end
	end

	mark_units("_create_statics_unit", "statics")
	mark_units("_create_dynamics_unit", "dynamics")

	local orig_init = WorldDefinition.init

	function WorldDefinition:init(...)
		self.fs_unit_counts = {}

		orig_init(self, ...)

		OutfitStreamFix:load_step("world definition: ready")
	end

	local orig_create = WorldDefinition.create

	function WorldDefinition:create(layer, ...)
		self.fs_unit_counts = self.fs_unit_counts or {}

		OutfitStreamFix:load_step("world definition: create " .. tostring(layer))

		local result = orig_create(self, layer, ...)

		OutfitStreamFix:load_step("world definition: create " .. tostring(layer) .. " done, " ..
			tostring(self.fs_unit_counts.statics or 0) .. " statics, " ..
			tostring(self.fs_unit_counts.dynamics or 0) .. " dynamics")

		return result
	end
end
