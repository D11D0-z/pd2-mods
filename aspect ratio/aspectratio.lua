if RequiredScript:match("menumanager$") then
    local save_file = SavePath .. "aspect_ratio.txt"
    local config = { aspect = 1.333, when = 1 }
    local function save()
        local file = io.open(save_file, "w+")
        if file then
            file:write(json.encode(config))
            file:close()
        end
    end

    local function load()
        local file = io.open(save_file, "r")
        if not file then return end
        local content = file:read("*all")
        file:close()
        local loaded = json.decode(content)
        if type(loaded) == "table" then
            for k, v in pairs(loaded) do
                config[k] = v
            end
        end
    end

    local function apply(value)
        for _, vp in ipairs(managers.viewport:viewports()) do
            local cam = vp:camera()
            if cam then
                cam:set_width_multiplier(CoreMath.width_mul(value))
            end
        end
    end

    load()

    Hooks:Add("MenuManagerSetupCustomMenus", "aspect_ratio", function()
        MenuHelper:NewMenu("aspect_ratio")
    end)

    Hooks:Add("LocalizationManagerPostInit", "aspect_ratio", function(loc)
        loc:add_localized_strings({
            aspect_ratio = "Custom Aspect Ratio",
            aspect_ratio_title = "Custom Aspect Ratio",
            aspect_ratio_desc = "1.777 - 16:9; 1.333 - 4:3",
            when_title = "When",
            when_desc = ">w< uwu ^^ nya",
            when_ingame = "In heist only", when_inmenu_XDD = "In menu only", when_always = "Always"
        })
    end)

    Hooks:Add("MenuManagerPopulateCustomMenus", "aspect_ratio", function()
        MenuCallbackHandler.aspect_ratio = function(_, item)
            config.aspect = item:value()
            save()
        end

        MenuCallbackHandler.when = function(_, item)
            config.when = item:value()
            save()
        end

        MenuHelper:AddSlider({
            id = "aspect_ratio_v",
            title = "aspect_ratio_title",
            desc = "aspect_ratio_desc",
            callback = "aspect_ratio",
            value = config.aspect,
            min = 0.01,
            max = 3.99,
            step = 0.01,
            show_value = true,
            menu_id = "aspect_ratio",
            priority = 2
        })

        MenuHelper:AddMultipleChoice({
            id = "aspect_ratio_w",
            title = "when_title",
            desc = "when_desc",
            callback = "when",
            items = {"when_ingame", "when_inmenu_XDD", "when_always"},
            value = config.when,
            menu_id = "aspect_ratio",
            priority = 1,
        })
    end)

    Hooks:Add("MenuManagerBuildCustomMenus", "aspect_ratio", function(_, nodes)
        nodes["aspect_ratio"] = MenuHelper:BuildMenu("aspect_ratio", { area_bg = "full" })
        MenuHelper:AddMenuItem(nodes.blt_options, "aspect_ratio", "aspect_ratio", "aspect_ratio")
    end)

    local last_value, last_count, next_refresh = nil, nil, 0

    Hooks:PostHook(MenuManager, "update", "aspect_ratio", function(self, t)
        if not managers.viewport then
            return
        end

        local in_heist = Utils:IsInHeist()
        local value
        if config.when == 3 or (config.when == 1 and in_heist) or (config.when == 2 and not in_heist) then
            value = config.aspect
        else
            value = 1.777
        end

        local count = #managers.viewport:viewports()
        t = t or 0
        if value ~= last_value or count ~= last_count or t >= next_refresh then
            last_value, last_count, next_refresh = value, count, t + 0.1
            apply(value)
        end
    end)
end
