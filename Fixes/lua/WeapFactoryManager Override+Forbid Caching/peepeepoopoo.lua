if not restoration then

WeaponFactoryManager._override_parts_cache = WeaponFactoryManager._override_parts_cache or {}
WeaponFactoryManager._forbidden_parts_cache = WeaponFactoryManager._forbidden_parts_cache or {}

local index_tables = setmetatable({}, { __mode = "k" })

local function get_index_table(factory)
	local uses_parts = factory and factory.uses_parts
	if not uses_parts then
		return nil
	end

	local index_table = index_tables[uses_parts]
	if not index_table then
		index_table = {}
		for i, part_id in ipairs(uses_parts) do
			index_table[part_id] = i
		end
		index_tables[uses_parts] = index_table
	end

	return index_table
end

function WeaponFactoryManager:blueprint_to_key(factory_id, blueprint)
	local index_table = get_index_table(tweak_data.weapon.factory[factory_id]) or {}
	local parts = { tostring(factory_id) }

	if blueprint then
		for _, part_id in ipairs(blueprint) do
			parts[#parts + 1] = index_table[part_id] or tostring(part_id)
		end
	end

	return table.concat(parts, " ")
end

local _orig_override_parts = WeaponFactoryManager._get_override_parts
function WeaponFactoryManager:_get_override_parts(factory_id, blueprint)
	local key = self:blueprint_to_key(factory_id, blueprint)
	local cache = self._override_parts_cache[key]

	if cache then
		return cache
	end

	local overrides = _orig_override_parts(self, factory_id, blueprint)
	self._override_parts_cache[key] = overrides

	return overrides
end

local _orig_forbid_parts = WeaponFactoryManager._get_forbidden_parts
function WeaponFactoryManager:_get_forbidden_parts(factory_id, blueprint)
	local key = self:blueprint_to_key(factory_id, blueprint)
	local cache = self._forbidden_parts_cache[key]

	if cache then
		return cache
	end

	local forbidden = _orig_forbid_parts(self, factory_id, blueprint)
	self._forbidden_parts_cache[key] = forbidden

	return forbidden
end

function WeaponFactoryManager:_clear_parts_cache()
	self._override_parts_cache = {}
	self._forbidden_parts_cache = {}
end

local _orig_change_part = WeaponFactoryManager.change_part
function WeaponFactoryManager:change_part(...)
	self:_clear_parts_cache()
	return _orig_change_part(self, ...)
end
local _orig_remove_part = WeaponFactoryManager.remove_part
function WeaponFactoryManager:remove_part(...)
	self:_clear_parts_cache()
	return _orig_remove_part(self, ...)
end
local _orig_remove_part_by_type = WeaponFactoryManager.remove_part_by_type
function WeaponFactoryManager:remove_part_by_type(...)
	self:_clear_parts_cache()
	return _orig_remove_part_by_type(self, ...)
end
local _orig_change_blueprint = WeaponFactoryManager.change_blueprint
function WeaponFactoryManager:change_blueprint(...)
	self:_clear_parts_cache()
	return _orig_change_blueprint(self, ...)
end
local _orig_disassemble = WeaponFactoryManager.disassemble
function WeaponFactoryManager:disassemble(...)
	self:_clear_parts_cache()
	return _orig_disassemble(self, ...)
end

end
