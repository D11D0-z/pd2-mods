dofile(ModPath .. 'lua/core.lua')

local ST = StatTrak

-- The attachment is always owned and never used up.
local orig_get_item_amount = BlackMarketManager.get_item_amount
function BlackMarketManager:get_item_amount(global_value, category, id, ...)
	if category == 'weapon_mods' and id == ST.PART_ID then return 1 end
	return orig_get_item_amount(self, global_value, category, id, ...)
end

local orig_has_item = BlackMarketManager.has_item
function BlackMarketManager:has_item(global_value, category, id, ...)
	if category == 'weapon_mods' and id == ST.PART_ID then return true end
	return orig_has_item(self, global_value, category, id, ...)
end

-- Remember which gun the menu is showing, so the preview shows its counter.
Hooks:PreHook(BlackMarketManager, 'view_weapon', 'StatTrak_view_weapon', function(self, category, slot)
	ST:remember_viewed(category, slot)
end)

-- A sold gun's counter goes with it.
Hooks:PreHook(BlackMarketManager, 'on_sell_weapon', 'StatTrak_sell', function(self, category, slot)
	ST:forget_slot(category, slot)
end)
