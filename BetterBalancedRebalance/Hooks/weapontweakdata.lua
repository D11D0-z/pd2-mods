require("lib/tweak_data/WeaponFactoryTweakData")
BetterRebalanceTable:PostHook(WeaponTweakData, "init", function(self)
	-- sniper stuff
	-- sniper recoil for two
	self.tti.kick.standing = {
		5,
		3,
		-0.6,
		0.6,
	}
	self.siltstone.kick.standing = {
		4.5,
		2.5,
		-0.6,
		0.6,
	}
	-- leben dfox and kang ammo concealment
	self.wa2000.AMMO_MAX = 45
	self.wa2000.stats.concealment = 1
	self.qbu88.AMMO_MAX = 60
	self.qbu88.stats.concealment = 1
	self.desertfox.AMMO_MAX = 25
	-- Fucking Bows
	self.elastic.AMMO_PICKUP = { 0.6, 1  }
	self.elastic.stats.reload = 14
	self.long.AMMO_PICKUP = { 0.6, 1  }
	self.long.stats.reload = 16
	-- rifle stuff
	self.shak12.stats.damage = 125
	self.shak12.stats.recoil = 10
	self.shak12.stats.spread = 14
	self.akm_gold.stats.concealment = 5
	self.akm_gold.stats.damage = 125
	self.akm_gold.stats.recoil = 4
	self.akm_gold.stats.spread = 12
	self.akm.stats.concealment = 15
	-- concealment penalty for two of the best rifles, still concealable with a 29 dr smg so i don't think it should be a big deal
	self.flint.stats.concealment = 6
	self.vhs.stats.concealment = 7
	self.scar.AMMO_MAX = 120
	self.tkb.stats.damage = 53
	self.tkb.fire_mode_data.volley = {
		spread_mul = 1.25,
		damage_mul = 0.85,
		ammo_usage = 3,
		rays = 3,
		can_shoot_through_wall = false,
		can_shoot_through_shield = true,
		can_shoot_through_enemy = true,
		muzzleflash = "effects/payday2/particles/weapons/tkb_muzzle",
		muzzleflash_silenced = "effects/payday2/particles/weapons/tkb_suppressed",
	}
	-- akimbo smg nerfs
	self.x_mp5.AMMO_MAX = 180
	self.x_sr2.AMMO_MAX = 160
	self.x_akmsu.AMMO_MAX = 100
	self.x_tec9.AMMO_MAX = 210
	self.x_m1928.AMMO_MAX = 160
	self.x_mp9.AMMO_MAX = 210
	self.x_scorpion.AMMO_MAX = 210
	self.x_hajk.AMMO_MAX = 100
	self.x_schakal.AMMO_MAX = 100
	self.x_cobray.AMMO_MAX = 160
	self.x_p90.AMMO_MAX = 160
	self.x_polymer.AMMO_MAX = 160
	self.x_mac10.AMMO_MAX = 160
	self.x_baka.AMMO_MAX = 210
	self.x_erma.AMMO_MAX = 100
	self.x_olympic.AMMO_MAX = 160
	self.x_sterling.AMMO_MAX = 100
	self.x_shepheard.AMMO_MAX = 160
	self.x_mp7.AMMO_MAX = 160
	self.x_m45.AMMO_MAX = 100
	self.x_coal.AMMO_MAX = 100
	self.x_uzi.AMMO_MAX = 100
	self.x_vityaz.AMMO_MAX = 160
	self.x_pm9.AMMO_MAX = 160
	-- smg stuff
	self.scorpion.stats.spread = 13
	self.erma.stats.damage = 90
	self.erma.stats.concealment = 28
	self.erma.AMMO_MAX = 120
	self.erma.AMMO_PICKUP = { 3, 7 }
	self.shepheard.stats.damage = 50
	self.speen.AMMO_PICKUP = { 1.05, 2.2 }
	-- secondary pistols
	self.chinchilla.stats.damage = 130
	self.chinchilla.AMMO_PICKUP = { 2, 3.5 }
	self.colt_1911.AMMO_MAX = 72
	self.colt_1911.AMMO_PICKUP = { 0.4, 1 }
	self.colt_1911.stats.spread = 14
	self.colt_1911.stats.recoil = 9
	self.colt_1911.can_shoot_through_enemy = true
	self.colt_1911.can_shoot_through_shield = true
	self.colt_1911.can_shoot_through_wall = true
	self.colt_1911.has_description = true
	self.colt_1911.armor_piercing_chance = 1
	self.welrod.can_shoot_through_enemy = true
	self.welrod.can_shoot_through_shield = true
	self.welrod.can_shoot_through_wall = true
	self.welrod.has_description = true
	self.welrod.armor_piercing_chance = 1
	self.welrod.stats_modifiers.damage = 3
	self.welrod.stats.concealment = 29
	self.mateba.stats.concealment = 26
	self.mateba.stats.reload = 17
	self.breech.AMMO_MAX = 40
	self.breech.can_shoot_through_enemy = true
	self.breech.can_shoot_through_shield = true
	self.breech.can_shoot_through_wall = true
	self.breech.has_description = true
	self.breech.armor_piercing_chance = 1
	self.breech.stats.damage = 120
	self.peacemaker.stats.damage = 130
	self.peacemaker.AMMO_MAX = 48
	self.peacemaker.can_shoot_through_enemy = true
	self.peacemaker.can_shoot_through_shield = true
	self.peacemaker.can_shoot_through_wall = true
	self.peacemaker.has_description = true
	self.peacemaker.armor_piercing_chance = 1
	self.model3.AMMO_PICKUP = { 2, 3.5 }
	self.model3.AMMO_MAX = 60
	self.m1911.stats.concealment = 30
	self.m1911.stats.damage = 80
	self.m1911.AMMO_PICKUP = { 1, 1.4 }
	self.rsh12.AMMO_MAX = 30
	self.rsh12.stats.damage = 130
	self.rsh12.stats.spread = 17
	-- akimbo pistols
	self.x_chinchilla.stats.damage = 130
	self.x_chinchilla.AMMO_PICKUP = { 2, 3.5 }
	self.x_1911.AMMO_MAX = 70
	self.x_1911.AMMO_PICKUP = { 1.2, 2.5 }
	self.x_1911.stats.spread = 16
	self.x_1911.can_shoot_through_enemy = true
	self.x_1911.can_shoot_through_shield = true
	self.x_1911.can_shoot_through_wall = true
	self.x_1911.has_description = true
	self.x_1911.armor_piercing_chance = 1
	self.x_model3.AMMO_PICKUP = { 2, 3.5 }
	self.x_breech.AMMO_MAX = 48
	self.x_breech.stats.damage = 120
	self.x_breech.can_shoot_through_enemy = true
	self.x_breech.can_shoot_through_shield = true
	self.x_breech.can_shoot_through_wall = true
	self.x_breech.has_description = true
	self.x_breech.armor_piercing_chance = 1
	self.x_pmm.stats.concealment = 28
	-- lmg stuff
	self.hk51b.AMMO_MAX = 120
	self.hk51b.kick.steelsight = self.hk51b.kick.standing
	self.kacchainsaw.stats.concealment = 1
	self.kacchainsaw.stats.spread = 8
	self.kacchainsaw.stats.recoil = 5
	self.hcar.stats.damage = 95
	self.hcar.stats.spread = 13
	self.hcar.stats.recoil = 9
	self.hcar.stats.concealment = 5
	self.hcar.AMMO_MAX = 200
	self.hcar.AMMO_PICKUP = { 5, 8.4 }
	self.hailstorm.AMMO_MAX = 600
	self.hailstorm.AMMO_PICKUP = { 7, 20 }
	self.par.stats.recoil = 10
	self.par.kick.standing = { -0.2, 0.8, -1, 1.4 }
	self.par.stats.reload = 12
	-- shotgun stuff
	self.saiga.AMMO_MAX = 66
	self.benelli.stats.reload = 13
	self.spas12.stats.reload = 14
	self.spas12.stats.damage = 75
	self.spas12.AMMO_MAX = 50
	self.r870.stats.damage = 110
	self.r870.CLIP_AMMO_MAX = 8
	self.aa12.AMMO_MAX = 88
	self.aa12.stats.concealment = 1
	self.m590.stats.damage = 90
	self.sko12.stats.concealment = 1
	self.serbu.stats.damage = 110
	self.striker.stats.reload = 15
	self.ultima.stats.damage = 90
	self.saiga.rays = 12
	self.x_judge.rays = 6
	self.aa12.rays = 12
	self.benelli.rays = 12
	self.sko12.rays = 12
	self.x_sko12.rays = 6
	self.spas12.rays = 12
	self.ksg.rays = 12
	self.r870.rays = 12
	self.m1897.rays = 12
	self.m590.rays = 12
	self.huntsman.rays = 12
	self.b682.rays = 12
	self.boot.rays = 12
	self.basset.rays = 10
	self.x_basset.rays = 6
	self.rota.rays = 10
	self.x_rota.rays = 6
	self.judge.rays = 10
	self.coach.rays = 10
	self.m37.rays = 10
	self.serbu.rays = 10
	self.striker.rays = 10
	self.ultima.rays = 10
	self.supernova.rays = 12
	self.bleckert.rays = 12
	-- little friend
	self.contraband.stats.damage = 120
	self.contraband.stats.recoil = 5
	self.contraband.stats.spread = 9
	self.contraband.AMMO_MAX = 150
	self.contraband.CLIP_AMMO_MAX = 50
	self.contraband.AMMO_PICKUP = { 6, 10 }
	self.contraband.stats.concealment = 1
	self.contraband_m203.AMMO_MAX = 3
	self.contraband_m203.AMMO_PICKUP = { 0.15, 0.2 }
	-- keknov
	self.groza.stats.damage = 80
	self.groza.stats.recoil = 5
	self.groza.stats.spread = 13
	self.groza.AMMO_MAX = 200
	self.groza.CLIP_AMMO_MAX = 40
	self.groza.AMMO_PICKUP = { 8, 11 }
	self.groza.stats.concealment = 1
	self.groza_underbarrel.AMMO_MAX = 3
	self.groza_underbarrel.AMMO_PICKUP = { 0.15, 0.2 }
	self.groza.stats.reload = 7
	-- Movement speed changes
	self.ray.movement_speed = 0.8
	self.rpg7.movement_speed = 0.8
	self.ray.has_description = true
	self.rpg7.has_description = true
	-- Rocket Launchers
	self.ray.stats.damage = 130
	self.ray.stats.alert_size = 7
	self.ray.stats.spread = 22
	self.ray.stats.spread_moving = 6
	self.ray.stats.recoil = 22
	self.ray.stats.value = 1
	self.ray.stats.reload = 11
	self.ray.stats.suppression = 2
	self.ray.stats_modifiers = { damage = 10 }
	self.ray.upgrade_blocks = nil
	self.ray.AMMO_PICKUP = { 0.15, 0.2 }
	-- Piglet
	self.m32.stats.reload = 22
	self.m32.AMMO_PICKUP = { 0.5, 0.7 }
end)
