function CopActionWalk._nav_point_pos(nav_point)
    if nav_point then
        if nav_point.x then
            return nav_point
        end
        local elem = nav_point.element
        local pos = elem and elem.value and elem:value("position")
        if pos then
            return pos
        end
    end
    return Vector3()
end
