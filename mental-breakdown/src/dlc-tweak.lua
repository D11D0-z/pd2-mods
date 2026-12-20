local function init_pshk(self, tweak_data)
  for name, _ in pairs(MB.skins) do
    table.insert(self.starter_kit.content.loot_drops, {
      type_items = 'weapon_skins',
      item_entry = name,
      global_value = 'normal'
    })
  end
end

Hooks:PostHook(DLCTweakData, 'init', '@mental/DLCTweakData/init/post', init_pshk)
