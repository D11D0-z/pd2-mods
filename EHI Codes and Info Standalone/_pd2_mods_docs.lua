_G.blt = {}
_G.blt.vm = {}
_G.blt.vm.dofile = dofile
_G.blt.vm.loadfile = loadfile

_G.json = {}

function json.encode(data)
end

function json.decode(data)
end

_G.ModInstance = {}

_G.BLT = {}

function BLT:Log(level, ...)
end

_G.DelayedCalls = {}

_G.Hooks = {}

function Hooks:PostHook(object, func, id, post_call)
end

function Hooks:PreHook(object, func, id, pre_call)
end

function Hooks:Remove(id)
end

function Hooks:GetReturn()
end

function Hooks:OverrideFunction(object, func, override)
end

_G.NetworkHelper = {}

function NetworkHelper:SendToPeersExcept(peer_id, id, data)
end

function NetworkHelper:AddReceiveHook(message_id, hook_id, func)
end

function NetworkHelper:RemoveReceiveHook(hook_id, message_id)
end

function NetworkHelper:StringToColour(str)
end

function math.round_with_precision(num, idp)
end

function io.load_as_json(path)
end

MenuHelper = {}

function MenuHelper:BuildMenu(menu_id, data)
end

function MenuHelper:GetMenu(menu_id)
end

function MenuHelper:NewMenu(menu_id)
end

function MenuHelper:LoadFromJsonFile(file_path, parent_class, data_table)
end

function MenuHelper:AddButton(button_data)
end

function MenuHelper:AddDivider(divider_data)
end

function MenuHelper:AddToggle(toggle_data)
end

function MenuHelper:AddSlider(slider_data)
end

function MenuHelper:AddMultipleChoice(multi_data)
end

function MenuHelper:AddKeybinding(bind_data)
end

function MenuHelper:AddInput(input_data)
end

function MenuHelper:AddMenuItem(parent_menu, child_menu, name, desc, menu_position, subposition)
end

function MenuHelper:ResetItemsToDefaultValue(item, items_table, value)
end

BLTNotificationsGui = {}

QuickMenu = {}

_G.Utils = {}

function Utils:GetNestedValue(tbl, ...)
end

function Utils.PrintTable(tbl, maxDepth)
end
