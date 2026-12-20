Hooks:PostHook(EquipmentsTweakData, "init", "deploy_speed_buff", function(self, ...)
	for k,v in pairs(self) do
		if v.deploy_time then
			v.deploy_time = 0.5
		end
	end

	self.sentry_gun.deploy_time = 1
	self.sentry_gun_silent.deploy_time = 1

end)
