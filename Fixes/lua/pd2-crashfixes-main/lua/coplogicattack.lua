local _update = CopLogicAttack.update
function CopLogicAttack.update(data)
	if not data.team then
        return
    end

    return _update(data)
end
