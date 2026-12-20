if rawget(_G, "ModKit") then
	return
end

local K = {}
rawset(_G, "ModKit", K)

function K.log(tag, text)
	if log then
		log("[" .. tostring(tag) .. "] " .. tostring(text))
	end
end

function K.call(tag, fn, ...)
	local ok, err = coroutine.resume(coroutine.create(fn), ...)
	if not ok then
		K.log(tag, "error: " .. tostring(err))
	end
	return ok, err
end

local UPDATE_HOOKS = { menu = "MenuUpdate", game = "GameSetupUpdate", paused = "GameSetupPausedUpdate" }
local tasks = {}
local hooked = {}

local function find_task(id)
	for _, task in ipairs(tasks) do
		if task.id == id and not task.removed then
			return task
		end
	end
end

local function dispatch(where, t, dt)
	local removed = false
	for i = 1, #tasks do
		local task = tasks[i]
		if task[where] and not task.removed and (t >= task.next_t or task.next_t - t > task.interval) then
			task.next_t = t + task.interval
			local ok, keep = pcall(task.fn, t, dt)
			if not ok then
				K.log("ModKit", "task '" .. task.id .. "' failed and was stopped: " .. tostring(keep))
			end
			if not ok or keep == false then
				task.removed = true
			end
		end
		removed = removed or task.removed
	end
	if removed then
		for i = #tasks, 1, -1 do
			if tasks[i].removed then
				table.remove(tasks, i)
			end
		end
	end
end

function K.every(id, interval, fn, where)
	local task = find_task(id)
	if not task then
		task = { id = id, next_t = 0 }
		tasks[#tasks + 1] = task
	end
	task.interval = interval or 0
	task.fn = fn
	for key, hook in pairs(UPDATE_HOOKS) do
		task[key] = (where or "menu game"):find(key, 1, true) ~= nil
		if task[key] and not hooked[key] then
			hooked[key] = true
			Hooks:Add(hook, "ModKit_tasks", function(t, dt)
				dispatch(key, t, dt)
			end)
		end
	end
	return task
end

function K.cancel(id)
	local task = find_task(id)
	if task then
		task.removed = true
	end
end

function K.each_task(visit)
	for _, task in ipairs(tasks) do
		if not task.removed then
			task.fn = visit(task.id, task.fn) or task.fn
		end
	end
end

local strings_pending = {}

function K.strings(list)
	for k, v in pairs(list) do
		strings_pending[k] = v
	end
	if rawget(_G, "managers") and managers.localization then
		managers.localization:add_localized_strings(list)
	end
end

Hooks:Add("LocalizationManagerPostInit", "ModKit_strings", function(loc)
	loc:add_localized_strings(strings_pending)
end)

local heist_end = { before = {}, after = {}, seen = {} }

local function run_heist_end(phase, state, params)
	local heist = managers.game_play_central
	if not heist or heist_end.seen[phase] == heist then
		return
	end
	heist_end.seen[phase] = heist
	local job_id = managers.job and managers.job:current_job_id()
	local result = {
		success = state._success == true,
		job_id = job_id,
		safehouse = job_id == "safehouse",
		level_id = Global.level_data and Global.level_data.level_id,
		params = params
	}
	for _, sub in ipairs(heist_end[phase]) do
		K.call(sub.id, sub.fn, state, result)
	end
end

function K.on_heist_end(id, fn, phase)
	local list = heist_end[phase or "after"]
	for i = #list, 1, -1 do
		if list[i].id == id then
			table.remove(list, i)
		end
	end
	list[#list + 1] = { id = id, fn = fn }
	if not heist_end.hooked and rawget(_G, "MissionEndState") then
		heist_end.hooked = true
		Hooks:PreHook(MissionEndState, "at_enter", "ModKit_heist_end_before", function(self, _, params)
			run_heist_end("before", self, params)
		end)
		Hooks:PostHook(MissionEndState, "at_enter", "ModKit_heist_end_after", function(self, _, params)
			run_heist_end("after", self, params)
		end)
	end
end

local CENSUS_PER_FRAME = 400
local census = { subs = {}, pending = {}, reasons = {}, sweep_due = true }

local function census_push(unit, reason)
	local n = #census.pending + 1
	census.pending[n] = unit
	census.reasons[n] = reason
end

local function census_notify(unit, reason)
	if not alive(unit) then
		return
	end
	local subs = census.subs
	for i = #subs, 1, -1 do
		local sub = subs[i]
		local ok, err = pcall(sub.fn, unit, reason)
		if not ok then
			K.log(sub.id, "unit census subscriber failed and was removed: " .. tostring(err))
			table.remove(subs, i)
		end
	end
end

local function census_tick()
	if #census.subs == 0 then
		return
	end
	if not census.hooked then
		census.hooked = true
		for name, class in pairs({ UnitBase = rawget(_G, "UnitBase"), Pickup = rawget(_G, "Pickup") }) do
			if class and class.init then
				Hooks:PostHook(class, "init", "ModKit_census_spawn_" .. name, function(_, unit)
					census_push(unit, "spawn")
				end)
			end
		end
		if DynamicResourceManager and DynamicResourceManager.on_material_applied then
			Hooks:PostHook(DynamicResourceManager, "on_material_applied", "ModKit_census_material", function(_, unit)
				census_push(unit, "material")
			end)
		end
	end
	if census.sweep_due then
		census.sweep_due = false
		census.slots = census.slots or World:make_slot_mask(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
			20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39)
		census.sweep = World:find_units_quick("all", census.slots)
		census.sweep_i = 1
	end
	local list = census.sweep
	if list then
		local first = census.sweep_i
		local last = math.min(first + CENSUS_PER_FRAME - 1, #list)
		for i = first, last do
			census_notify(list[i], "sweep")
		end
		census.sweep_i = last + 1
		if census.sweep_i > #list then
			census.sweep = nil
		end
	end
	local pending, reasons = census.pending, census.reasons
	if #pending > 0 then
		census.pending, census.reasons = {}, {}
		for i = 1, #pending do
			census_notify(pending[i], reasons[i])
		end
	end
end

function K.on_unit(id, fn)
	local subs = census.subs
	for i = #subs, 1, -1 do
		if subs[i].id == id then
			table.remove(subs, i)
		end
	end
	subs[#subs + 1] = { id = id, fn = fn }
	census.sweep_due = true
	K.every("ModKit_census", 0, census_tick, "game")
end

function K.census_sweep()
	census.sweep_due = true
end

local function read_file(path)
	local f = io.open(path, "rb")
	if not f then
		return nil
	end
	local text = f:read("*all")
	f:close()
	return text
end

local function write_file(path, text)
	local f = io.open(path, "wb")
	if not f then
		return false
	end
	f:write(text)
	f:close()
	return true
end

local function decode(text, decoder)
	if not text or text == "" then
		return nil
	end
	local ok, data = pcall(decoder or json.decode, text)
	if ok and type(data) == "table" then
		return data
	end
end

function K.read_json(path, decoder)
	local text = read_file(path)
	local data = decode(text, decoder) or decode(read_file(path .. ".tmp"), decoder)
	if not data and text and text ~= "" then
		write_file(path .. ".corrupt", text)
		K.log("ModKit", "unreadable save kept as " .. path .. ".corrupt")
	end
	return data
end

function K.write_json(path, data)
	local ok, text = pcall(json.encode, data)
	if not ok or type(text) ~= "string" then
		K.log("ModKit", "could not encode " .. tostring(path))
		return false
	end
	local tmp = path .. ".tmp"
	if not write_file(tmp, text) then
		K.log("ModKit", "could not write " .. tmp)
		return false
	end
	os.remove(path)
	if os.rename(tmp, path) then
		return true
	end
	if write_file(path, text) then
		os.remove(tmp)
		return true
	end
	return false
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in pairs(value) do
		out[k] = copy(v)
	end
	return out
end

local paths = setmetatable({}, { __mode = "k" })

function K.settings(path, defaults, target)
	target = target or {}
	local data = K.read_json(path)
	for k, v in pairs(defaults) do
		local loaded = data and data[k]
		if loaded ~= nil and type(loaded) == type(v) then
			target[k] = loaded
		else
			target[k] = copy(v)
		end
	end
	paths[target] = path
	return target
end

function K.save(settings)
	local path = paths[settings]
	if not path then
		K.log("ModKit", "save called on a table without a path")
		return false
	end
	return K.write_json(path, settings)
end

local menus = {}
local active = {}
local registry = {}

function K.menu(def)
	assert(type(def) == "table" and type(def.id) == "string", "ModKit.menu needs an id")
	menus[#menus + 1] = def
	return def
end

local function current_value(def, item)
	if item.get then
		return item.get()
	elseif item.key and def.settings then
		return def.settings[item.key]
	end
	return item.value
end

local function text_id(strings, explicit, id, text)
	if explicit then
		return explicit
	end
	strings[id] = text or ""
	return id
end

local function on_item(menu_item)
	local entry = registry[menu_item:name()]
	if not entry then
		return
	end
	local item, def = entry.item, entry.def
	local kind = item.type

	if kind == "button" then
		if item.callback then
			K.call(def.id, item.callback, menu_item)
		end
		return
	end

	local value
	if kind == "toggle" then
		value = menu_item:value() == "on"
	elseif kind == "slider" then
		value = tonumber(menu_item:value()) or 0
		if item.round then
			local step = item.round == true and 1 or item.round
			value = math.floor(value / step + 0.5) * step
		end
	else
		value = tonumber(menu_item:value()) or 1
	end

	if item.set then
		item.set(value, menu_item)
	elseif item.key and def.settings then
		def.settings[item.key] = value
	end

	if def.settings and def.save ~= false then
		K.save(def.settings)
	end

	if def.on_change then
		K.call(def.id, def.on_change, item.key or item.id, value, item)
	end
end

local function populate(def, strings)
	local items = def.items
	if type(items) == "function" then
		items = items()
	end
	items = items or {}

	for k, v in pairs(def.strings or {}) do
		strings[k] = v
	end

	local count = #items
	for index, item in ipairs(items) do
		local priority = item.priority or (count - index + 1)
		local kind = item.type

		if kind == "divider" then
			MenuHelper:AddDivider({ id = item.id or (def.id .. "_div" .. index), size = item.size or 16, menu_id = def.id, priority = priority })
		else
			local name = item.id
			local owner = registry[name]
			if owner and owner.def.id ~= def.id then
				K.log("ModKit", "menu item id '" .. name .. "' is used by both " .. owner.def.id .. " and " .. def.id)
			end
			registry[name] = { item = item, def = def }

			local params = {
				id = name,
				title = text_id(strings, item.title_id, name .. "_title", item.title or name),
				desc = text_id(strings, item.desc_id, name .. "_desc", item.desc),
				callback = "modkit_item",
				menu_id = def.id,
				priority = priority,
				disabled = item.disabled,
				localized = true
			}

			if kind == "button" then
				MenuHelper:AddButton(params)
			elseif kind == "toggle" then
				params.value = current_value(def, item) == true
				MenuHelper:AddToggle(params)
			elseif kind == "slider" then
				params.value = tonumber(current_value(def, item)) or item.min or 0
				params.min = item.min or 0
				params.max = item.max or 1
				params.step = item.step or 1
				params.show_value = item.show_value ~= false
				params.display_precision = item.precision
				MenuHelper:AddSlider(params)
			elseif kind == "multi" then
				local choices = item.choice_ids
				if not choices then
					choices = {}
					for i, label in ipairs(item.choices or {}) do
						choices[i] = text_id(strings, nil, name .. "_c" .. i, label)
					end
				end
				params.items = choices
				params.localized_items = true
				params.value = tonumber(current_value(def, item)) or 1
				MenuHelper:AddMultipleChoice(params)
			end
		end
	end
end

Hooks:Add("MenuManagerSetupCustomMenus", "ModKit_Setup", function()
	active = {}
	for _, def in ipairs(menus) do
		active[#active + 1] = def
		if def.children then
			for _, child in ipairs(def.children() or {}) do
				child.parent = child.parent or def.id
				active[#active + 1] = child
			end
		end
	end
	for _, def in ipairs(active) do
		MenuHelper:NewMenu(def.id)
	end
end)

Hooks:Add("MenuManagerPopulateCustomMenus", "ModKit_Populate", function()
	MenuCallbackHandler.modkit_item = function(_, menu_item)
		on_item(menu_item)
	end
	local strings = {}
	for _, def in ipairs(active) do
		populate(def, strings)
	end
	for _, def in ipairs(active) do
		text_id(strings, def.title_id, def.id .. "_title", def.title or def.id)
		text_id(strings, def.desc_id, def.id .. "_desc", def.desc)
	end
	managers.localization:add_localized_strings(strings)
end)

Hooks:Add("MenuManagerBuildCustomMenus", "ModKit_Build", function(_, nodes)
	for _, def in ipairs(active) do
		local node = MenuHelper:BuildMenu(def.id, def.build_params)
		nodes[def.id] = node
		MenuHelper:AddMenuItem(nodes[def.parent or "blt_options"], def.id, def.title_id or (def.id .. "_title"), def.desc_id or (def.id .. "_desc"))
		if def.on_build then
			K.call(def.id, def.on_build, node, nodes)
		end
	end
end)

local function menu_item_of(id)
	local entry = registry[id]
	local menu = entry and rawget(_G, "MenuHelper") and MenuHelper.menus and MenuHelper.menus[entry.def.id]
	return entry, menu and menu:item(id)
end

function K.refresh(id)
	local entry, menu_item = menu_item_of(id)
	if not menu_item then
		return false
	end
	local value = current_value(entry.def, entry.item)
	if entry.item.type == "toggle" then
		menu_item:set_value(value and "on" or "off")
	else
		menu_item:set_value(value)
	end
	return true
end

function K.set(id, value)
	local entry = registry[id]
	if not entry then
		return false
	end
	local item, def = entry.item, entry.def
	if item.set then
		item.set(value)
	elseif item.key and def.settings then
		def.settings[item.key] = value
		if def.save ~= false then
			K.save(def.settings)
		end
	end
	K.refresh(id)
	return true
end

function K.confirm(title, text, on_yes, yes_text, no_text)
	return K.show(title, text, {
		{ text = yes_text or "Yes", callback = on_yes },
		{ text = no_text or "No", is_cancel_button = true }
	})
end

function K.close_option(text)
	return { text = text or "Close", is_cancel_button = true }
end

function K.show(title, text, options)
	return QuickMenu:new(title, text, options or { K.close_option() }, true)
end

local function append(list, value)
	if type(value) ~= "table" or (value[1] == nil and next(value) ~= nil) then
		list[#list + 1] = value
		return
	end
	for _, v in ipairs(value) do
		list[#list + 1] = v
	end
end

function K.pages(def)
	local count = def.count or 0

	if count == 0 then
		local options = {}
		append(options, def.extra)
		options[#options + 1] = K.close_option()
		return K.show(def.title, def.empty_text or "Nothing here yet.", options)
	end

	local per_page = def.per_page or 10
	local pages = math.max(1, math.ceil(count / per_page))
	local page = math.min(math.max(def.page or 1, 1), pages)
	local first = (page - 1) * per_page + 1
	local last = math.min(first + per_page - 1, count)

	local lines = {}
	local options = {}

	if def.header then
		append(lines, def.header(page, pages))
	end

	append(options, def.before and def.before(page))

	for i = first, last do
		if def.line then
			append(lines, def.line(i))
		end
		if def.option then
			append(options, def.option(i, page))
		end
	end

	if page > 1 then
		options[#options + 1] = { text = def.prev_text or "< Previous page", callback = function() def.open(page - 1) end }
	end

	if page < pages then
		options[#options + 1] = { text = def.next_text or "Next page >", callback = function() def.open(page + 1) end }
	end

	append(options, def.extra)
	options[#options + 1] = K.close_option()

	return K.show(def.title, table.concat(lines, "\n"), options)
end
