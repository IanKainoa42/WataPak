local BuildCamera = {}

BuildCamera.BaseHeight = 104
BuildCamera.BaseDepth = 78
BuildCamera.MinZoom = 0.45
BuildCamera.MaxZoom = 1.8

function BuildCamera.zoom(current, steps)
    return math.clamp(current * (1 - steps * 0.18), BuildCamera.MinZoom, BuildCamera.MaxZoom)
end

function BuildCamera.panPixels(x, z, deltaX, deltaY, zoom, viewportHeight, fieldOfView, limit)
    local distance = math.sqrt(BuildCamera.BaseHeight ^ 2 + BuildCamera.BaseDepth ^ 2)
    local studsPerPixel = 2 * distance * zoom * math.tan(math.rad(fieldOfView / 2))
        / math.max(viewportHeight, 1)
    return math.clamp(x - deltaX * studsPerPixel, -limit, limit),
        math.clamp(z - deltaY * studsPerPixel * 1.6, -limit, limit)
end

function BuildCamera.reset()
    return 0, 0, 1
end

return BuildCamera
