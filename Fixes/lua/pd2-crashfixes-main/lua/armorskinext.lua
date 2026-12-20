local __apply_cosmetics = ArmorSkinExt._apply_cosmetics
function ArmorSkinExt:_apply_cosmetics(...)
    if not alive(self._unit) then
        return
    end
    return __apply_cosmetics(self, ...)
end
