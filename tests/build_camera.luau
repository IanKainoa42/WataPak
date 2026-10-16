local Camera = require("../src/ReplicatedStorage/Shared/BuildCamera")

assert(Camera.zoom(1, 1) < 1, "zoom in should bring the camera closer")
assert(Camera.zoom(1, -1) > 1, "zoom out should pull the camera back")
assert(Camera.zoom(0.5, 20) == Camera.MinZoom, "zoom in should stop at the close limit")
assert(Camera.zoom(1.8, -20) == Camera.MaxZoom, "zoom out should stop at the far limit")

local x, z = Camera.panPixels(0, 0, 80, 40, 1, 750, 70, 36)
assert(x < 0 and z < 0, "dragging the map right and down should move the focus left and back")
local edgeX, edgeZ = Camera.panPixels(0, 0, -100000, 100000, 1, 750, 70, 36)
assert(edgeX == 36 and edgeZ == -36, "panning should stop at the plot edge")

local resetX, resetZ, resetZoom = Camera.reset()
assert(resetX == 0 and resetZ == 0 and resetZoom == 1, "center should restore the original view")

print("build camera controls: OK")
