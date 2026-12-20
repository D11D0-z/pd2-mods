local orig_damage_killzone = PlayerDamage.damage_killzone
function PlayerDamage:damage_killzone(attack_data)
    if attack_data and not attack_data.instant_death and not self:_chk_can_take_dmg() then return end
    return orig_damage_killzone(self, attack_data)
end
