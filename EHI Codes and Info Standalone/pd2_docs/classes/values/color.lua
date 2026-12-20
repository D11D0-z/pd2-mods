Color = {}

Color = {

    white = Color(1,1,1),

    black = Color(0,0,0),

    red = Color(1,0,0),

    green = Color(0,1,0),

    blue = Color(0,0,1),

    cyan = Color(0,0,1),

    yellow = Color(1,1,0),

    purple = Color(1,0,1),

    transparent = Color(0,0,0,0),

    transparent_white = Color(0,1,1,1),
}

function Color(a, r, g, b) end

function Color(r, g, b) end

function Color(hex) end

function Color() end

function Color:unpack() end

function Color:with_alpha(a) end

function Color:with_blue(b) end

function Color:with_green(g) end

function Color:with_red(r) end
