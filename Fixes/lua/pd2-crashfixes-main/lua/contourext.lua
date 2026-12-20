local _pre_destroy = ContourExt.pre_destroy
function ContourExt:pre_destroy(...)
    if not managers.occlusion then
        return
    end
    return _pre_destroy(self, ...)
end
