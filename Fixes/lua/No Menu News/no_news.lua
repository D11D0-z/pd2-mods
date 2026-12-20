if not MenuComponentManager or MenuComponentManager._no_menu_news then
	return
end

MenuComponentManager._no_menu_news = true

function MenuComponentManager:create_new_heists_gui()
	self:close_new_heists_gui()
end

function MenuComponentManager:create_newsfeed_gui()
	self:close_newsfeed_gui()
end
