Unit = {}

function Unit:activate(...) end

function Unit:activate_graphic_group(...) end

function Unit:activate_mover(...) end

function Unit:active(...) end

function Unit:add_body_activation_callback(...) end

function Unit:add_body_enabled_callback(...) end

function Unit:add_velocity(...) end

function Unit:airborn(...) end

function Unit:anim_data() end

function Unit:anim_groups(...) end

function Unit:anim_is_playing(...) end

function Unit:anim_is_playing_to(...) end

function Unit:anim_length(...) end

function Unit:anim_play(...) end

function Unit:anim_play_loop(...) end

function Unit:anim_play_to(...) end

function Unit:anim_playing_speed(...) end

function Unit:anim_playing_to(...) end

function Unit:anim_set_time(...) end

function Unit:anim_state_machine(...) end

function Unit:anim_stop(...) end

function Unit:anim_time(...) end

function Unit:animation_timer() end

function Unit:approximate_orientation(...) end

function Unit:armor_skin() end

function Unit:ballistic_raycast(...) end

function Unit:base() end

function Unit:body(name) end

function Unit:body(index) end

function Unit:body_group(...) end

function Unit:bounding_sphere_radius(...) end

function Unit:brain() end

function Unit:camera() end

function Unit:can_activate_mover(...) end

function Unit:can_activate_mover_isolated(...) end

function Unit:carry_data() end

function Unit:character_damage() end

function Unit:children() end

function Unit:clear_body_activation_callbacks(...) end

function Unit:clear_body_enabled_callbacks(...) end

function Unit:configure_constraint(...) end

function Unit:constraint_type(...) end

function Unit:contour() end

function Unit:damage() end

function Unit:deactivate(...) end

function Unit:debug_callback(...) end

function Unit:decal_surface(...) end

function Unit:destructible(...) end

function Unit:digital_gui() end

function Unit:digital_gui_upper(...) end

function Unit:disable_constraint(...) end

function Unit:disable_constraint_group(...) end

function Unit:disable_rendering_permanent(...) end

function Unit:driving(...) end

function Unit:editable_gui(...) end

function Unit:editor_id() end

function Unit:effect_spawner(...) end

function Unit:effect_spawner_group(...) end

function Unit:enable_constraint(...) end

function Unit:enable_constraint_group(...) end

function Unit:enabled(...) end

function Unit:event_listener() end

function Unit:extensions() end

function Unit:extensions_infos(...) end

function Unit:find_bodies(...) end

function Unit:find_units(...) end

function Unit:find_units_quick(...) end

function Unit:get_active_mover_offset(...) end

function Unit:get_animation_delta_position(...) end

function Unit:get_animation_delta_rotation(...) end

function Unit:get_body_index(...) end

function Unit:get_destructible_index(...) end

function Unit:get_object(name) end

function Unit:get_objects_by_type(type) end

function Unit:get_phantom_index(...) end

function Unit:get_rope_index(...) end

function Unit:has_constraint(...) end

function Unit:has_material_assigned(...) end

function Unit:id() end

function Unit:in_slot(slot) end

function Unit:in_slot(slot_mask) end

function Unit:interaction() end

function Unit:inventory() end

function Unit:is_constraint_enabled(...) end

function Unit:kill_mover(...) end

function Unit:light_group(...) end

function Unit:link(unit) end

function Unit:link(obj, unit, from_obj) end

function Unit:local_position() end

function Unit:local_rotation() end

function Unit:m_position(out) end

function Unit:m_rotation(out) end

function Unit:make_ball_and_socket(...) end

function Unit:make_limited_hinge(...) end

function Unit:mass(...) end

function Unit:material(name) end

function Unit:material_config() end

function Unit:mission_door_device(...) end

function Unit:move(...) end

function Unit:movement() end

function Unit:mover(...) end

function Unit:mover_by_name(...) end

function Unit:moving() end

function Unit:moving_reason(...) end

function Unit:name() end

function Unit:network() end

function Unit:network_sync() end

function Unit:num_bodies() end

function Unit:num_destructibles(...) end

function Unit:num_phantoms(...) end

function Unit:num_ropes(...) end

function Unit:occluded() end

function Unit:occlusion_time(...) end

function Unit:oobb() end

function Unit:orientation_object() end

function Unit:parent() end

function Unit:phantom(...) end

function Unit:phantom_by_index(...) end

function Unit:play_redirect(...) end

function Unit:play_state(...) end

function Unit:position() end

function Unit:push(...) end

function Unit:push_at(...) end

function Unit:push_cone(...) end

function Unit:push_rnd(...) end

function Unit:push_sphere(...) end

function Unit:radius(...) end

function Unit:raycast(type, from, to, ...) end

function Unit:refresh_object_materials(...) end

function Unit:release_animation(...) end

function Unit:reload_anim_state_machine(...) end

function Unit:remove_body_activation_callback(...) end

function Unit:remove_body_enabled_callback(...) end

function Unit:remove_constraint(...) end

function Unit:rope(...) end

function Unit:rotate_with(...) end

function Unit:rotation() end

function Unit:sampled_velocity(...) end

function Unit:script_data() end

function Unit:separate(...) end

function Unit:separate_distance(...) end

function Unit:separate_weight(...) end

function Unit:set_active_mover_offset(...) end

function Unit:set_animatable_enabled(...) end

function Unit:set_animation_lod(...) end

function Unit:set_animation_timer(...) end

function Unit:set_animations_enabled(...) end

function Unit:set_approximate_orientation(...) end

function Unit:set_body_activation_callback(...) end

function Unit:set_body_collision_callback(...) end

function Unit:set_body_enabled_callback(...) end

function Unit:set_destructible_collision_callback(...) end

function Unit:set_driving(...) end

function Unit:set_editor_id(...) end

function Unit:set_enabled(...) end

function Unit:set_extension_update_enabled(ext, enabled) end

function Unit:set_local_position(pos) end

function Unit:set_local_rotation(rot) end

function Unit:set_material_config(material_name, b, callback, n) end

function Unit:set_mover_collision_callback(...) end

function Unit:set_moving(...) end

function Unit:set_object_visibility(...) end

function Unit:set_position(pos) end

function Unit:set_radius(...) end

function Unit:set_rotation(rot) end

function Unit:set_separate(...) end

function Unit:set_separate_distance(...) end

function Unit:set_separate_weight(...) end

function Unit:set_shadows_disabled(disabled) end

function Unit:set_slot(slot) end

function Unit:set_spawn_delayed(...) end

function Unit:set_timer(...) end

function Unit:set_velocity(...) end

function Unit:set_visibility(...) end

function Unit:set_visible(visible) end

function Unit:shadows_disabled() end

function Unit:slot() end

function Unit:sound() end

function Unit:sound_source() end

function Unit:spawn_manager(...) end

function Unit:switch_body_off(...) end

function Unit:switch_body_on(...) end

function Unit:switch_body_on_with_no_velocity(...) end

function Unit:timer() end

function Unit:timer_gui() end

function Unit:type() end

function Unit:unit_data() end

function Unit:unlink() end

function Unit:update_render_templates(...) end

function Unit:updated(...) end

function Unit:vehicle(...) end

function Unit:velocity() end

function Unit:visibility(...) end

function Unit:visible() end

function Unit:warp_to(rot, pos) end

function Unit:warp_to_floor(...) end

function Unit:wire_data(...) end
