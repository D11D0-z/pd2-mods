local function init_pshk(self, tweak_data)
  self.global_value_category.mental = {
    name_id = 'mental_category_name',
    sort_number = 5
  }
end

Hooks:PostHook(LootDropTweakData, 'init', '@mental/LootDropTweakData/init/post', init_pshk)
