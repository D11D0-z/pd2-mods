Hooks:PostHook(GuiTweakData,"init", "UnlockingCat", function(self, ...)

    local categories = self.buy_weapon_categories

    table.insert(categories.primaries, { "smg" })
    table.insert(categories.primaries, { "pistol" })

    table.insert(categories.secondaries, { "assault_rifle" })
    table.insert(categories.secondaries, { "lmg" })
    table.insert(categories.secondaries, { "akimbo", "pistol" })
    table.insert(categories.secondaries, { "akimbo", "smg" })
    table.insert(categories.secondaries, { "akimbo", "shotgun" })
end)
