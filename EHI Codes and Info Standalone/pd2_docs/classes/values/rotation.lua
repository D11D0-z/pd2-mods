Rotation = {}

function Rotation(yaw, pitch, roll) end

function Rotation(yaw, pitch) end

function Rotation(yaw) end

function Rotation(forward, up) end

function Rotation() end

function Rotation:inverse() end

function Rotation:look_at(forward, up) end

function Rotation:pitch() end

function Rotation:roll() end

function Rotation:rotation_difference(r1,r2) end

function Rotation:slerp(target,alpha) end

function Rotation:vector_rotation(_) end

function Rotation:x() end

function Rotation:xyz(x,y,z) end

function Rotation:y() end

function Rotation:yaw() end

function Rotation:yaw_pitch_roll(yaw,pitch,roll) end

function Rotation:z() end
