local _on_executed = ElementEquipment.on_executed
function ElementEquipment:on_executed(instigator)
    pcall(_on_executed, self, instigator)
end
