if not MoneyManager or MoneyManager._no_civ_cost then
	return
end

MoneyManager._no_civ_cost = true

function MoneyManager:get_civilian_deduction()
	return 0
end
