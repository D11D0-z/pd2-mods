if not _G.InfamyTimer then
	dofile(ModPath .. "lua/core.lua")
end

local T = _G.InfamyTimer

if not ContractBoxGui or ContractBoxGui._infamy_timer_hooked then
	return
end

ContractBoxGui._infamy_timer_hooked = true

local TEXT_NAME = "infamy_timer_lobby_text"
local GAP = 4

local function top_of_box(box)
	local panel = box._contract_panel
	local top = panel:y()

	if box._contract_text_header and alive(box._contract_text_header) then
		top = math.min(top, box._contract_text_header:y())
	end

	for _, child in ipairs(panel:children()) do
		if child.set_image ~= nil and child:layer() == -999 and child:visible() then
			top = math.min(top, panel:y() + child:y())
		end
	end

	return top
end

function T.refresh_lobby_text()
	local box = T.lobby_box

	if not box or not box._panel or not alive(box._panel) then
		T.lobby_box = nil
		return
	end

	local parent = box._panel
	local panel = box._contract_panel
	local label = parent:child(TEXT_NAME)

	if not panel or not alive(panel) or panel:h() <= 0 then
		if label then
			parent:remove(label)
		end

		return
	end

	label = T.draw_rows(parent, TEXT_NAME, 1, true)

	if not label then
		return
	end

	label:set_visible(panel:visible())
	label:set_left(panel:left())
	label:set_bottom(top_of_box(box) - GAP)
end

Hooks:PostHook(ContractBoxGui, "create_contract_box", "InfamyTimer_contract_box", function(self)
	T.lobby_box = self
	T._next_lobby_refresh = 0
end)
