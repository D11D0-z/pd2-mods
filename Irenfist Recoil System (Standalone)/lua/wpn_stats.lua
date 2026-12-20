RecoilOnly = RecoilOnly or {}
RecoilOnly.rtable = {}
RecoilOnly.rstance = {}
RecoilOnly.wpnvalues = {}

local function kick_mult(array, sv, sh, cv, ch, adsv, adsh)
	if not array.standing then
		log("OH SHIT WHAT YOU ARE DOING WHY DID YOU PASS A NON-KICK TO KICK_MULT")
	else
		local newarray = {}
		newarray.standing = {array.standing[1] * sv, array.standing[2] * sv, array.standing[3] * sh, array.standing[4] * sh}
		newarray.crouching = {array.crouching[1] * cv, array.crouching[2] * cv, array.crouching[3] * ch, array.crouching[4] * ch}
		newarray.steelsight = {array.steelsight[1] * adsv, array.steelsight[2] * adsv, array.steelsight[3] * adsh, array.steelsight[4] * adsh}
		return newarray
	end
end

    RecoilOnly.rtable.lrifle = {
        {0.5, 0.5, -0.2, -0.2},
        {0.6, 0.6, -0.2, -0.2},
        {0.7, 0.7, -0.3, -0.3},
        {0.8, 0.8, -0.3, -0.3},
        {0.9, 0.9, -0.3, -0.3},
        {1.0, 1.0, -0.4, -0.4},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.1, 1.1, -0.5, -0.5},
        {1.2, 1.2, -0.5, 0.5},
        {1.3, 1.3, -0.5, 0.5},
        {1.3, 1.3, -0.2, -0.2},
        {1.3, 1.3, 0.1, 0.1},
        {1.3, 1.3, 0.5, 0.5},
        {1.3, 1.3, 0.5, 0.5},
        {1.3, 1.3, 0.5, 0.5},
        {1.3, 1.3, 0.2, 0.2},
        {1.3, 1.3, -0.1, -0.1},
        {1.3, 1.3, -0.5, -0.5},
        {1.3, 1.3, -0.5, -0.5},
        {1.3, 1.3, -0.5, -0.5}
    }
    RecoilOnly.rtable.carbine = deep_clone(RecoilOnly.rtable.lrifle)

    RecoilOnly.rtable.hrifle = {
        {0.5, 0.5, -0.2, -0.2},
        {0.6, 0.6, -0.2, -0.2},
        {0.7, 0.7, -0.2, -0.2},
        {0.8, 0.8, -0.2, -0.2},
        {0.9, 0.9, -0.4, -0.4},
        {1.0, 1.0, -0.4, -0.4},
        {1.0, 1.0, -0.4, -0.4},
        {1.2, 1.2, -0.2, -0.2},
        {1.2, 1.2, 0.2, 0.2},
        {1.2, 1.2, 0.4, 0.4},
        {1.3, 1.3, 0.5, 0.5},
        {1.3, 1.3, 0.5, 0.5},
        {1.2, 1.2, -0.2, -0.2},
        {1.2, 1.2, -0.4, -0.4},
        {1.3, 1.3, -0.5, -0.5},
        {1.3, 1.3, -0.5, -0.5}
    }
    RecoilOnly.rtable.mrifle = deep_clone(RecoilOnly.rtable.hrifle)
    RecoilOnly.rtable.mcarbine = deep_clone(RecoilOnly.rtable.hrifle)

    RecoilOnly.rtable.dmr = {
        {1.0, 1.0, 0.2, -0.2},
        {1.0, 1.0, 0.2, -0.2},
        {1.0, 1.0, 0.2, -0.2},
        {1.0, 1.0, 0.2, -0.2},
        {1.0, 1.0, 0.4, -0.4},
        {1.0, 1.0, 0.4, -0.4},
        {1.0, 1.0, 0.4, -0.4},
        {1.2, 1.2, 0.2, -0.2},
        {1.2, 1.2, 0.2, -0.2},
        {1.2, 1.2, 0.4, -0.4},
        {1.3, 1.3, 0.5, -0.5},
        {1.3, 1.3, 0.5, -0.5},
        {1.2, 1.2, 0.2, -0.2},
        {1.2, 1.2, 0.4, -0.4},
        {1.3, 1.3, 0.5, -0.5},
        {1.3, 1.3, 0.5, -0.5}
    }
    RecoilOnly.rtable.ldmr = deep_clone(RecoilOnly.rtable.dmr)
    RecoilOnly.rtable.hdmr = deep_clone(RecoilOnly.rtable.dmr)

    RecoilOnly.rtable.shotgun = {
        {1.0, 1.0, 0.35, -0.35},
        {1.0, 1.0, 0.35, -0.35},
        {1.1, 1.1, 0.50, -0.40},
        {1.2, 1.2, 0.70, -0.55},
        {1.3, 1.3, 0.90, -0.60},
        {1.4, 1.4, 1.20, -0.70}
    }

    RecoilOnly.rtable.lmg = {
        {0.6, 0.6, -0.3, -0.3},
        {0.6, 0.6, -0.3, -0.3},
        {0.6, 0.6, -0.3, -0.3},
        {0.6, 0.6, -0.1, -0.1},
        {0.8, 0.8, 0.2, 0.2},
        {0.8, 0.8, 0.4, 0.4},
        {0.8, 0.8, 0.4, 0.4},
        {0.8, 0.8, 0.4, 0.4},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.2, 0.2},
        {1.0, 1.0, 0.2, 0.2},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5}
    }

    RecoilOnly.rtable.lightpis = {
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, 0.2},
        {1.0, 1.0, -0.2, 0.2},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, 0.0, 0.0},
        {1.0, 1.0, 0.3, 0.3},
        {1.0, 1.0, 0.3, 0.3},
        {1.0, 1.0, 0.3, 0.3},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, -0.0, -0.0},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3}
    }

    RecoilOnly.rtable.mediumpis = RecoilOnly.rtable.lightpis

    RecoilOnly.rtable.heavypis = {
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, 0.1, 0.1},
        {1.2, 1.2, -0.2, -0.2},
        {1.2, 1.2, -0.4, -0.4},
        {1.2, 1.2, -0.2, -0.2},
        {1.2, 1.2, 0.4, 0.4},
        {1.2, 1.2, -0.2, -0.2},
        {1.2, 1.2, -0.4, -0.4}
    }
    RecoilOnly.rtable.supermediumpis = RecoilOnly.rtable.heavypis

    RecoilOnly.rtable.shortsmg = RecoilOnly.rtable.lrifle

    RecoilOnly.rtable.longsmg = RecoilOnly.rtable.lrifle

    RecoilOnly.rtable.minigun = {
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.3, -0.3},
        {1.0, 1.0, -0.4, -0.4},
        {1.0, 1.0, -0.4, -0.4},
        {1.0, 1.0, -0.4, -0.4},
        {1.0, 1.0, -0.4, -0.4},
        {1.0, 1.0, -0.4, -0.4},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.5, 0.5},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, -0.2, -0.2},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, 0.1, 0.1},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.5, 0.5},
        {1.0, 1.0, 0.2, 0.2},
        {1.0, 1.0, 0.2, 0.2},
        {1.0, 1.0, 0.2, 0.2},
        {1.0, 1.0, 0.2, 0.2},
        {1.0, 1.0, 0.2, 0.2},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, -0.1, -0.1},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5},
        {1.0, 1.0, -0.5, -0.5}
    }

    RecoilOnly.rtable.norecoil = {
        {0, 0, 0, 0},
        {0, 0, 0, 0}
    }

    RecoilOnly.rtable.snp = {
        {1.25, 1.25, 1.0, -1.0},
        {1.25, 1.25, 1.0, -1.0}
    }

    RecoilOnly.rstance.lrifle = {
        standing = {1.2, 1.2, 0.8, 0.8},
        crouching = {1.0, 1.0, 0.7, 0.7},
        steelsight = {0.6, 0.6, 0.5, 0.5}
    }
    RecoilOnly.rstance.carbine = RecoilOnly.rstance.lrifle
    RecoilOnly.rstance.hrifle = RecoilOnly.rstance.lrifle
    RecoilOnly.rstance.mrifle = RecoilOnly.rstance.hrifle
    RecoilOnly.rstance.mcarbine = RecoilOnly.rstance.hrifle

    RecoilOnly.rstance.shortsmg = kick_mult(RecoilOnly.rstance.lrifle, 1, 0.8, 1, 0.8, 1, 0.8)
    RecoilOnly.rstance.longsmg = RecoilOnly.rstance.shortsmg

    RecoilOnly.rstance.dmr = {
        standing = {1.5, 1.5, 0.8, 0.8},
        crouching = {1.3, 1.3, 0.6, 0.6},
        steelsight = {1.0, 1.0, 0.3, 0.3}
    }
    RecoilOnly.rstance.ldmr = {
        standing = {1.3, 1.3, 0.7, 0.7},
        crouching = {1.2, 1.2, 0.55, 0.55},
        steelsight = {0.9, 0.9, 0.25, 0.25}
    }
    RecoilOnly.rstance.hdmr = RecoilOnly.rstance.dmr

    RecoilOnly.rstance.snp = {
        standing = {1.5, 1.5, 0.8, 0.8},
        crouching = {1.3, 1.3, 0.6, 0.6},
        steelsight = {1.0, 1.0, 0.3, 0.3}
    }

    RecoilOnly.rstance.lightpis = {
        standing = {1.2, 1.2, 1.0, 1.0},
        crouching = {1.0, 1.0, 0.9, 0.9},
        steelsight = {0.5, 0.5, 0.5, 0.5}
    }

    RecoilOnly.rstance.mediumpis = {
        standing = {1.2, 1.2, 1.0, 1.0},
        crouching = {1.0, 1.0, 0.8, 0.8},
        steelsight = {0.7, 0.7, 0.6, 0.6}
    }
    RecoilOnly.rstance.supermediumpis = deep_clone(RecoilOnly.rstance.mediumpis)

    RecoilOnly.rstance.heavypis = {
        standing = {3.0, 3.0, 1.6, 1.6},
        crouching = {2.6, 2.6, 1.2, 1.2},
        steelsight = {1.6, 1.6, 0.6, 0.6}
    }

    RecoilOnly.rstance.shotgun = {
        standing = {2.5, 2.5, 2.2, 2.2},
        crouching = {2.3, 2.3, 2.1, 2.1},
        steelsight = {1.8, 1.8, 1.6, 1.6}
    }

    RecoilOnly.rstance.lmg = {
        standing = {1.0, 1.0, 0.4, 0.4},
        crouching = {0.8, 0.8, 0.3, 0.3},
        steelsight = {0.6, 0.6, 0.25, 0.25}
    }

    RecoilOnly.rstance.minigun = {
        standing = {0.28, 0.28, 0.12, 0.12},
        crouching = {0.24, 0.24, 0.11, 0.11},
        steelsight = {0.20, 0.20, 0.10, 0.10}
    }

    RecoilOnly.rstance.one = {
        standing = {1, 1, 1, 1},
        crouching = {1, 1, 1, 1},
        steelsight = {1, 1, 1, 1}
    }

    RecoilOnly.rstance.norecoil = {
        standing = {0, 0, 0, 0},
        crouching = {0, 0, 0, 0},
        steelsight = {0, 0, 0, 0}
    }

    RecoilOnly.wpnvalues.lrifle = {}
    RecoilOnly.wpnvalues.lrifle.recoil_loop_point = 12
    RecoilOnly.wpnvalues.mrifle = {}
    RecoilOnly.wpnvalues.mrifle.recoil_loop_point = 9
    RecoilOnly.wpnvalues.hrifle = {}
    RecoilOnly.wpnvalues.hrifle.recoil_loop_point = 9
    RecoilOnly.wpnvalues.ldmr = {}
    RecoilOnly.wpnvalues.ldmr.recoil_loop_point = 9
    RecoilOnly.wpnvalues.dmr = {}
    RecoilOnly.wpnvalues.dmr.recoil_loop_point = 9
    RecoilOnly.wpnvalues.hdmr = {}
    RecoilOnly.wpnvalues.hdmr.recoil_loop_point = 9

    RecoilOnly.wpnvalues.lightpis = {}
    RecoilOnly.wpnvalues.lightpis.recoil_loop_point = 6
    RecoilOnly.wpnvalues.mediumpis = {}
    RecoilOnly.wpnvalues.mediumpis.recoil_loop_point = 6
    RecoilOnly.wpnvalues.supermediumpis = {}
    RecoilOnly.wpnvalues.supermediumpis.recoil_loop_point = 3
    RecoilOnly.wpnvalues.heavypis = {}
    RecoilOnly.wpnvalues.heavypis.recoil_loop_point = 3

    RecoilOnly.wpnvalues.shortsmg = {}
    RecoilOnly.wpnvalues.shortsmg.recoil_loop_point = 12
    RecoilOnly.wpnvalues.longsmg = {}
    RecoilOnly.wpnvalues.longsmg.recoil_loop_point = 12
    RecoilOnly.wpnvalues.carbine = {}
    RecoilOnly.wpnvalues.carbine.recoil_loop_point = 12
    RecoilOnly.wpnvalues.mcarbine = {}
    RecoilOnly.wpnvalues.mcarbine.recoil_loop_point = 9

    RecoilOnly.wpnvalues.lmg = {}
    RecoilOnly.wpnvalues.lmg.recoil_loop_point = 12
    RecoilOnly.wpnvalues.mlmg = {}
    RecoilOnly.wpnvalues.mlmg.recoil_loop_point = 12
    RecoilOnly.wpnvalues.hlmg = {}
    RecoilOnly.wpnvalues.hlmg.recoil_loop_point = 12

function WeaponTweakData:has_category(wpnid, category)
	for u, v in ipairs (self[wpnid].categories) do
		if v == category then
			return true
		end
	end
	return false
end

function WeaponTweakData:inf_init(wpn, wpntype, subtypearg)
	local subtype = subtypearg or "none"

	if wpntype == "ar" then
		self:inf_init_ar(wpn, subtype)
	elseif wpntype == "pistol" then
		self:inf_init_pistol(wpn, subtype)
	elseif wpntype == "shotgun" then
		self:inf_init_shotgun(wpn, subtype)
	elseif wpntype == "smg" then
		self:inf_init_smg(wpn, subtype)
	elseif wpntype == "lmg" then
		self:inf_init_lmg(wpn, subtype)
	elseif wpntype == "snp" then
		self:inf_init_snp(wpn, subtype)
	elseif wpntype == "grenade_launcher" then
		self:inf_init_gl(wpn, subtype)
	elseif wpntype == "akimbo" then
		self:inf_init_akimbo(wpn, subtype, nil)
	elseif wpntype == "minigun" then
		self:inf_init_minigun(wpn, subtype)
	elseif wpntype == "bow" or wpntype == "crossbow" then
		self:inf_init_bow(wpn, subtype)
	end
end

function WeaponTweakData:inf_init_ar(wpn, subtype)
	local dmg = (self[wpn].stats and self[wpn].stats.damage) or 0
	if Gilza then
		if dmg <= 140 then
			self[wpn].recoil_table = RecoilOnly.rtable.lrifle
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.lrifle.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.lrifle
			self[wpn].stats.recoil = 18
		elseif dmg <= 180 then
			self[wpn].recoil_table = RecoilOnly.rtable.mrifle
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.mrifle.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.mrifle
			self[wpn].stats.recoil = 15
		elseif dmg <= 230 then
			self[wpn].recoil_table = RecoilOnly.rtable.hrifle
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.hrifle.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.hrifle
			self[wpn].stats.recoil = 12
		elseif dmg <= 400 then
			self[wpn].recoil_table = RecoilOnly.rtable.ldmr
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.ldmr.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.ldmr
			self[wpn].stats.recoil = 7
		else
			self[wpn].recoil_table = RecoilOnly.rtable.dmr
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.dmr.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.dmr
			self[wpn].stats.recoil = 4
		end
		return
	end

	if dmg <= 54 then
		self[wpn].recoil_table = RecoilOnly.rtable.lrifle
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.lrifle.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.lrifle
		self[wpn].stats.recoil = 15
	elseif dmg <= 80 then
		self[wpn].recoil_table = RecoilOnly.rtable.mrifle
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.mrifle.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.mrifle
		self[wpn].stats.recoil = 12
	elseif dmg <= 114 then
		self[wpn].recoil_table = RecoilOnly.rtable.hrifle
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.hrifle.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.hrifle
		self[wpn].stats.recoil = 9
	elseif dmg <= 150 then
		self[wpn].recoil_table = RecoilOnly.rtable.dmr
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.dmr.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.dmr
		self[wpn].stats.recoil = 6
	else
		self[wpn].recoil_table = RecoilOnly.rtable.hdmr
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.hdmr.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.hdmr
		self[wpn].stats.recoil = 3
	end
end

function WeaponTweakData:inf_init_pistol(wpn, subtype)
	local dmg = (self[wpn].stats and self[wpn].stats.damage) or 0

	if Gilza then
		if dmg <= 130 then
			self[wpn].recoil_table = RecoilOnly.rtable.lightpis
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.lightpis.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.lightpis
			self[wpn].stats.recoil = 14
		elseif dmg <= 260 then
			self[wpn].recoil_table = RecoilOnly.rtable.mediumpis
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.mediumpis.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.mediumpis
			self[wpn].stats.recoil = 9
		else
			self[wpn].recoil_table = RecoilOnly.rtable.heavypis
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.heavypis.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.heavypis
			self[wpn].stats.recoil = 4
		end
		return
	end

	if dmg <= 90 then
		self[wpn].recoil_table = RecoilOnly.rtable.lightpis
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.lightpis.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.lightpis
		self[wpn].stats.recoil = 14
	elseif dmg <= 130 then
		self[wpn].recoil_table = RecoilOnly.rtable.mediumpis
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.mediumpis.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.mediumpis
		self[wpn].stats.recoil = 9
	else
		self[wpn].recoil_table = RecoilOnly.rtable.heavypis
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.heavypis.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.heavypis
		self[wpn].stats.recoil = 4
	end
end

function WeaponTweakData:inf_init_shotgun(wpn, subtype)
	self[wpn].recoil_table = RecoilOnly.rtable.shotgun
	self[wpn].kick = RecoilOnly.rstance.shotgun

	local dmg = (self[wpn].stats and self[wpn].stats.damage) or 0

	if Gilza then
		if dmg <= 170 then
			self[wpn].stats.recoil = 12
		elseif dmg <= 500 then
			self[wpn].stats.recoil = 9
		else
			self[wpn].stats.recoil = 6
		end
		return
	end

	if dmg <= 100 then
		self[wpn].stats.recoil = 9
	elseif dmg <= 160 then
		self[wpn].stats.recoil = 6
	else
		self[wpn].stats.recoil = 3
	end
end

function WeaponTweakData:inf_init_smg(wpn, subtype)
	local dmg = (self[wpn].stats and self[wpn].stats.damage) or 0

	if Gilza then
		if dmg <= 140 then
			self[wpn].recoil_table = RecoilOnly.rtable.shortsmg
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.shortsmg.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.shortsmg
			self[wpn].stats.recoil = 20
		else
			self[wpn].recoil_table = RecoilOnly.rtable.longsmg
			self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.longsmg.recoil_loop_point
			self[wpn].kick = RecoilOnly.rstance.longsmg
			self[wpn].stats.recoil = 16
		end
		return
	end

	if dmg <= 54 then
		self[wpn].recoil_table = RecoilOnly.rtable.shortsmg
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.shortsmg.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.shortsmg
		self[wpn].stats.recoil = 13
	else
		self[wpn].recoil_table = RecoilOnly.rtable.longsmg
		self[wpn].recoil_loop_point = RecoilOnly.wpnvalues.longsmg.recoil_loop_point
		self[wpn].kick = RecoilOnly.rstance.longsmg
		self[wpn].stats.recoil = 7
	end
end

function WeaponTweakData:inf_init_lmg(wpn, subtype)
	self[wpn].recoil_table = RecoilOnly.rtable.lmg
	self[wpn].recoil_loop_point = 12
	self[wpn].kick = RecoilOnly.rstance.lmg

	local dmg = (self[wpn].stats and self[wpn].stats.damage) or 0

	if Gilza then
		if dmg <= 160 then
			self[wpn].stats.recoil = 12
		elseif dmg <= 260 then
			self[wpn].stats.recoil = 9
		else
			self[wpn].stats.recoil = 6
		end
		return
	end

	if dmg <= 100 then
		self[wpn].stats.recoil = 12
	else
		self[wpn].stats.recoil = 9
	end
end

function WeaponTweakData:inf_init_snp(wpn, subtype)
	self[wpn].recoil_table = RecoilOnly.rtable.snp
	self[wpn].kick = RecoilOnly.rstance.snp

	local dmg = (self[wpn].stats and self[wpn].stats.damage) or 0

	if Gilza then
		if dmg < 1000 then
			self[wpn].stats.recoil = 12
		elseif dmg <= 2000 then
			self[wpn].stats.recoil = 9
		else
			self[wpn].stats.recoil = 6
		end
		return
	end

	if dmg < 270 then
		self[wpn].stats.recoil = 12
	elseif dmg <= 1000 then
		self[wpn].stats.recoil = 6
	else
		self[wpn].stats.recoil = 3
	end
end

function WeaponTweakData:inf_init_gl(wpn, subtype)
	self[wpn].recoil_table = RecoilOnly.rtable.shotgun
	self[wpn].kick = RecoilOnly.rstance.shotgun
end

function WeaponTweakData:inf_init_akimbo(wpn, subtype, delaytime)
	if delaytime then
		self[wpn].recoil_apply_delay = delaytime or 0
	end
end

function WeaponTweakData:inf_init_minigun(wpn, subtype)
	self[wpn].recoil_table = RecoilOnly.rtable.minigun
	self[wpn].recoil_loop_point = 56
	self[wpn].kick = RecoilOnly.rstance.minigun
	self[wpn].stats.recoil = Gilza and 6 or 8
end

function WeaponTweakData:inf_init_bow(wpn, subtype)
	self[wpn].recoil_table = RecoilOnly.rtable.lrifle
	self[wpn].kick = RecoilOnly.rstance.norecoil
end

function WeaponTweakData:inf_init_all_default()
	for wpn in pairs(self) do
		if self[wpn].stats then
			if not self[wpn].recoilonly_statscaled then
				if Gilza then
					self[wpn].stats.recoil = 14
				else
					self[wpn].stats.recoil = 12
				end
				self[wpn].recoilonly_statscaled = true
			end

			if self:has_category(wpn, "assault_rifle") then
				self:inf_init(wpn, "ar")
			end
			if self:has_category(wpn, "pistol") then
				self:inf_init(wpn, "pistol")
			end
			if self:has_category(wpn, "shotgun") then
				self:inf_init(wpn, "shotgun")
			end
			if self:has_category(wpn, "smg") then
				self:inf_init(wpn, "smg")
			end
			if self:has_category(wpn, "lmg") then
				self:inf_init(wpn, "lmg")
			end
			if self:has_category(wpn, "snp") then
				self:inf_init(wpn, "snp")
			end
			if self:has_category(wpn, "grenade_launcher") then
				self:inf_init(wpn, "grenade_launcher")
			end
			if self:has_category(wpn, "minigun") then
				self:inf_init(wpn, "minigun")
			end
			if self:has_category(wpn, "bow") then
				self:inf_init(wpn, "bow")
			end
			if self:has_category(wpn, "crossbow") then
				self:inf_init(wpn, "crossbow")
			end
		end
	end
end

Hooks:PostHook(WeaponTweakData, "_init_new_weapons", "recoilonly_initstatset", function(self, params)
	self:inf_init_all_default()
end)

Hooks:PostHook(WeaponTweakData, "init", "recoilonly_reassert_stats", function(self, params)
	self:inf_init_all_default()
end)

DelayedCalls:Add("recoilonly_reassert_stats_delayed", 2, function()
	if tweak_data and tweak_data.weapon then
		tweak_data.weapon:inf_init_all_default()
	end
end)

Hooks:PostHook(WeaponTweakData, "_init_new_weapons", "recoilonly_manual_overrides", function(self, params)
	if self.ecp then
		self.ecp.recoil_table = RecoilOnly.rtable.hrifle
	end
	if self.saw then
		self.saw.recoil_table = RecoilOnly.rtable.norecoil
	end
	if self.saw_secondary then
		self.saw_secondary.recoil_table = RecoilOnly.rtable.norecoil
	end
end)
