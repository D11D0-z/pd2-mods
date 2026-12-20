local TF = TheFixes
if TF:CheckHook("ExtendedUIElements") then
    return
end

TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.scrollable_list_hover_crash then

    Hooks:PostHook(ScrollItemList, "clear", "TF_ScrollItemList_clear", function(self)
        self._hovered_item = nil
    end)
end
