local state = game_state_machine and game_state_machine:current_state_name()

if state ~= "bootup" and state ~= "menu_titlescreen" then
	setup:load_start_menu()
end
