function alive(obj)
end

_G.CoreMenuItem = {}

_G.Global = {}

_G.CoreMenuItem.Item = {}

_G.World = {}

_G.TweakData = {
    projectiles =
    {
        smoke_screen_grenade = {
            damage = 0,
            curve_pow = 0.1,
            range = 1500,
            name_id = "bm_smoke_screen_grenade",
            duration = 10,
            dodge_chance = 0.5,
            init_timer = 0,
            accuracy_roll_chance = 0.5,
            accuracy_fail_spread = {
                5,
                10
            }
        }
    }
}

_G.tweak_data = {
    contour = {
        character = {
            standard_color = Vector3(0.1, 1, 0.5),
            friendly_color = Vector3(0.2, 0.8, 1),
            friendly_minion_color = Vector3(0.1, 0.4, 1),
            downed_color = Vector3(1, 0.5, 0),
            dead_color = Vector3(1, 0.1, 0.1),
            dangerous_color = Vector3(0.6, 0.2, 0.2),
            more_dangerous_color = Vector3(1, 0.1, 0.1),
            standard_opacity = 0,
            heal_color = Vector3(0, 1, 0),
            tmp_invulnerable_color = Vector3(0.8, 0.3, 0),
            vulnerable_color = Vector3(0.6, 0.2, 0.2)
        },
        character_interactable = {
            standard_color = Vector3(1, 0.5, 0),
            selected_color = Vector3(1, 1, 1)
        },
        interactable = {
            standard_color = Vector3(1, 0.5, 0),
            selected_color = Vector3(1, 1, 1)
        },
        contour_off = {
            standard_color = Vector3(0, 0, 0),
            selected_color = Vector3(0, 0, 0),
            standard_opacity = 0
        },
        deployable = {
            standard_color = Vector3(0.1, 1, 0.5),
            selected_color = Vector3(1, 1, 1),
            active_color = Vector3(0.1, 0.4, 1),
            interact_color = Vector3(0.1, 1, 0.1),
            disabled_color = Vector3(1, 0.1, 0.1)
        },
        upgradable = {
            standard_color = Vector3(0.1, 0.5, 1),
            selected_color = Vector3(1, 1, 1)
        },
        pickup = {
            standard_color = Vector3(0.1, 1, 0.5),
            selected_color = Vector3(1, 1, 1),
            standard_opacity = 1
        },
        interactable_icon = {
            standard_color = Vector3(0, 0, 0),
            selected_color = Vector3(0, 1, 0),
            standard_opacity = 0
        },
        interactable_look_at = {
            standard_color = Vector3(0, 0, 0),
            selected_color = Vector3(1, 1, 1)
        }
    },
    hud_corner = {
		assault_font = "fonts/font_medium_mf",
		assault_size = 24,
		noreturn_size = 24,
		numhostages_size = 24
	},
    scale = {
        is_sd = false,
        title_image_multiplier = 1,
        menu_logo_multiplier = 1,
        menu_border_multiplier = 1,
        default_font_multiplier = 1 * lang_l_mod,
        small_font_multiplier = 1 * lang_s_mod,
        lobby_info_font_size_scale_multiplier = 1 * lang_l_mod,
        lobby_name_font_size_scale_multiplier = 1 * lang_l_mod,
        server_list_font_size_multiplier = 1 * lang_l_mod * server_list_font_multiplier,
        multichoice_arrow_multiplier = 1,
        align_line_padding_multiplier = 1,
        menu_arrow_padding_multiplier = 1,
        briefing_text_h_multiplier = 1 * lang_s_mod,
        experience_bar_multiplier = 1,
        hud_equipment_icon_multiplier = 1,
        hud_default_font_multiplier = 1 * lang_l_mod,
        hud_ammo_clip_multiplier = 1,
        hud_health_multiplier = 1,
        hud_mugshot_multiplier = 1,
        hud_assault_image_multiplier = 1,
        hud_crosshair_offset_multiplier = 1,
        hud_objectives_pad_multiplier = 1,
        experience_upgrade_multiplier = 1,
        level_up_multiplier = 1,
        next_upgrade_font_multiplier = 1 * lang_l_mod,
        level_up_font_multiplier = 1 * lang_l_mod,
        present_multiplier = 1,
        lobby_info_offset_multiplier = 1,
        info_padding_multiplier = 1,
        loading_challenge_bar_scale = 1,
        kit_menu_bar_scale = 1,
        kit_menu_description_h_scale = 1,
        button_layout_multiplier = 1,
        subtitle_pos_multiplier = 1,
        subtitle_font_multiplier = 1 * lang_l_mod,
        subtitle_lang_multiplier = subtitle_multiplier,
        default_font_kern = 0,
        stats_upgrade_kern = stats_upgrade_kern or 0,
        level_up_text_kern = 0,
        victory_screen_kern = victory_screen_kern or 0,
        upgrade_menu_kern = 0,
        mugshot_name_kern = 0,
        objectives_text_kern = objectives_text_kern or 0,
        objectives_desc_text_kern = objectives_desc_text_kern or 0,
        kit_description_multiplier = 1 * kit_desc_large,
        chat_multiplier = 1,
        chat_menu_h_multiplier = 1,
        w_interact_multiplier = 1 * w_interact_multiplier,
        victory_title_multiplier = victory_title_multiplier or 1
    }
}

_G.AchievementsTweakData = {}

_G.tweak_data.achievement = {
    gonna_find_them_all = 1,
    no_we_cant = {
        stat = "armored_10_stat",
        mask = "obama"
    },
    witch_doctor = {
        stat = "halloween_4_stats",
        mask = "witch"
    },
    its_alive_its_alive = {
        stat = "halloween_5_stats",
        mask = "frank"
    },
    relation_with_bulldozer = {
        stat = "armored_8_stat",
        mask = "clinton"
    },
    pump_action = {
        stat = "halloween_6_stats",
        mask = "pumpkin_king"
    },
    cant_hear_you_scream = {
        stat = "halloween_7_stats",
        mask = "venomorph"
    },
    fire_in_the_hole = {
        stat = "gage_9_stats",
        grenade = {
            "frag", "frag_com", "concussion", "dada_com",
            "fir_com"
        }
    }
}

_G.tweak_data.achievement.complete_heist_achievements = {
    in_soviet_russia = {
        contract = "vlad",
        stat = "halloween_10_stats",
        mask = "bear",
        difficulty = overkill_and_above
    },
    i_take_scores = {
        stat = "armored_4_stat",
        mask = "heat",
        difficulty = overkill_and_above,
        jobs = {
            "arm_cro", "arm_und", "arm_hcm", "arm_par",
            "arm_fac"
        }
    },
    tango_3 = {
        award = "tango_achieve_3",
        difficulty = veryhard_and_above,
        killed_by_blueprint = {
            blueprint = "wpn_fps_upg_o_spot",
            amount = 200
        }
    },
    uno_1 = {
        award = "uno_1",
        bag_loot_value = 400000,
        jobs = {
            "branchbank_prof", "branchbank_gold_prof", "branchbank_cash",
            "branchbank_deposit"
        }
    },
    tawp_1 = {
        mask = "flm",
        award = "tawp_1",
        job = "help",
        difficulty = normal_and_above,
        specials_killed = {
            {
                enemy = "spooc",
                count = 1
            }
        }
    },
    daily_classics = {
        trophy_stat = "daily_classics",
        jobs = {
            "red2", "flat", "dinner", "pal", "man", "run", "glace", "dah",
            "nmh"
        }
    },
    daily_discord = {
        converted_cops = 1,
        trophy_stat = "daily_discord"
    },
    trk_wd_0 = {
        award = "trk_wd_0",
        difficulty = normal_and_above,
        jobs = {
            "watchdogs_wrapper", "watchdogs_night",
            "watchdogs"
        }
    },
    trophy_framing_frame = {
        need_full_stealth = true,
        trophy_stat = "trophy_framing_frame",
        need_full_job = true,
        difficulty = overkill_and_above,
        jobs = {
            "framing_frame"
        }
    },
    trophy_shoutout = {
        timer = 420,
        trophy_stat = "trophy_shoutout",
        job = "shoutout_raid",
        difficulty = overkill_and_above
    },
    cac_27 = {
        everyone_killed_by_grenade = 0,
        award = "cac_27",
        job = "wwh",
        everyone_used_weapon_category = "flamethrower",
        everyone_killed_by_melee = 0
    },
    spa_4 = {
        award = "spa_4",
        job = "spa",
        need_full_job = true,
        difficulty = overkill_and_above,
        equipped_team = {
            primary_category = "snp",
            secondaries = {
                "wpn_fps_saw_secondary"
            }
        }
    },
    ovk_8 = {
        num_players = 2,
        award = "ovk_8",
        need_full_job = true,
        jobs = {
            "welcome_to_the_jungle_wrapper_prof"
        },
        difficulty = overkill_and_above,
        equipped_team = {
            armor = "level_1",
            primaries = {
                "wpn_fps_x_b92fs"
            }
        }
    }
}

_G.tweak_data.achievement.enemy_kill_achievements = {
    im_not_a_crook = {
        weapon = "s552",
        stat = "armored_7_stat",
        enemy = "sniper",
        mask = "nixon"
    },
    fool_me_once = {
        weapon = "m45",
        stat = "armored_9_stat",
        mask = "bush",
        enemy_tags_any = {
            "shield"
        }
    },
    wanted = {
        weapon = "ak5",
        stat = "gage_1_stats",
        mask = "goat"
    },
    three_thousand_miles = {
        weapon = "p90",
        stat = "gage_2_stats",
        mask = "panda"
    },
    commando = {
        weapon = "aug",
        stat = "gage_3_stats",
        mask = "pitbull"
    },
    public_enemies = {
        weapon = "colt_1911",
        stat = "gage_4_stats",
        mask = "eagle"
    },
    akm4_shootout = {
        is_cop = true,
        stat = "ameno_08_stats",
        weapons = {
            "ak74", "akm", "akm_gold", "saiga", "rpk", "amcar", "new_m4", "m16", "akmsu", "olympic",
            "flint"
        }
    },
    grv_3 = {
        stat = "grv_3_stats",
        weapons = {
            "siltstone", "flint",
            "coal"
        }
    },
    pxp1_1 = {
        kill = true,
        stat = "pxp1_1_stats",
        difficulties = overkill_and_above,
        grenade_types = {
            "wpn_prj_four", "launcher_poison", "launcher_poison_ms3gl_conversion", "launcher_poison_gre_m79", "launcher_poison_m32", "launcher_poison_groza", "launcher_poison_china", "launcher_poison_arbiter", "launcher_poison_slap",
            "launcher_poison_contraband"
        },
        player_style = {
            variation = "default",
            style = "scrub"
        }
    }
}

_G.tweak_data.achievement.enemy_melee_hit_achievements = {
    steel_2 = {
        award = "steel_2",
        result = "death",
        melee_weapons = {
            "morning", "buck", "beardy",
            "great"
        },
        enemy_kills = {
            enemy = "shield",
            count = 10
        }
    },
    sawp_1 = {
        is_not_civilian = true,
        result = "death",
        stat = "sawp_stat",
        melee_weapons = {
            "taser",
            "zeus"
        },
        player_style = {
            variation = "default",
            style = "cable_guy"
        },
        difficulty = overkill_and_above
    },
    pxp1_1 = {
        is_not_civilian = true,
        result = "death",
        stat = "pxp1_1_stats",
        difficulty = overkill_and_above,
        melee_weapons = {
            "cqc",
            "fear"
        },
        player_style = {
            variation = "default",
            style = "scrub"
        }
    }
}

_G.tweak_data.achievement.grenade_achievements = {
        bada_boom = {
            kill = true,
            grenade_type = "launcher_frag",
            count = 4,
            award = "gage5_2"
        },
        artillery_barrage = {
            kill = true,
            grenade_type = "launcher_frag",
            distance = 4000,
            stat = "gage5_5_stats"
        },
        boom_shakalaka = {
            kill = true,
            flying_strike = true,
            award = "gage5_7",
            enemy = "spooc",
            grenade_type = "launcher_frag"
        },
        not_invited = {
            timer = 10,
            grenade_type = "launcher_frag_m32",
            award = "grill_3",
            kill_count = 10
        },
        threemite = {
            kill = true,
            grenade_type = "dynamite",
            count = 3,
            award = "scorpion_2"
        },
        steel_3 = {
            kill = true,
            grenade_type = "wpn_prj_jav",
            award = "steel_3",
            enemy = "spooc"
        },
        pim_2 = {
            kill = true,
            is_civilian = false,
            success = true,
            job = "dark",
            crouching = true,
            stat = "pim_2_stats"
        },
        tango_2 = {
            kill = true,
            stat = "tango_2_stats",
            enemy = "sniper",
            grenade_type = "launcher_frag_arbiter"
        },
        any_kills = {
            kill = true,
            challenge_stat = "any_kills"
        },
        any_sniper_kills = {
            kill = true,
            enemy = "sniper",
            challenge_stat = "any_sniper_kills"
        },
        any_shield_kills = {
            kill = true,
            challenge_stat = "any_shield_kills",
            enemy_tags_any = {
                "shield"
            }
        },
        any_taser_kills = {
            kill = true,
            enemy = "taser",
            challenge_stat = "any_taser_kills"
        },
        any_tank_kills = {
            kill = true,
            challenge_stat = "any_tank_kills",
            enemy_tags_any = {
                "tank"
            }
        },
        any_spooc_kills = {
            kill = true,
            enemy = "spooc",
            challenge_stat = "any_spooc_kills"
        },
        trophy_special_kills = {
            kill = true,
            trophy_stat = "trophy_special_kills",
            enemy_tags_any = {
                "special"
            }
        },
        trophy_ace = {
            kill = true,
            trophy_stat = "trophy_ace",
            grenade_type = "wpn_prj_ace",
            difficulties = overkill_and_above
        },
        trophy_washington = {
            kill = true,
            trophy_stat = "trophy_washington"
        },
        trophy_medic = {
            kill = true,
            trophy_stat = "trophy_medic",
            enemies = {
                "medic"
            }
        },
        daily_grenades = {
            kill = true,
            trophy_stat = "daily_grenades",
            grenade_type = "frag",
            is_civilian = false
        },
        daily_grenades_community = {
            kill = true,
            trophy_stat = "daily_grenades",
            grenade_type = "frag_com",
            is_civilian = false
        },
        daily_grenades_dynamite = {
            kill = true,
            trophy_stat = "daily_grenades",
            grenade_type = "dynamite",
            is_civilian = false
        },
        daily_grenades_dada = {
            kill = true,
            trophy_stat = "daily_grenades",
            grenade_type = "dada_com",
            is_civilian = false
        },
        explosive_kills = {
            kill = true,
            explosive = true,
            challenge_stat = "explosive_kills"
        },
        cac_1 = {
            kill = true,
            grenade_type = "launcher_frag_slap",
            distance = 4000,
            enemy = "sniper",
            award = "cac_1"
        },
        cac_35 = {
            player_state = "driving",
            stat = "cac_35_stats",
            enemy_tags_all = {
                "law"
            }
        },
        dec21_02 = {
            kill = true,
            stat = "dec21_02_stat",
            explosive = false
        },
        pxp1_1 = {
            kill = true,
            stat = "pxp1_1_stats",
            difficulties = overkill_and_above,
            grenade_types = {
                "wpn_prj_four", "launcher_poison", "launcher_poison_ms3gl_conversion", "launcher_poison_gre_m79", "launcher_poison_m32", "launcher_poison_groza", "launcher_poison_china", "launcher_poison_arbiter", "launcher_poison_slap",
                "launcher_poison_contraband"
            },
            player_style = {
                variation = "default",
                style = "scrub"
            }
        },
        pxp2_3 = {
            kill = true,
            stat = "pxp2_3_stats",
            grenade_type = "poison_gas_grenade",
            difficulties = overkill_and_above
        },
        cg22_personal_1 = {
            grenade_type = "xmas_snowball",
            stat = "cg22_personal_1",
            mutators = {
                "MutatorCG22"
            }
        }
    }

_G.tweak_data.achievement.loot_cash_achievements = {
    pal_2 = {
        award = "pal_2",
        job = "pal",
        secured = {
            carry_id = "counterfeit_money",
            value = 1000000
        }
    },
    daily_mortage = {
        trophy_stat = "daily_mortage",
        is_dropin = false,
        jobs = {
            "family"
        },
        secured = {
            carry_id = "diamonds",
            total_amount = 16
        }
    },
    daily_candy = {
        trophy_stat = "daily_candy",
        secured = {
            {
                amount = 1,
                carry_id = {
                    "coke", "coke_light", "coke_pure", "present",
                    "yayo"
                }
            }
        }
    },
    daily_lodsofemone = {
        trophy_stat = "daily_lodsofemone",
        secured = {
            carry_id = "money",
            amount = 1
        }
    }
}

_G.tweak_data.achievement.collection_achievements = {
    xm20_1 = {
        award = "xm20_1",
        collection = {
            "present_mex", "present_bex", "present_pex",
            "present_fex"
        }
    },
    pent_11 = {
        award = "pent_11",
        collection = {
            "tea_chas", "tea_sand", "tea_chca",
            "tea_pent"
        }
    },
    lrfo_1 = {
        award = "lrfo_1",
        collection = {
            "LRON_played", "LRTW_played", "LRTH_played",
            "LRFO_played"
        }
    }
}
_G.tweak_data.hud = {}

_G.tweak_data.screen_colors = {}

_G.tweak_data.carry = {}

_G.tweak_data.dot = {}

_G.tweak_data.equipments = {
    ammo_bag = {
        deploy_time = 2,
        use_function_name = "use_ammo_bag",
        dummy_unit = "units/payday2/equipment/gen_equipment_ammobag/gen_equipment_ammobag_dummy_unit",
        text_id = "debug_ammo_bag",
        icon = "equipment_ammo_bag",
        description_id = "des_ammo_bag",
        visual_object = "g_ammobag",
        quantity = {
            1
        }
    },
    class_name_to_deployable_id = {
        BodyBagsBagBase = "bodybags_bag",
        GrenadeCrateDeployableBase = "grenade_crate",
        AmmoBagBase = "ammo_bag",
        DoctorBagBase = "doctor_bag",
        FirstAidKitBase = "first_aid_kit"
    }
}

_G.tweak_data.gage_assignment = {}

_G.tweak_data.gui = {}

_G.tweak_data.group_ai = {
    difficulty_curve_points = {
        0.5
    },
    phalanx = {
        vip = {
            damage_reduction = {
                max = 0.5,
                start = 0.1,
                increase_intervall = 5,
                increase = 0.05
            }
        },
        spawn_chance = {
            decrease = 0,
            start = 0,
            respawn_delay = 0,
            increase = 0,
            max = 0
        },
        check_spawn_intervall = 120,
        chance_increase_intervall = 120
    }
}

_G.tweak_data.hud_icons = {}

_G.tweak_data.lootdrop = {}

_G.tweak_data.lootdrop.global_values = {}

_G.tweak_data.menu = {}

_G.tweak_data.mission_door = {}

_G.tweak_data.mutators = {
    piggybank = {
        pig_levels = {
            {
                range = 200,
                sequre_zone_index = 1,
                piggy_unit_index = 1,
                bag_requirement = 0,
                dialogs = {},
                sequences = {
                    grow = "anim_pig_idle"
                }
            },
            {
                range = 200,
                sequre_zone_index = 1,
                piggy_unit_index = 1,
                bag_requirement = 1,
                dialogs = {
                    explode = "Play_alm_pda9_12",
                    show = "Play_alm_pda9_05"
                },
                sequences = {
                    explode = "anim_pig_explode",
                    grow = "anim_pig_grow",
                    show = "anim_pig_idle"
                }
            },
            {
                range = 300,
                sequre_zone_index = 2,
                piggy_unit_index = 2,
                bag_requirement = 20,
                dialogs = {
                    explode = "Play_alm_pda9_13",
                    show = "Play_alm_pda9_07"
                },
                sequences = {
                    explode = "anim_pig_explode",
                    grow = "anim_pig_grow",
                    show = "show"
                }
            },
            {
                range = 400,
                sequre_zone_index = 3,
                piggy_unit_index = 3,
                bag_requirement = 80,
                dialogs = {
                    explode = "Play_alm_pda9_14",
                    show = "Play_alm_pda9_08"
                },
                sequences = {
                    explode = "anim_pig_explode",
                    grow = "anim_pig_grow",
                    show = "show"
                }
            },
            {
                range = 500,
                sequre_zone_index = 4,
                piggy_unit_index = 4,
                bag_requirement = 240,
                dialogs = {
                    explode = "Play_alm_pda9_15",
                    show = "Play_alm_pda9_09"
                },
                sequences = {
                    explode = "anim_pig_explode",
                    grow = "anim_pig_grow",
                    show = "show"
                }
            },
            {
                range = 0,
                piggy_unit_index = 4,
                bag_requirement = 560,
                dialogs = {
                    explode = "Play_alm_pda9_16",
                    show = "Play_alm_pda9_10"
                },
                sequences = {
                    explode = "anim_pig_explode",
                    show = "show_eyes"
                }
            }
        }
    },
    piggyrevenge = {
        pig_levels = {
            {
                secure_zone_index = 1,
                range = 200,
                piggy_unit_index = 1,
                bag_requirement = 0,
                rewards = reward_1,
                dialogs = dialog_1,
                sequences = sequence_1
            },
            {
                secure_zone_index = 1,
                range = 200,
                piggy_unit_index = 1,
                bag_requirement = 1,
                rewards = reward_2,
                dialogs = dialog_2,
                sequences = sequence_2,
                buff_pool = {
                    "utility"
                }
            },
            {
                secure_zone_index = 2,
                range = 300,
                piggy_unit_index = 2,
                bag_requirement = 20,
                rewards = reward_3,
                dialogs = dialog_3,
                sequences = sequence_3,
                buff_pool = {
                    "utility",
                    "offensive"
                }
            },
            {
                secure_zone_index = 3,
                range = 400,
                piggy_unit_index = 3,
                bag_requirement = 80,
                rewards = reward_4,
                dialogs = dialog_4,
                sequences = sequence_4,
                buff_pool = {
                    "utility",
                    "defensive"
                }
            },
            {
                secure_zone_index = 4,
                range = 500,
                piggy_unit_index = 4,
                bag_requirement = 240,
                rewards = reward_5,
                dialogs = dialog_5,
                sequences = sequence_5,
                buff_pool = {
                    "offensive"
                }
            },
            {
                range = 0,
                piggy_unit_index = 4,
                bag_requirement = 560,
                rewards = reward_6,
                dialogs = dialog_6,
                sequences = sequence_6,
                buff_pool = {
                    "defensive"
                }
            }
        }
    }
}

_G.tweak_data.player = {}

_G.tweak_data.alarm_pager = {}

_G.tweak_data.player.damage = {
    base_respawn_time_penalty = 5,
    DODGE_INIT = 0,
    respawn_time_penalty = 30
}

_G.tweak_data.player.damage.omniscience = {}

_G.tweak_data.preplanning = {
    gui = {
        type_icons_path = "guis/dlcs/deep/textures/pd2/pre_planning/preplan_icon_types"
    }
}

_G.tweak_data.upgrades = {
    ammo_bag_base = 4,
    bodybag_crate_base = 3,
    copr_high_damage_multiplier = { 20, 2 },
    doctor_bag_base = 2,
    ecm_feedback_retrigger_interval = 240,
    ecm_jammer_base_battery_life = 20,
    first_aid_kit = {
        first_aid_kit_auto_recovery = { 500 }
    },
    grenade_crate_base = 3,
    cocaine_stacks_convert_levels = {
        30,
        25
    },
    cocaine_stacks_tick_rounding = 4,
    cocaine_stacks_tick_t = 4,
    cocaine_stacks_decay_t = 8,
    cocaine_stacks_dmg_absorption_value = 0.1,
    max_cocaine_stacks_per_tick = 240,
    max_total_cocaine_stacks = 600,
    morale_boost_time = 10,
    sentry_gun_base_ammo = 100,
    sentry_gun_base_armor = 10,
    on_headshot_dealt_cooldown = 2,
    player_damage_health_ratio_threshold = 0.5,
    wild_max_triggers_per_time = 4
}

_G.tweak_data.upgrades.values = {}

_G.tweak_data.upgrades.values.player = {
    copr_activate_bonus_health_ratio = { 0.4 },
    copr_kill_life_leech = { 2, 2 },
    copr_out_of_health_move_slow = { 0.2 },
    copr_static_damage_ratio = { 0.2, 0.1 },
    copr_speed_up_on_kill = { 1 },
    damage_control_cooldown_drain = {
        { 0, 1 },
        { 35, 2 }
    },
    dodge_shot_gain = {
        { 0.2, 4 }
    },
    chico_injector_low_health_multiplier = {
        { 0.5, 0.25 }
    },
    chico_injector_health_to_speed = {
        { 5, 1 }
    },
    melee_damage_stacking = {
        {
            max_multiplier = 16,
            melee_multiplier = 1
        }
    },
    pocket_ecm_jammer_base = {
        {
            affects_cameras = true,
            cooldown_drain = 6,
            affects_pagers = true,
            feedback_interval = 1,
            duration = 6,
            feedback_range = 2500
        }
    },
    pocket_ecm_heal_on_kill = { 2 },
    smoke_screen_ally_dodge_bonus = { 0.1 },
    tag_team_base = {
        {
            kill_health_gain = 1.5,
            radius = 0.6,
            distance = 18,
            kill_extension = 1.3,
            duration = 12,
            tagged_health_gain_ratio = 0.5
        }
    },
    tag_team_cooldown_drain = {
        {
            tagged = 0,
            owner = 2
        },
        {
            tagged = 2,
            owner = 2
        }
    },
    tag_team_damage_absorption = {
        {
            kill_gain = 0.2,
            max = 2
        }
    }
}

_G.tweak_data.upgrades.values.team = {
    health = {
        hostage_multiplier = {
            1.06
        }
    },
    stamina = {
        hostage_multiplier = {
            1.12
        }
    },
    crew_throwable_regen = { 35 },
    hostage_absorption = { 0.05 },
    hostage_absorption_limit = 8,
    pocket_ecm_heal_on_kill = { 1 }
}

_G.tweak_data.upgrades.values.temporary = {
    copr_ability = {
        { true, 6 },
        { true, 10 }
    },
    first_aid_damage_reduction = {
        { 0.9, 120 }
    },
    chico_injector = {
        { 0.75, 6 }
    },
    pocket_ecm_kill_dodge = {
        { 0.2, 30, 1 }
    }
}

_G.tweak_data.weapon = {}

_G.game_state_machine = {}

_G.managers = {}

_G.IS_VR = ...

_G.AmmoBagBase = {}

_G.AmmoBagInteractionExt = {}

_G.BaseInteractionExt = {}

_G.BlackMarketGui = {}

_G.BaseNetworkSession = {}

_G.BodyBagsBagBase = {}

_G.BodyBagsBagInteractionExt = {}

_G.CarryData = {}

_G.CustomAmmoBagBase = {}

_G.GrenadeCrateBase = {}

_G.GrenadeCrateInteractionExt = {}

_G.CallbackEventHandler = {}

_G.CarryInteractionExt = {}

_G.CarryTweakData = {}

_G.CoreShapeManager = {

    ShapeBoxMiddle = {}
}

_G.CoreWorldInstanceManager = {}

_G.CircleBitmapGuiObject = {}

_G.CivilianDamage = {}

_G.CopDamage = {}

_G.DoctorBagBase = {}

_G.DoctorBagBaseInteractionExt = {}

_G.Drill = {}

_G.ECMJammerBase = {}

_G.ElementExperience = {}

_G.ElementJobValue = {}

_G.ElementWaypoint = {}

_G.EventListenerHolder = {}

_G.FirstAidKitBase = {}

_G.TimerGui = {}

_G.DigitalGui = {}

_G.ExperienceManager = {}

_G.GamePlayCentralManager = {}

_G.GroupAITweakData = {
    enemy_spawn_groups = {
        marshal_squad = {
            spawn_cooldown = 60,
            max_nr_simultaneous_groups = 2,
            initial_spawn_delay = 90,
            amount = {
                2,
                2
            },
            spawn = {
                {
                    respawn_cooldown = 30,
                    amount_min = 1,
                    rank = 2,
                    freq = 1,
                    unit = "marshal_shield",
                    tactics = self._tactics.marshal_shield
                },
                {
                    respawn_cooldown = 30,
                    amount_min = 1,
                    rank = 1,
                    freq = 1,
                    unit = "marshal_marksman",
                    tactics = self._tactics.marshal_marksman
                }
            },
            spawn_point_chk_ref = table.list_to_set({
                "tac_shield_wall", "tac_shield_wall_ranged",
                "tac_shield_wall_charge"
            })
        }
    }
}

_G.GroupAIStateBase = {}

_G.GroupAIStateBesiege = {}

_G.IngameWaitingForPlayersState = {}

_G.IntimitateInteractionExt = {}

_G.JobManager = {}

_G.LevelsTweakData = {}

_G.LobbyCodeMenuComponent = {}

_G.LootManager = {}

_G.ListenerHolder = {}

_G.CriminalsManager = {}

_G.EnemyManager = {}

_G.PlayerManager = {}

_G.PlayerDamage = {}

_G.PrePlanningManager = {}

_G.GageAssignmentManager = {}

_G.HudChallengeNotification = {}

_G.HUDManager = {}

_G.HUDManagerVR = {}

_G.HUDMissionBriefing = {}

_G.HUDHeistTimer = {}

_G.HuskPlayerMovement = {}

_G.ChatManager = {}

_G.ObjectInteractionManager = {}

_G.LocalizationManager = {}

_G.MenuComponentManager = {}

_G.MenuNodeGui = {}

_G.MissionAssetsManager = {}

_G.MissionBriefingGui = {}

_G.MissionBriefingTabItem = {}

_G.MissionDoor = {}

_G.MissionDoorDeviceInteractionExt = {}

_G.MissionScriptElement = {}

_G.ModifiersManager = {}

_G.MoneyManager = {}

_G.mvector3 = {}

_G.NetworkBaseExtension = {}

_G.NetworkPeer = {}

_G.PlayerCamera = {}

_G.PlayerMovement = {}

_G.PlayerStandard = {}

_G.SentryGunBase = {}

_G.SentryGunMovement = {}

_G.SentryGunWeapon = {}

_G.SideJobEventManager = {}

_G.SkirmishTweakData = {}

_G.StatisticsManager = {}

_G.SystemMenuManager = {}

_G.SmokeScreenEffect = {}

_G.TeamAIBase = {}

_G.TradeManager = {}

_G.UseInteractionExt = {}

_G.VehicleDrivingExt = {}

_G.WorldDefinition = {}

_G.ZipLine = {}

_G.call_on_next_update = function(func, optional_key)
end

_G.callback = function(o, base_callback_class, base_callback_func_name, base_callback_param)
end

_G.over = function(seconds, f, fixed_dt)
end

_G.wait = function(seconds, fixed_dt)
end

_G.clone = function(TC)
end

_G.deep_clone = function(TC)
end
CoreTable.deep_clone = _G.deep_clone

function class(super)
end

function PlayerManager:upgrade_value(category, upgrade)
end

function PlayerManager:upgrade_level(category, upgrade)
end

function BaseInteractionExt:set_contour(color, opacity)
end

function MoneyManager:get_contract_money_by_stars(job_stars, risk_stars, job_days, job_id, level_id, extra_params)
end

function math.bezier(points, t)
end

function math.lerp(a, b, lerp)
end

function table.count(v, func)
end

function table.map_copy(map)
end

function table.deep_map_copy(map)
end

function table.map_append(t, ...)
end

function table.set(...)
    return table.list_to_set({
        ...
    })
end

function table.list_to_set(list)
end

function table.get_key(map, wanted_key_value)
end

function table.random(t)
end

function table.random_key(t)
end

function table.delete(v, e)
end

function table.exclude(t, e)
end

function table.filter(t, func)
end

function table.contains_only(v, e)
end

function table.true_for_all(t, predicate)
end

_G.CoreMenuNode = {}

_G.CoreMenuNode.MenuNode = {}

_G.CoreMenuNodeGui = {}

_G.CoreMenuNodeGui.NodeGui = {}
