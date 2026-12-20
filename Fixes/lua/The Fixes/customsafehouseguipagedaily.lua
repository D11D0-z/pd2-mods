local original = CustomSafehouseGuiRewardItem.init

function CustomSafehouseGuiRewardItem:init(daily_page, panel, order, reward_data, id, is_safehouse_daily)
    if type(id) == "table" then
        if is_safehouse_daily then
            reward_data = id
        end
        id = id[1]
    end
	original(self, daily_page, panel, order, reward_data, id, is_safehouse_daily)
end
