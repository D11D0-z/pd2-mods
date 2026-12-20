if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

_G.ContractBrokerPages = _G.ContractBrokerPages or {}
local CBP = _G.ContractBrokerPages

CBP.file = SavePath .. "contract_broker_pages.json"
CBP.VANILLA_TABS = CBP.VANILLA_TABS or ContractBrokerGui.tabs
CBP.MAX_PAGES = 16
CBP.last_page = CBP.last_page or 1

local VIEW, EDIT = 1, 2
local padding = 10

local function log_err(msg)
	log("[ContractBrokerPages] " .. tostring(msg))
end

function CBP.load()
	CBP.pages = {}
	local data = ModKit.read_json(CBP.file)
	if data and type(data.pages) == "table" then
		for _, p in ipairs(data.pages) do
			if type(p) == "table" and #CBP.pages < CBP.MAX_PAGES then
				local jobs = {}
				for _, j in ipairs(type(p.jobs) == "table" and p.jobs or {}) do
					if type(j) == "string" then
						table.insert(jobs, j)
					end
				end
				table.insert(CBP.pages, { name = tostring(p.name or "PAGE"), jobs = jobs })
			end
		end
	end
end

function CBP.save()
	ModKit.write_json(CBP.file, { pages = CBP.pages })
end

function CBP.fill()
	local changed = false
	while #CBP.pages > CBP.MAX_PAGES do
		table.remove(CBP.pages)
		changed = true
	end
	while #CBP.pages < CBP.MAX_PAGES do
		table.insert(CBP.pages, { name = "Page " .. (#CBP.pages + 1), jobs = {} })
		changed = true
	end
	return changed
end

if not CBP.pages then
	CBP.load()
end
if CBP.fill() then
	CBP.save()
end

local function add_strings()
	local strings = {
		cbp_tab_pages = "My pages"
	}
	for i, page in ipairs(CBP.pages) do
		strings["cbp_page_" .. i] = page.name
	end
	managers.localization:add_localized_strings(strings)
end

function CBP.build_tabs()
	add_strings()
	local tabs = {}
	for _, t in ipairs(CBP.VANILLA_TABS) do
		table.insert(tabs, t)
	end
	table.insert(tabs, { "cbp_tab_pages", "_cbp_setup_pages" })
	return tabs
end

local function on_pages_tab(gui)
	return gui._cbp_enabled and gui.tabs and gui.tabs[gui._current_tab] and gui.tabs[gui._current_tab][2] == "_cbp_setup_pages"
end

local function search_selected(gui)
	return gui._search_filter_visible and gui._current_filter == #gui._filter_buttons
end

local function page_index(gui)
	if not on_pages_tab(gui) then
		return nil
	end
	local i = gui._cbp_page
	if i and i >= 1 and i <= #CBP.pages then
		return i
	end
end

local function current_mode(gui)
	if search_selected(gui) then
		return EDIT
	end
	return gui._cbp_mode_sel or VIEW
end

local function order_map(page)
	local map = {}
	for i, job_id in ipairs(page.jobs) do
		if map[job_id] == nil then
			map[job_id] = i
		end
	end
	return map
end

local function count_of(page, job_id)
	local n = 0
	for _, j in ipairs(page.jobs) do
		if j == job_id then
			n = n + 1
		end
	end
	return n
end

local function fine(text)
	local _, _, w, h = text:text_rect()
	text:set_size(w, h)
end

local orig_init = ContractBrokerGui.init
function ContractBrokerGui:init(ws, fullscreen_ws, node, ...)
	local params = node and node:parameters() or {}
	local component_data = params.menu_component_data or {}
	local custom = not component_data.tabs
	local vanilla = ContractBrokerGui.tabs

	if custom then
		ContractBrokerGui.tabs = CBP.build_tabs()

		if not Global.contract_broker then
			Global.contract_broker = { tab = #ContractBrokerGui.tabs }
		end
	end
	self._cbp_enabled = custom

	local ok, err = pcall(orig_init, self, ws, fullscreen_ws, node, ...)
	ContractBrokerGui.tabs = vanilla
	if not ok then
		error(err, 0)
	end
end

local orig_setup_tabs = ContractBrokerGui._setup_tabs
function ContractBrokerGui:_setup_tabs(...)
	local r = orig_setup_tabs(self, ...)
	if not self._cbp_enabled then
		return r
	end

	local idx = #self._tab_buttons
	local old = self._tab_buttons[idx]
	if not old or old:text() ~= managers.localization:to_upper_text("cbp_tab_pages") then
		return r
	end

	if alive(self._cbp_pages_btn) then
		self._panel:remove(self._cbp_pages_btn)
	end
	local filters = self._panels.filters

	local btn = self._panel:text({
		text = old:text(),
		font = tweak_data.menu.pd2_medium_font,
		font_size = tweak_data.menu.pd2_medium_font_size,
		color = tweak_data.screen_colors.text,
		alpha = 0.8,
		layer = 2
	})
	fine(btn)
	btn:set_right(filters:right() - 4)
	btn:set_y(self._panels.tabs:y() + padding)
	self._cbp_pages_btn = btn

	for _, b in ipairs(self._buttons) do
		if b.element == old then
			b.element = btn
		end
	end
	self._tab_buttons[idx] = btn
	if alive(old:parent()) then
		self._panels.tabs:remove(old:parent())
	end
	return r
end

local orig_refresh = ContractBrokerGui.refresh
function ContractBrokerGui:refresh(...)
	local r = orig_refresh(self, ...)
	if alive(self._filter_selection_bg) then
		local tall = on_pages_tab(self) and self._cbp_row_h
		self._filter_selection_bg:set_h(tall or tweak_data.menu.pd2_small_font_size)
	end
	self:_cbp_update_side()
	return r
end

function ContractBrokerGui:_cbp_setup_pages()
	add_strings()
	local last_y = 0
	for i = 1, #CBP.pages do
		local btn = self:_add_filter_button("cbp_page_" .. i, last_y)
		last_y = btn:bottom() + 1
	end

	local n = #self._filter_buttons
	local avail = self._panels.filters:h()
	local searching = self._search and alive(self._search.text) and #self._search.text:text() > 0
	local slots = n + (searching and 1 or 0)
	if n > 0 then
		local row_h = math.floor((avail - (slots - 1)) / slots)
		local font, size = tweak_data.menu.pd2_medium_font, tweak_data.menu.pd2_medium_font_size
		if row_h < size + 2 then
			font, size = tweak_data.menu.pd2_small_font, math.min(tweak_data.menu.pd2_small_font_size, row_h)
		end

		local step = (avail + 1) / slots
		for i, panel in ipairs(self._filter_buttons) do
			local top = math.floor((i - 1) * step + 0.5)
			local bottom = math.floor(i * step + 0.5) - 1
			local text = panel:child("text")
			text:set_font(Idstring(font))
			text:set_font_size(size)
			fine(text)
			panel:set_y(top)
			panel:set_h(bottom - top)
			text:set_right(panel:w() - 4)
			text:set_center_y(panel:h() / 2)
		end
		self._cbp_row_h = row_h
	else
		self._cbp_row_h = nil
	end
	if alive(self._filter_selection_bg) then
		self._filter_selection_bg:set_h(self._cbp_row_h or tweak_data.menu.pd2_small_font_size)
	end

	if #CBP.pages > 0 then
		self._current_filter = math.clamp(CBP.last_page or 1, 1, #CBP.pages)
		self._cbp_page = self._current_filter
	else
		self._current_filter = 0
		self._cbp_page = nil
	end
	self:_cbp_apply_mode()
end

local orig_setup_filters = ContractBrokerGui._setup_filters
function ContractBrokerGui:_setup_filters(...)
	if alive(self._filter_selection_bg) then
		self._filter_selection_bg:set_h(tweak_data.menu.pd2_small_font_size)
	end
	return orig_setup_filters(self, ...)
end

function ContractBrokerGui:_cbp_apply_mode()
	if not on_pages_tab(self) then
		return
	end
	self._active_filters = {}
	local pi = page_index(self)
	if not pi then
		self:add_filter("job_id", function()
			return false
		end)
		return
	end

	if current_mode(self) == EDIT then
		self:set_sorting_function(ContractBrokerGui.perform_standard_sort)
	else
		local order = order_map(CBP.pages[pi])
		self:add_filter("job_id", function(_, job_id)
			return order[job_id] ~= nil
		end)
		self:set_sorting_function(function(x, y)
			return (order[x.job_id] or 0) < (order[y.job_id] or 0)
		end)
	end
end

local orig_change_filter = ContractBrokerGui._setup_change_filter
function ContractBrokerGui:_setup_change_filter(...)
	if on_pages_tab(self) and not search_selected(self) then
		local f = self._current_filter
		if f and f >= 1 and f <= #CBP.pages then
			if f ~= self._cbp_page then
				self._cbp_mode_sel = VIEW
			end
			self._cbp_page = f
			CBP.last_page = f
		end
	end
	self:_cbp_apply_mode()
	return orig_change_filter(self, ...)
end

function ContractBrokerGui:_cbp_reload_pages()
	if on_pages_tab(self) then
		self:_setup_change_tab()
	end
end

local ACTIONS = {
	{ id = "view", text = "Heists on page", needs_page = true },
	{ id = "edit", text = "Add / remove heists", needs_page = true },
	{ id = "rename", text = "Rename page", needs_page = true },
	{ id = "up", text = "Move page up", needs_page = true },
	{ id = "down", text = "Move page down", needs_page = true }}

function ContractBrokerGui:_cbp_update_side()
	if alive(self._cbp_side) then
		self._panel:remove(self._cbp_side)
	end
	self._cbp_side = nil
	self._cbp_side_buttons = nil

	if not on_pages_tab(self) then
		return
	end

	local main = self._panels.main
	local x = main:right() + padding
	local side = self._panel:panel({
		x = x,
		y = main:top(),
		w = math.max(100, self._panel:w() - x - padding),
		h = main:h(),
		layer = main:layer()
	})
	self._cbp_side = side
	self._cbp_side_buttons = {}

	local pi = page_index(self)
	local mode = current_mode(self)
	local y = 0
	for _, a in ipairs(ACTIONS) do
		if not a.needs_page or pi then
			local label = a.text
			local enabled = true
			local selected = (a.id == "view" and mode == VIEW) or (a.id == "edit" and mode == EDIT)
			local panel = side:panel({ y = y, h = tweak_data.menu.pd2_small_font_size })
			local bg = panel:rect({
				alpha = 0.4,
				blend_mode = "add",
				layer = 1,
				color = tweak_data.screen_colors.button_stage_3,
				visible = selected
			})
			local text = panel:text({
				name = "text",
				layer = 2,
				x = 4,
				text = utf8.to_upper(label),
				font = tweak_data.menu.pd2_small_font,
				font_size = tweak_data.menu.pd2_small_font_size,
				color = selected and tweak_data.screen_colors.button_stage_2 or tweak_data.screen_colors.button_stage_3,
				blend_mode = selected and "add" or "normal",
				alpha = enabled and 1 or 0.7
			})
			fine(text)
			text:set_h(panel:h())
			table.insert(self._cbp_side_buttons, { id = a.id, panel = panel, text = text, bg = bg, selected = selected, enabled = enabled })
			y = panel:bottom() + 1
		end
	end
end

function ContractBrokerGui:_cbp_rename(pi)
	local page = pi and CBP.pages[pi]
	if not page then
		return
	end
	local dialogs = BeardLib and BeardLib.managers and BeardLib.managers.dialog
	if not (dialogs and dialogs.input) then
		log_err("BeardLib input dialog not available; rename the page in " .. CBP.file)
		return
	end
	dialogs.input:Show({
		title = "Page name",
		text = page.name,
		callback = function(value)
			value = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
			if value ~= "" then
				page.name = value
				CBP.save()
				local gui = managers.menu_component and managers.menu_component:contract_broker_gui()
				if gui and gui._cbp_enabled then
					gui:_cbp_reload_pages()
				end
			end
		end
	})
end

function ContractBrokerGui:_cbp_side_action(id)
	local pi = page_index(self)
	if not pi then
		return false
	elseif id == "view" or id == "edit" then
		if search_selected(self) then
			self._current_filter = pi
		end
		self._cbp_mode_sel = id == "view" and VIEW or EDIT
		self:_setup_change_filter()
	elseif id == "rename" then
		self:_cbp_rename(pi)
	elseif id == "up" or id == "down" then
		local other = pi + (id == "up" and -1 or 1)
		if other < 1 or other > #CBP.pages then
			return false
		end
		CBP.pages[pi], CBP.pages[other] = CBP.pages[other], CBP.pages[pi]
		CBP.save()
		CBP.last_page = other
		self:_cbp_reload_pages()
	end
	return true
end

local function small_text(panel, text, color)
	local t = panel:text({
		text = text,
		font = tweak_data.menu.pd2_small_font,
		font_size = tweak_data.menu.pd2_small_font_size,
		color = color or tweak_data.screen_colors.button_stage_3,
		layer = 20
	})
	fine(t)
	return t
end

function ContractBrokerGui:_cbp_decorate(item)
	if item._cbp_widgets then
		for _, w in ipairs(item._cbp_widgets) do
			if alive(w) then
				item._panel:remove(w)
			end
		end
	end
	item._cbp_widgets = {}
	item._cbp_buttons = nil

	local pi = page_index(self)
	if not pi or not alive(item._panel) then
		return
	end

	local panel = item._panel
	local job_id = item._job_data.job_id

	local w, h = panel:w(), panel:h()
	local view = current_mode(self) ~= EDIT
	local ARROW_W = 30

	if view and not item._cbp_shifted then
		for _, child in ipairs(panel:children()) do
			if child.type_name ~= "Rect" and child:left() > w * 0.3 and child:right() >= w - padding - 2 then
				child:set_x(child:x() - ARROW_W - 8)
			end
		end
		item._cbp_shifted = true
	end

	local anchor_right, anchor_cy = w * 0.6, h - 20
	for _, child in ipairs(panel:children()) do
		if child.type_name == "Panel" and child:left() > w * 0.3 and child:center_y() > h / 2 and child.children then
			local min_x
			for _, c in ipairs(child:children()) do
				if c:visible() and c:w() > 0 and (c.type_name ~= "Text" or c:text() ~= "") then

					local left = c:x()
					if c.type_name == "Text" then
						local _, _, tw = c:text_rect()
						left = c:right() - tw
					end
					min_x = math.min(min_x or left, left)
				end
			end
			if min_x then
				anchor_right = child:x() + min_x - 16
				anchor_cy = child:center_y()
			end
			break
		end
	end

	item._cbp_buttons = {}
	item._cbp_trash = nil

	local function add_trash(right)
		local trash = panel:panel({ w = 14, h = 18, layer = 16 })
		trash:set_right(right)
		trash:set_center_y(anchor_cy)
		local white = tweak_data.screen_colors.text
		local parts = {
			trash:rect({ x = 5, y = 0, w = 4, h = 2, color = white }),
			trash:rect({ x = 0, y = 2, w = 14, h = 2, color = white }),
			trash:rect({ x = 2, y = 5, w = 10, h = 13, color = white })
		}
		for _, sx in ipairs({ 4, 7 }) do
			trash:rect({ x = sx + 0.5, y = 7, w = 1, h = 9, color = Color.black, alpha = 0.75, layer = 1 })
		end
		item._cbp_buttons.remove = trash
		item._cbp_trash = parts
		table.insert(item._cbp_widgets, trash)
		return trash
	end

	if not view then

		local n = count_of(CBP.pages[pi], job_id)
		local right = anchor_right
		if n > 0 then
			right = add_trash(anchor_right + 16 - 10):left() - 10
		end

		local name_right = 0
		for _, child in ipairs(panel:children()) do
			if child.type_name == "Text" and child:left() < w * 0.5 and child:center_y() > h / 2 then
				local _, _, tw = child:text_rect()
				name_right = math.max(name_right, child:left() + tw)
			end
		end
		local options = n == 0 and { "[ + ADD ]", "[ + ]" } or { "ON PAGE x" .. n .. "  [ + ]", "x" .. n .. " [ + ]", "x" .. n }
		local t
		for k, label in ipairs(options) do
			if t then
				panel:remove(t)
			end
			t = small_text(panel, label, n > 0 and tweak_data.screen_colors.button_stage_2 or tweak_data.screen_colors.button_stage_3)
			t:set_right(right)
			t:set_center_y(anchor_cy)
			if t:left() >= name_right + 12 then
				break
			end
		end
		table.insert(item._cbp_widgets, t)
	else
		item._cbp_arrows = {}
		add_trash(anchor_right + 16 - 10)

		local index = item._cbp_index or 0
		local first = index <= 1
		local last = index >= #CBP.pages[pi].jobs
		local strip = panel:panel({
			y = padding,
			w = ARROW_W,
			h = h - padding,
			layer = 15
		})
		strip:set_right(w - padding)
		table.insert(item._cbp_widgets, strip)

		local icon = tweak_data.hud_icons.scrollbar_arrow
		local r = icon.texture_rect
		local flipped = { r[1], r[2] + r[4], r[3], -r[4] }
		for k, def in ipairs({ { "up", r, first }, { "down", flipped, last } }) do
			local half = strip:panel({ y = (k - 1) * strip:h() / 2, h = strip:h() / 2, layer = 1 })
			local arrow = half:bitmap({
				texture = icon.texture,
				texture_rect = def[2],
				w = 18,
				h = 20,
				layer = 2,
				color = tweak_data.screen_colors.button_stage_2,
				alpha = def[3] and 0.25 or 0.75
			})
			arrow:set_center(half:w() / 2, half:h() / 2)
			item._cbp_buttons[def[1]] = half
			item._cbp_arrows[def[1]] = { bitmap = arrow, disabled = def[3] }
		end
	end
end

local orig_setup_jobs = ContractBrokerGui._setup_jobs

function ContractBrokerGui:_cbp_setup_page_rows()
	if alive(self._jobs_spacer) then
		self._panels.canvas:remove(self._jobs_spacer)
	end
	for _, item in ipairs(self._heist_items) do
		item:destroy()
	end
	self._heist_items = {}
	self._panels.scroll:scroll_to(0)

	local by_id = {}
	for _, job_data in ipairs(self._job_data) do
		by_id[job_data.job_id] = job_data
	end
	for index, job_id in ipairs(CBP.pages[page_index(self)].jobs) do
		local job_data = by_id[job_id]
		if job_data then
			local item = ContractBrokerHeistItem:new(self._panels.canvas, job_data, #self._heist_items + 1)
			item._cbp_index = index
			table.insert(self._heist_items, item)
		end
	end

	if #self._heist_items > 0 then
		self._jobs_spacer = self._panels.canvas:panel({
			y = self._heist_items[#self._heist_items]._panel:bottom(),
			h = padding
		})
	end
	self._panels.scroll:update_canvas_size()
	self._panels.scroll:update_canvas_size()
end

function ContractBrokerGui:_setup_jobs(...)
	local r
	if page_index(self) and current_mode(self) == VIEW then
		self:_cbp_setup_page_rows()
	else
		r = orig_setup_jobs(self, ...)
	end
	if alive(self._cbp_hint) then
		self._panels.main:remove(self._cbp_hint)
	end
	self._cbp_hint = nil
	if page_index(self) then
		for _, item in ipairs(self._heist_items) do
			self:_cbp_decorate(item)
		end
		if #self._heist_items == 0 and current_mode(self) == VIEW then
			local hint = self._panels.main:text({
				text = "NO HEISTS ON THIS PAGE YET - USE \"ADD / REMOVE HEISTS\" ON THE RIGHT",
				font = tweak_data.menu.pd2_small_font,
				font_size = tweak_data.menu.pd2_small_font_size,
				color = tweak_data.screen_colors.text,
				alpha = 0.6,
				align = "center",
				layer = 20
			})
			fine(hint)
			hint:set_center_x(self._panels.main:w() / 2)
			hint:set_top(padding * 2)
			self._cbp_hint = hint
		end
	end
	return r
end

function ContractBrokerGui:_cbp_refresh_jobs()
	local y = self._panels.scroll:canvas():y()
	self:_cbp_apply_mode()
	self:_setup_jobs()
	self._panels.scroll:scroll_to(-y)
	self:refresh()
end

local function move_index(page, i, delta)
	local k = i + delta
	if not page.jobs[i] or k < 1 or k > #page.jobs then
		return false
	end
	page.jobs[i], page.jobs[k] = page.jobs[k], page.jobs[i]
	return true
end

local function remove_index(page, i)
	if not page.jobs[i] then
		return false
	end
	table.remove(page.jobs, i)
	return true
end

local function remove_last(page, job_id)
	for i = #page.jobs, 1, -1 do
		if page.jobs[i] == job_id then
			table.remove(page.jobs, i)
			return true
		end
	end
	return false
end

local orig_mouse_clicked = ContractBrokerGui.mouse_clicked
function ContractBrokerGui:mouse_clicked(o, button, x, y, ...)
	if on_pages_tab(self) and not self._scroll_event then

		if self._cbp_side_buttons then
			for _, b in ipairs(self._cbp_side_buttons) do
				if alive(b.panel) and b.panel:inside(x, y) then
					self:disconnect_search_input()
					local ok = b.enabled and self:_cbp_side_action(b.id)
					managers.menu:post_event(ok and "menu_enter" or "menu_error")
					return true
				end
			end
		end

		local pi = page_index(self)
		if pi and self._panels.main:inside(x, y) then
			local page = CBP.pages[pi]
			for _, item in ipairs(self._heist_items) do
				local job_id = item._job_data and item._job_data.job_id
				if job_id and alive(item._panel) and item._panel:inside(x, y) then
					if current_mode(self) == EDIT then
						self:disconnect_search_input()
						local trash = item._cbp_buttons and item._cbp_buttons.remove
						if alive(trash) and trash:inside(x, y) then
							remove_last(page, job_id)
						else
							table.insert(page.jobs, job_id)
						end
						CBP.save()
						self:_cbp_decorate(item)
						managers.menu:post_event("menu_enter")
						return true
					elseif item._cbp_buttons then
						for action, btn in pairs(item._cbp_buttons) do
							if alive(btn) and btn:inside(x, y) then
								self:disconnect_search_input()
								local ok = true
								local index = item._cbp_index
								if action == "remove" then
									ok = index and remove_index(page, index)
								else
									ok = index and move_index(page, index, action == "up" and -1 or 1)
								end
								if ok then
									CBP.save()
									self:_cbp_refresh_jobs()
								end
								managers.menu:post_event(ok and "menu_enter" or "menu_error")
								return true
							end
						end
					end
				end
			end
		end
	end
	return orig_mouse_clicked(self, o, button, x, y, ...)
end

local orig_mouse_moved = ContractBrokerGui.mouse_moved
function ContractBrokerGui:mouse_moved(button, x, y, ...)
	local used, pointer = orig_mouse_moved(self, button, x, y, ...)

	if page_index(self) then
		local in_list = self._panels.main:inside(x, y)
		for _, item in ipairs(self._heist_items) do
			local trash = item._cbp_buttons and item._cbp_buttons.remove
			if item._cbp_trash and alive(trash) then
				local over = in_list and trash:inside(x, y)
				for _, part in ipairs(item._cbp_trash) do
					part:set_color(over and tweak_data.screen_colors.button_stage_2 or tweak_data.screen_colors.text)
				end
				if over then
					used, pointer = true, "link"
				end
			end
			if item._cbp_arrows then
				for id, a in pairs(item._cbp_arrows) do
					local half = item._cbp_buttons and item._cbp_buttons[id]
					local over = in_list and not a.disabled and alive(half) and half:inside(x, y)
					if alive(a.bitmap) then
						a.bitmap:set_alpha(a.disabled and 0.25 or over and 1 or 0.75)
					end
					if over then
						used, pointer = true, "link"
					end
				end
			end
		end
	end

	if self._cbp_side_buttons then
		for _, b in ipairs(self._cbp_side_buttons) do
			if alive(b.panel) then
				local over = not used and b.enabled and b.panel:inside(x, y)
				b.text:set_color((over or b.selected) and tweak_data.screen_colors.button_stage_2 or tweak_data.screen_colors.button_stage_3)
				b.bg:set_visible(over or b.selected)
				if over then
					used, pointer = true, "link"
				end
			end
		end
	end

	return used, pointer
end
