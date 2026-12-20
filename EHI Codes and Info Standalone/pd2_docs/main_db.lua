MainDB = {}

function MainDB:create_entry(type, id, path) end

function MainDB:has(type, id) end

function MainDB:is_bundled() end

function MainDB:load_node(...) end

function MainDB:mods() end

function MainDB:open(type, id) end

function MainDB:open_with_properties(type, id, properties) end

function MainDB:reload_extra_overrides(...) end

function MainDB:reload_override_mods(...) end

function MainDB:remove_entry(type, id) end

function MainDB:set_mod_enabled(name, enabled) end

DB = MainDB
