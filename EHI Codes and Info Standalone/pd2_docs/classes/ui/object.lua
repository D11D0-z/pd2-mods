Object = {}

function Object:x() end

function Object:world_x() end

function Object:set_x(x) end

function Object:set_world_x(x) end

function Object:y() end

function Object:world_y() end

function Object:set_y(y) end

function Object:set_world_y(y) end

function Object:position() end

function Object:world_position() end

function Object:set_position(x, y) end

function Object:set_world_position(x, y) end

function Object:left() end

function Object:world_left() end

function Object:set_left(x) end

function Object:set_world_left(x) end

function Object:right() end

function Object:world_right() end

function Object:set_right(x) end

function Object:set_world_right(x) end

function Object:top() end

function Object:world_top() end

function Object:set_top(y) end

function Object:set_world_top(y) end

function Object:bottom() end

function Object:world_bottom() end

function Object:set_bottom(y) end

function Object:set_world_bottom(y) end

function Object:lefttop() end

function Object:world_lefttop() end

function Object:set_lefttop(x, y) end

function Object:set_world_lefttop(x, y) end

function Object:righttop() end

function Object:world_righttop() end

function Object:set_righttop(x, y) end

function Object:set_world_righttop(x, y) end

function Object:leftbottom() end

function Object:world_leftbottom() end

function Object:set_leftbottom(x, y) end

function Object:set_world_leftbottom(x, y) end

function Object:rightbottom() end

function Object:world_rightbottom() end

function Object:set_rightbottom(x, y) end

function Object:set_world_rightbottom(x, y) end

function Object:center_x() end

function Object:world_center_x() end

function Object:set_center_x(x) end

function Object:set_world_center_x(x) end

function Object:center_y() end

function Object:world_center_y() end

function Object:set_center_y(y) end

function Object:set_world_center_y(y) end

function Object:center() end

function Object:world_center() end

function Object:set_center(x, y) end

function Object:set_world_center(x, y) end

function Object:move(x, y) end

function Object:width() end

function Object:set_width(w) end

function Object:w() end

function Object:set_w(w) end

function Object:height() end

function Object:set_height(h) end

function Object:h() end

function Object:set_h(h) end

function Object:size() end

function Object:set_size(w, h) end

function Object:grow(x, y) end

function Object:shape() end

function Object:world_shape() end

function Object:set_shape(x, y, w, h) end

function Object:set_world_shape(x, y, w, h) end

function Object:visible() end

function Object:tree_visible() end

function Object:set_visible(visible) end

function Object:show() end

function Object:hide() end

function Object:align(align) end

function Object:set_align(align) end

function Object:halign() end

function Object:set_halign(halign) end

function Object:valign() end

function Object:set_valign(valign) end

function Object:alpha() end

function Object:set_alpha(alpha) end

function Object:layer() end

function Object:world_layer() end

function Object:set_layer(layer) end

function Object:name() end

function Object:set_name(name) end

function Object:inside(x, y) end

function Object:outside(x, y) end

function Object:parent() end

function Object:root() end

function Object:animate(func, ...) end

function Object:stop(anim_thread) end

function Object:script() end

function Object:set_script(script) end

function Object:has_script() end

function Object:configure(config) end

function Object:mouse_move(func) end
function Object:mouse_enter(func) end
function Object:mouse_exit(func) end
function Object:mouse_click(func) end
function Object:mouse_double_click(func) end
function Object:mouse_press(func) end
function Object:mouse_release(func) end
function Object:key_click(func) end
function Object:key_press(func) end
function Object:key_release(func) end
function Object:enter_text(func) end
function Object:button_click(func) end
function Object:button_press(func) end
function Object:button_release(func) end
function Object:axis_move(func) end

function Object:after(...) end
function Object:gui(...) end
function Object:unit(...) end
