    local _add_name_label_original = HUDManager._add_name_label
    function HUDManager:_add_name_label(...)
        tweak_data.hud.name_label_font_size = NameLabelSize.Options:GetValue("NameLabelSize1") * tweak_data.scale.hud_default_font_multiplier
        return _add_name_label_original(self, ...)
    end
