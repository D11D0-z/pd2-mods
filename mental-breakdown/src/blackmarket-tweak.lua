local function _setup_weapon_color_skins_pshk(self, tweak_data)
  table.insert(self.weapon_color_groups, 2, 'mental')

  for name, data in pairs(MB.skins) do
    local skin = {}

    skin.name_id = 'mental_name_' .. name
    skin.group_id = 'mental'
    skin.global_value = 'normal'
    skin.weapon_ids = { 'akm_gold', 'money' }
    skin.use_blacklist = true
    skin.is_a_unlockable = true
    skin.is_a_color_skin = true
    skin.rarity = 'legendary'
    skin.color = Color '000'
    skin.texture_bundle_folder = MB.dlc
    skin.color_skin_data = {}

    skin.custom = true

    skin.mental_data = data

    self.weapon_skins[name] = skin
    table.insert(self.weapon_colors, name)
  end
end

Hooks:PostHook(BlackMarketTweakData, '_setup_weapon_color_skins', '@mental/BlackMarketTweakData/_setup_weapon_color_skins/post', _setup_weapon_color_skins_pshk)
