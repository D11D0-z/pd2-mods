local _on_sell_mask = MoneyManager.on_sell_mask
function MoneyManager:on_sell_mask(mask_id, ...)
    if not mask_id then
        mask_id = "dallas"
    end
    return _on_sell_mask(self, mask_id, ...)
end

local _get_mask_sell_value = MoneyManager.get_mask_sell_value
function MoneyManager:get_mask_sell_value(mask_id, ...)
    if not mask_id then
        mask_id = "dallas"
    end
    return _get_mask_sell_value(self, mask_id, ...)
end
