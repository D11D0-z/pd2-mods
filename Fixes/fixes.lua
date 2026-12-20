if rawget(_G, "FixesMerge") then
	return
end

local this_mod = ModInstance
local root = ModPath

dofile(root .. "lua/Mod Kit/kit.lua")
local data = this_mod and this_mod.raw_data or {}

FixesMerge = {
	root = root,
	parts = {}
}

local function log_line(text)
	if log then
		log("[Fixes] " .. text)
	end
end

local F = FixesMerge

local function core_module(name)
	local c = rawget(_G, "core")
	local modules = type(c) == "table" and rawget(c, "__modules")
	return modules and modules[name] or rawget(_G, name)
end
local seen = setmetatable({}, { __mode = "k" })

function F.once(target, tag)
	if type(target) ~= "table" then
		return false
	end
	local tags = seen[target]
	if not tags then
		tags = {}
		seen[target] = tags
	end
	if tags[tag] then
		return false
	end
	tags[tag] = true
	return true
end

function F.rethrow(ok, ...)
	if not ok then
		error((...), 0)
	end
	return ...
end

function F.level_id()
	local mgrs = rawget(_G, "managers")
	local job = mgrs and mgrs.job
	local id = job and job:current_level_id()
	if id then
		return id
	end
	local G = rawget(_G, "Global")
	local level = G and G.level_data
	local settings = G and G.game_settings
	return level and level.level_id or settings and settings.level_id
end

local ready = {}

local function run_ready(mm)
	local level = F.level_id()
	for _, e in ipairs(ready) do
		if not e.done and (not e.level or e.level == level) then
			local ok, result = coroutine.resume(coroutine.create(e.fn), mm)
			if not ok then
				e.done = true
				local info = debug.getinfo(e.fn, "S")
				log_line("mission patch in " .. tostring(info and info.short_src) .. " failed: " .. tostring(result))
			elseif result ~= false then
				e.done = true
			end
		end
	end
end

function F.on_mission_ready(level, fn)
	ready[#ready + 1] = { level = level, fn = fn }
	local core = core_module("CoreMissionManager")
	local class = core and core.MissionManager
	if not class then
		log_line("on_mission_ready: CoreMissionManager is not loaded yet")
	elseif F.once(class, "fixes_ready") then
		local orig = class._activate_mission
		class._activate_mission = function(self, ...)
			run_ready(self)
			return orig(self, ...)
		end
	end
	local mgrs = rawget(_G, "managers")
	local mm = mgrs and mgrs.mission
	if mm and mm._scripts and next(mm._scripts) then
		run_ready(mm)
	end
end

local delays = {}

local function delay_set(level)
	local set = delays[level]
	if not set then
		set = { links = {}, rules = {} }
		delays[level] = set
	end
	local core = core_module("CoreMissionScriptElement")
	local MSE = core and core.MissionScriptElement
	if not MSE then
		log_line("element delays: CoreMissionScriptElement is not loaded yet")
	elseif F.once(MSE, "fixes_delays") then
		local orig = MSE._calc_element_delay
		MSE._calc_element_delay = function(self, params, ...)
			local s = params and delays[F.level_id()]
			if not s then
				return orig(self, params, ...)
			end
			local links = s.links[self._id]
			local fixed = links and links[params.id]
			if fixed then
				return fixed
			end
			local delay = orig(self, params, ...)
			for _, rule in ipairs(s.rules) do
				delay = rule(self, params, delay)
			end
			return delay
		end
	end
	return set
end

function F.element_delays(level, links)
	local set = delay_set(level)
	for from, targets in pairs(links) do
		local row = set.links[from] or {}
		set.links[from] = row
		for to, delay in pairs(targets) do
			row[to] = delay
		end
	end
end

function F.element_delay_rule(level, rule)
	local rules = delay_set(level).rules
	rules[#rules + 1] = rule
end

local level_patches = {}
F.level_patches = level_patches

local function base_level(level)
	return (level:gsub("_night$", ""):gsub("_day$", ""))
end

function F.patches_for(level)
	if not level then
		return nil
	end
	local exact = level_patches[level]
	local base = level_patches[base_level(level)]
	if not base or base == exact then
		return exact
	end
	if not exact then
		return base
	end
	local list = {}
	for _, spec in ipairs(exact) do
		list[#list + 1] = spec
	end
	for _, spec in ipairs(base) do
		list[#list + 1] = spec
	end
	return list
end

local function world_patches(world)
	local list = rawget(world, "_fixes_patches")
	if list == nil then
		list = F.patches_for(F.level_id()) or false
		rawset(world, "_fixes_patches", list)
	end
	return list
end

local function hook_world()
	local core = core_module("CoreWorldDefinition")
	local WD = core and core.WorldDefinition
	if not WD then
		log_line("level_patch: CoreWorldDefinition is not loaded yet")
		return
	end
	if not F.once(WD, "fixes_level_patch") then
		return
	end
	local create = WD.create
	WD.create = function(self, layer, offset, ...)
		for _, spec in ipairs(world_patches(self) or {}) do
			if spec.create then
				spec.create(self, layer, offset)
			end
		end
		return create(self, layer, offset, ...)
	end
	local create_statics = WD._create_statics_unit
	WD._create_statics_unit = function(self, data, ...)
		local list = world_patches(self)
		if not list then
			return create_statics(self, data, ...)
		end
		local id = data.unit_data and data.unit_data.unit_id
		for _, spec in ipairs(list) do
			local before = spec.statics and spec.statics[id]
			if before and before(data, self) == false then
				return
			end
		end
		local unit = create_statics(self, data, ...)
		if unit then
			for _, spec in ipairs(list) do
				local after = spec.spawned and spec.spawned[id]
				if after then
					after(unit, data, self)
				end
			end
		end
		return unit
	end
end

local function hook_setup()
	local GS = rawget(_G, "GameSetup")
	if not GS then
		log_line("level_patch: GameSetup is not loaded yet")
	elseif F.once(GS, "fixes_level_setup") then
		Hooks:PostHook(GS, "init_finalize", "FixesMerge_level_setup", function()
			for _, spec in ipairs(F.patches_for(F.level_id()) or {}) do
				if spec.setup then
					local ok, err = coroutine.resume(coroutine.create(spec.setup))
					if not ok then
						log_line("level setup " .. tostring(spec.name) .. " failed: " .. tostring(err))
					end
				end
			end
		end)
	end
end

function F.level_patch(level, spec)
	local list = level_patches[level] or {}
	level_patches[level] = list
	list[#list + 1] = spec
	if spec.statics or spec.spawned or spec.create then
		hook_world()
	end
	if spec.setup then
		hook_setup()
	end
	if spec.ready then
		F.on_mission_ready(level, spec.ready)
	end
	if spec.delays then
		F.element_delays(level, spec.delays)
	end
end

local parts = FixesMerge.parts
for _, p in ipairs(data.fixes_parts or {}) do
	if p.folder then
		local priority = tonumber(p.priority) or 0
		local path = root .. "lua/" .. p.folder .. "/"
		parts[p.folder] = setmetatable({
			fixes_part = p.folder,
			fixes_prefix = "lua/" .. p.folder .. "/",
			priority = priority,
			GetPath = function()
				return path
			end,
			GetPriority = function()
				return priority
			end,
			GetName = function()
				return p.folder
			end
		}, { __index = this_mod })
	end
end

local function part_of(script)
	local folder = type(script) == "string" and script:match("^lua/([^/]+)/")
	return folder and parts[folder], folder
end

local function priority_of(entry)
	if entry.fixes_priority then
		return entry.fixes_priority
	end
	local mod = entry.mod
	return mod and mod.GetPriority and mod:GetPriority() or 0
end

local function insert_by_priority(list, entry)
	local p = priority_of(entry)
	local pos = #list + 1
	for i = 1, #list do
		if priority_of(list[i]) < p then
			pos = i
			break
		end
	end
	table.insert(list, pos, entry)
end

local counts = { post = 0, pre = 0, off = 0 }
for kind, tbl in pairs({ post = BLT.hook_tables.post, pre = BLT.hook_tables.pre }) do
	for hook_id, list in pairs(tbl) do
		local others, mine, removed = {}, {}, 0
		for _, entry in ipairs(list) do
			if entry.mod == this_mod then
				local part = part_of(entry.script)
				if part then
					mine[#mine + 1] = {
						mod = part,
						script = entry.script:sub(#part.fixes_prefix + 1),
						fixes_priority = part.priority
					}
					counts[kind] = counts[kind] + 1
				else
					counts.off = counts.off + 1
					removed = removed + 1
				end
			else
				others[#others + 1] = entry
			end
		end
		if #mine > 0 or removed > 0 then
			for i = #list, 1, -1 do
				list[i] = nil
			end
			for _, entry in ipairs(others) do
				list[#list + 1] = entry
			end
			for _, entry in ipairs(mine) do
				insert_by_priority(list, entry)
			end
		end
	end
end

local orig_add_hook = BLTMod.AddHook
FixesMerge.orig_add_hook = orig_add_hook

function BLTMod:AddHook(data_key, hook_id, script, destination, wildcards_destination)
	if not hook_id or not script or not self:IsEnabled() or hook_id == "*" then
		return orig_add_hook(self, data_key, hook_id, script, destination, wildcards_destination)
	end
	destination[hook_id] = destination[hook_id] or {}
	insert_by_priority(destination[hook_id], { mod = self, script = script })
end

local ran = {}
local orig_run_hook_file = BLT.RunHookFile
FixesMerge.orig_run_hook_file = orig_run_hook_file

function BLT:RunHookFile(path, hook_data)
	local part = hook_data and hook_data.mod
	if part and part.fixes_part then
		local key = tostring(rawget(_G, BLTModManager.Constants.required_script_type_global)) .. "\t" .. tostring(path) .. "\t" .. part.fixes_part .. "\t" .. hook_data.script
		if ran[key] then
			return
		end
		ran[key] = true
	end
	return orig_run_hook_file(self, path, hook_data)
end

local entries = {}
for _, script_data in ipairs(data.fixes_entry_scripts or {}) do
	local part = part_of(script_data.script_path)
	if part then
		entries[#entries + 1] = { part = part, script = script_data.script_path:sub(#part.fixes_prefix + 1) }
	end
end
table.sort(entries, function(a, b)
	return a.part.priority > b.part.priority
end)
for _, e in ipairs(entries) do
	local ok, err = pcall(BLT.RunHookFile, BLT, e.script, { mod = e.part, script = e.script })
	if not ok then
		log_line("entry script " .. e.part.fixes_part .. "/" .. e.script .. " failed: " .. tostring(err))
	end
end

if BLT.SetModGlobals then
	BLT:SetModGlobals(this_mod)
end

local n = 0
for _ in pairs(parts) do
	n = n + 1
end
log_line(string.format("%d parts: %d post hooks, %d pre hooks, %d entry scripts%s", n, counts.post, counts.pre, #entries, counts.off > 0 and (", " .. counts.off .. " hooks of switched-off parts removed") or ""))
