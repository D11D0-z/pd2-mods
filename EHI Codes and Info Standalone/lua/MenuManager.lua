local EHI = EHI_CAI
if EHI:CheckHook("MenuManager") then
    return
end
dofile(string.format("%smenu/FakeEHITrackerManager.lua", EHI.LuaPath))

local tracker_preview, ehi_panel
local cache = {}

local function ShowOrHideMenuStuff(show)
    local menu_component = managers.menu_component
    local blt_notifications = menu_component:blt_notifications_gui()
    if blt_notifications then
        blt_notifications._panel:set_visible(show)
        if blt_notifications._beardlib_panel then
            blt_notifications._beardlib_panel:set_visible(show)
        end
    end
    local player_profile_gui = menu_component._player_profile_gui
    if player_profile_gui and player_profile_gui._panel then
        player_profile_gui._panel:set_visible(show)
    end
    if PocoHud3 and PocoHud3.dbgLbl and (not cache._poco_time_lock or (cache._poco_time_lock and show)) then
        if show then
            PocoHud3.dbgLbl:set_visible(cache._poco_time_visibility)
            cache._poco_time_visibility = nil
            cache._poco_time_lock = nil
        else
            cache._poco_time_lock = true
            cache._poco_time_visibility = PocoHud3.dbgLbl:visible()
            PocoHud3.dbgLbl:hide()
        end
    end
    local contract_gui = menu_component._contract_gui
    if contract_gui then
        contract_gui._panel:set_visible(show)
        contract_gui._fullscreen_panel:set_visible(show)
    end
    local game_chat_gui = menu_component._game_chat_gui
    if game_chat_gui then
        game_chat_gui._hud_panel:set_visible(show)
    end
    local crime_spree_missions = menu_component._crime_spree_missions
    if crime_spree_missions then
        crime_spree_missions._panel:set_visible(show)
        crime_spree_missions._fullscreen_panel:set_visible(show)
    end
    local crime_spree_details = menu_component._crime_spree_details
    if crime_spree_details then
        crime_spree_details._panel:set_visible(show)
        crime_spree_details._fullscreen_panel:set_visible(show)
        crime_spree_details._ws:panel():set_visible(show)
    end
    local ingame_contract = menu_component._ingame_contract_gui
    if ingame_contract then

        if show then
            menu_component._ws:show()
        else
            menu_component._ws:hide()
        end
    end
    ehi_panel:set_visible(not show)
end

local function check_value(compare, value, type)
    if type == "toggle" then
        value = value == "on"
    end
    local result = true
    local comparator = compare.comparator or "=="
    local value_to_compare = compare.value
    if comparator == "==" then
        result = value == value_to_compare
    elseif comparator == "<" then
        result = value < value_to_compare
    elseif comparator == "<=" then
        result = value <= value_to_compare
    elseif comparator == ">" then
        result = value > value_to_compare
    elseif comparator == ">=" then
        result = value >= value_to_compare
    elseif comparator == "<>" then
        result = value ~= value_to_compare
    end
    return result
end

local function param_data(parent, param_name)
    local param = parent:parameter(param_name)
    if not param then
        param = {}
        parent:set_parameter(param_name, param)
    end
    return param
end

local function CreateMenuFromJson(content, data_table)
    local menu_id = content.menu_id
    local parent_menu = content.parent_menu_id
    local items = content.items
    local menu_priority = content.priority or nil

    Hooks:Add("MenuManagerBuildCustomMenus", "Base_BuildCustomMenus_Json_" .. menu_id, function(menu_manager, nodes)
        local data = {
            focus_changed_callback = content.focus_changed_callback,
            back_callback = content.back_callback,
            area_bg = content.area_bg
        }
        nodes[menu_id] = MenuHelper:BuildMenu(menu_id, data)

        if menu_priority then
            for k, v in pairs(nodes[parent_menu]._items) do
                if menu_priority > (v._priority or 0) then
                    menu_priority = k
                    break
                end
            end
        end

        MenuHelper:AddMenuItem(nodes[parent_menu], menu_id, content.title, content.description, menu_priority)
    end)

    Hooks:Add("MenuManagerPopulateCustomMenus", "Base_PopulateCustomMenus_Json_" .. menu_id, function(menu_manager, nodes)
        MenuHelper:NewMenu(menu_id)
        local all_items = #items
        local previous_items = {}
        for k, item in ipairs(items) do
            local menu_item
            local i_type = item.type
            local id = item.id
            local title = item.title
            local desc = item.description
            local callback = "ehi_cai_set_item_value"
            local priority = item.priority or all_items - k
            local value = item.default_value
            local localized = item.localized
            local disabled = item.disabled
            if data_table and data_table[item.value] ~= nil then
                value = data_table[item.value]
            end
            if i_type == "toggle" then
                menu_item = MenuHelper:AddToggle({
                    id = id,
                    title = title,
                    desc = desc,
                    callback = callback,
                    value = value,
                    menu_id = menu_id,
                    priority = priority,
                    localized = localized,
                    disabled = disabled
                })
            elseif i_type == "slider" then
                menu_item = MenuHelper:AddSlider({
                    id = id,
                    title = title,
                    desc = desc,
                    callback = callback,
                    value = value,
                    min = item.min or 0,
                    max = item.max or 1,
                    step = item.step or 0.1,
                    show_value = true,
                    display_precision = item.display_precision or 0,
                    display_scale = item.display_scale,
                    is_percentage = item.is_percentage,
                    menu_id = menu_id,
                    priority = priority,
                    localized = localized,
                    disabled = disabled
                })
            elseif i_type == "divider" then
                menu_item = MenuHelper:AddDivider({
                    id = "",
                    size = item.size,
                    title = title,
                    menu_id = menu_id,
                    priority = priority,
                    no_text = item.no_text
                })
                menu_item:set_parameter("color", Color.white)
            elseif i_type == "multiple_choice" then
                menu_item = MenuHelper:AddMultipleChoice({
                    id = id,
                    title = title,
                    desc = desc,
                    callback = callback,
                    items = item.items,
                    item_values = item.item_values,
                    value = value,
                    menu_id = menu_id,
                    priority = priority,
                    localized = localized,
                    localized_items = item.localized_items,
                    disabled = disabled
                })
            end
            if menu_item and id then
                previous_items[id] = menu_item
                if item.value then
                    menu_item:set_parameter("option", item.value)
                end
                if item.params or content.global_params then
                    for key, param_value in pairs(item.params or content.global_params) do
                        menu_item:set_parameter(key, param_value)
                    end
                end
                if content.global_params then
                    for key, param_value in pairs(content.global_params) do
                        if not menu_item:parameter(key) then
                            menu_item:set_parameter(key, param_value)
                        end
                    end
                end
                if item.children_f then
                    menu_item:set_parameter("children_f", item.children_f)
                end
                if item.children_f_or then
                    menu_item:set_parameter("children_f_or", item.children_f_or)
                end
                if item.parent and previous_items[item.parent] then
                    local parent = previous_items[item.parent]
                    menu_item:set_enabled(parent:value() == "on")
                    local children = param_data(parent, "children")
                    children[id] = menu_item
                end
                if item.parents then
                    local result, parents, n = true, {}, 1
                    for _, p_id in ipairs(item.parents) do
                        local parent = previous_items[p_id]
                        if parent then
                            result = result and parent:value() == "on" and parent:enabled()
                            parents[n] = parent
                            n = n + 1
                        else
                            EHI:Log(string.format("[Child: %s] Parent %s does not exist! Multi-parent will not work correctly!", id, p_id))
                        end
                    end
                    menu_item:set_enabled(result)
                    for _, p_id in ipairs(item.parents) do
                        local parent = previous_items[p_id]
                        if parent then
                            local multi = param_data(parent, "parents")
                            multi[id] = { child = menu_item, parents = parents }
                        end
                    end
                end
                if item.parent_compare and item.parent_compare.id and previous_items[item.parent_compare.id] then
                    local data = item.parent_compare
                    local parent = previous_items[data.id]
                    local result = check_value(data, parent:value(), parent:type())
                    if data.enabled then
                        result = result and parent:enabled()
                    end
                    menu_item:set_enabled(result)
                    local compare = param_data(parent, "child_compare")
                    compare[id] = {
                        comparator = data.comparator,
                        value = data.value
                    }
                elseif item.parents_compare then
                    local final_result = false
                    for key, data in pairs(item.parents_compare) do
                        local parent = previous_items[key]
                        if parent and check_value(data, parent:value(), parent:type()) then
                            final_result = true
                            break
                        end
                    end
                    menu_item:set_enabled(final_result)
                end
                if item.child_compare then
                    menu_item:set_parameter("child_compare", item.child_compare)
                end
                if item.other_item_compare and item.other_item_compare.id and previous_items[item.other_item_compare.id] then
                    local data = item.other_item_compare
                    previous_items[data.id]:set_enabled(check_value(data, value))
                    local compare = param_data(menu_item, "child_compare")
                    compare[data.id] = {
                        comparator = data.comparator,
                        value = data.value
                    }
                end
                if item.other_items_compare then
                    local compare = param_data(menu_item, "child_compare")
                    for o_id, data in pairs(item.other_items_compare) do
                        previous_items[o_id]:set_enabled(check_value(data, value))
                        compare[o_id] = data
                    end
                end
            end
        end
    end)
end

local function LoadFromJsonFile(file_path, data_table)
    local file = io.open(file_path, "r")
    if file then
        local file_content = file:read("*all")
        file:close()
        CreateMenuFromJson(json.decode(file_content), data_table)
    else
        BLT:Log(LogLevel.ERROR, string.format("Could not load file '%s'", file_path))
    end
end

local Languages =
{
    [2] = "english",
    [3] = "czech",
    [4] = "french",
    [5] = "italian",
    [6] = "russian",
    [7] = "thai",
    [8] = "schinese",
    [9] = "portuguese",
    [10] = "spanish",
    [11] = "japanese"
}

Hooks:Add("LocalizationManagerPostInit", "LocalizationManagerPostInit_EHI_CAI", function(loc)
    local language_filename = nil
    local lang = EHI:GetOption("mod_language")
    local LocPath = EHI.ModPath .. "loc/"
    if lang == 1 then
        local LanguageKey =
        {
            ["PAYDAY 2 THAI LANGUAGE Mod"] = "thai",

        }
        for _, mod in ipairs(BLT and BLT.Mods and BLT.Mods:Mods() or {}) do
            language_filename = mod:IsEnabled() and LanguageKey[mod:GetName()]
            if language_filename then
                break
            end
        end
        if not language_filename then
            for _, filename in ipairs(file.GetFiles(LocPath)) do
                local str = filename:match('^(.*).json$')
                if str and Idstring(str) and Idstring(str):key() == SystemInfo:language():key() then
                    language_filename = str
                    break
                end
            end
        end
        if language_filename then
            loc:load_localization_file(LocPath .. language_filename .. ".json")
        end
    else
        loc:load_localization_file(LocPath .. Languages[lang] .. ".json")
    end
    if lang ~= 2 or not language_filename then
        loc:load_localization_file(LocPath .. "english.json", false)
    end
    loc:load_localization_file(LocPath .. "languages.json")
end)

Hooks:Add("MenuManagerInitialize", "MenuManagerInitialize_EHI_CAI", function(menu_manager)
    LoadFromJsonFile(EHI.ModPath .. "menu.json", EHI.settings)
end)

function MenuCallbackHandler:ehi_cai_set_item_value(item)
    local params, type = item:parameters(), item:type()
    local value
    if type == "slider" then
        value = tonumber(item:raw_value_string())
    elseif type == "toggle" then
        value = item:value() == "on"
    else
        value = item:value()
    end
    local settings_table = EHI.settings
    if params.setting then
        settings_table = settings_table[params.setting]
    elseif params.settings then
        for _, setting in ipairs(params.settings) do
            settings_table = settings_table[setting]
        end
    end
    settings_table[params.option] = value
    if params.call_tracker_function and (params.call_tracker_function.update_trackers or params.call_tracker_function.custom_f or tracker_preview[params.call_tracker_function.f]) then
        if params.call_tracker_function.update_trackers then
            tracker_preview:UpdateTracker(params.call_tracker_function.update_trackers.id, check_value(params.call_tracker_function.update_trackers.compare, value  ))
        elseif params.call_tracker_function.custom_f then
            tracker_preview:CallFunction(params.call_tracker_function.id, params.call_tracker_function.custom_f, value)
        elseif params.call_tracker_function.params then
            tracker_preview[params.call_tracker_function.f](tracker_preview, value, unpack(params.call_tracker_function.params))
        else
            tracker_preview[params.call_tracker_function.f](tracker_preview, value)
        end
    end
    if params.children then
        for _, row_item in pairs(params.children) do
            row_item:set_enabled(value)
        end
    end
    if params.parents then
        for _, data in pairs(params.parents) do
            local result = true
            for _, parent in ipairs(data.parents) do
                result = result and parent:value() == "on" and parent:enabled()
                if result == false then
                    break
                end
            end
            data.child:set_enabled(result)
        end
    end
    if params.child_compare then
        local compare = params.child_compare
        for _, row_item in ipairs(params.gui_node.row_items) do
            local data = compare[row_item.name]
            if data and data.value then
                row_item.item:set_enabled(check_value(data, value  ))
            end
        end
    end
    if params.children_f then
        for name, f in pairs(params.children_f) do
            for _, row_item in ipairs(params.gui_node.row_items) do
                if row_item.name == name and MenuCallbackHandler[f] then
                    row_item.item:set_enabled(value and MenuCallbackHandler[f]())
                    break
                end
            end
        end
    end
    if params.children_f_or then
        for name, f in pairs(params.children_f_or) do
            for _, row_item in ipairs(params.gui_node.row_items) do
                if row_item.name == name and MenuCallbackHandler[f] then
                    row_item.item:set_enabled(value or MenuCallbackHandler[f]())
                    break
                end
            end
        end
    end
    cache.setting_changed = true
end

function MenuCallbackHandler.ehi_cai_changed_focus(node, focus)
    if not ehi_panel then
        local AspectRatio = tweak_data.ehi_cai.shared.AspectRatio
        local aspect_ratio = RenderSettings.resolution.x / RenderSettings.resolution.y
        local _1_33 = 4 / 3
        local AspectRatioEnum, ws
        if aspect_ratio == 1.6 or aspect_ratio == _1_33 then
            AspectRatioEnum = aspect_ratio == 1.6 and AspectRatio._16_10 or AspectRatio._4_3
            ws = managers.gui_data:create_fullscreen_16_9_workspace()
        else
            AspectRatioEnum = AspectRatio.Other
            ws = managers.gui_data:create_fullscreen_workspace()
        end
        ehi_panel = ws:panel():panel()
        if not managers.menu._is_start_menu then
            ehi_panel:set_layer(tweak_data.gui.MENU_COMPONENT_LAYER + 1)
        end
        tracker_preview = FakeEHITrackerManager:new(ehi_panel, AspectRatioEnum)
    end
    if focus then
        ShowOrHideMenuStuff(false)
    end
end

function MenuCallbackHandler:ehi_cai_update_tracker_visibility(item)
    tracker_preview:Redraw()
end

function MenuCallbackHandler.ehi_cai_tracker_vertical_w_anim_choice_1()
    return EHI:GetOption("tracker_alignment") <= 2
end

function MenuCallbackHandler:ehi_cai_save(item)
    ShowOrHideMenuStuff(true)
    EHI:SaveOptions()
    if game_state_machine:verify_game_state(GameStateFilters.any_ingame) and cache.setting_changed and not cache.restart_required_acknowledged then
        cache.restart_required_acknowledged = true
        QuickMenu:new(
            managers.localization:text("ehi_cai_mod_title"),
            managers.localization:text("ehi_cai_level_restart_required"),
            {},
            true
        )
    end
end
