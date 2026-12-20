local dialog_ids = {

	["pln_rt1_12"] = "added",
	["pln_rt1_23"] = "fail",
	["pln_rt1_20"] = "mu",
	["pln_rt1_22"] = "cs",
	["pln_rt1_24"] = "hcl",
	["pln_rt1_28"] = "added",
	["Play_pln_nai_16"] = "fail",
	["pln_rat_stage1_20"] = "mu",
	["pln_rat_stage1_22"] = "cs",
	["pln_rat_stage1_24"] = "hcl",
	["pln_rat_stage1_28"] = "done",

	["Play_loc_mex_cook_03"] = "mu",
	["Play_loc_mex_cook_04"] = "cs",
	["Play_loc_mex_cook_05"] = "hcl",
	["Play_loc_mex_cook_14"] = "done",
	["Play_loc_mex_cook_17"] = "done",
	["Play_loc_mex_cook_22"] = "added",
	["Play_loc_mex_cook_12"] = "fail"
}
Hooks:PostHook(DialogManager,"queue_dialog","DialogManagerQueueDialog_MethHelperUpdated",function(self,id,params)
	if not MethHelperUpdated:IsEnabled() then

		return
	end
	local line_type = dialog_ids[tostring(id)]
	if not line_type then

		return
	end
	local chatmode,hintmode
	local output
	if (line_type == "mu") or (line_type == "cs") or (line_type == "hcl") then
		chatmode,hintmode = MethHelperUpdated:GetOutputType("ingred")
		if (line_type ~= MethHelperUpdated._last_ingredient) or MethHelperUpdated:ShouldRepeatIngredients() then
			output = MethHelperUpdated:LocalizeLine(line_type)
		end
		MethHelperUpdated._last_ingredient = line_type
	elseif (line_type == "fail") or (line_type == "added") or (line_type == "done") then
		chatmode,hintmode = MethHelperUpdated:GetOutputType(line_type)
		output = MethHelperUpdated:LocalizeLine(line_type)
		MethHelperUpdated._last_ingredient = line_type
	end

	if output then
		if MethHelperUpdated:UseMessageAllCaps() then
			output = utf8.to_upper(output)
		end
		local prefix = "[" .. MethHelperUpdated:LocalizeLine("prefix") .. "]"
		local color = Color("5FE1FF")
		if chatmode == 1 then
			managers.chat:_receive_message(1,prefix,output,color)
		elseif chatmode == 2 then
			managers.chat:send_message(ChatManager.GAME, managers.network.account:username() or "Offline", output)
		elseif chatmode == 3 then

		end
		if hintmode then
			managers.hud:show_hint({text = output})
		end
	end
end)
