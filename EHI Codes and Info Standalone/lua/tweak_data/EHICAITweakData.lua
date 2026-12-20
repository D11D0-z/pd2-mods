EHICAITweakData = {}

function EHICAITweakData:new(tweak_data)
    self.default =
    {
        tracker =
        {
            size_h = 32,
            size_w = 64,
            offset = 6,
            gap = 5,

            get_icon = function(icon)
                local ehi_icons = self.icons
                if ehi_icons[icon] then
                    local custom_icon = ehi_icons[icon]
                    return custom_icon.texture, custom_icon.texture_rect
                end
                return tweak_data.hud_icons:get_icon_or(icon, ehi_icons.default.texture, ehi_icons.default.texture_rect)
            end
        }
    }
    self.icons =
    {
        default = { texture = "guis/textures/pd2/pd2_waypoints", texture_rect = { 96, 64, 32, 32 } }
    }
    self.shared =
    {
        AspectRatio =
        {
            _16_10 = 1,
            _4_3 = 2,
            Other = 3
        },

        ConvertSafeRectToFull = function(x, y, aspect_ratio)
            if self.shared.AspectRatio._4_3 == aspect_ratio then
                return managers.gui_data:safe_to_full_16_9(x, y)
            end
            return managers.gui_data:safe_to_full(x, y)
        end
    }
    local preplanning = tweak_data.preplanning
    local path = preplanning.gui.type_icons_path
    self.icons.code = { texture = path, texture_rect = preplanning:get_type_texture_rect(84) }
    self.__color_redirect =
    {
        [Color.blue] = Color(0, 1, 1)
    }
    return self
end

function EHICAITweakData:ColorRedirect(color)
    return self.__color_redirect[color] or color
end
