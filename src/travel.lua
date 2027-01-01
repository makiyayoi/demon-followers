-- Tells a journey by leyline from everything else that puts the hero somewhere else.
local call = unreal.object.call
local M = {}

local LEYLINE = "/Game/Blueprints/Map/Gimic/Common/Base/BP_RyuketsuBase.BP_RyuketsuBase_C"
local FADE = "/Script/Project.Default__UIFade"
local NEAR = 1000       -- the game puts the hero 3.5 to 5.5 m from the leyline (all 47 of them)
local SAME = 1500       -- closer than this to where the hero left, it was no journey

local function distance(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2 + (a.Z - b.Z) ^ 2) end

-- Distance to the nearest leyline of the map.
local function nearest(at)
    local best = math.huge
    for _, one in ipairs(unreal.gameplay_statics.GetAllActorsOfClass(LEYLINE) or {}) do
        local ok, place = pcall(call, one, "K2_GetActorLocation")
        if ok and place then best = math.min(best, distance(at, place)) end
    end
    return best
end

-- Whether the hero has come to a leyline. left: where it was before, on the same map. nil: on another map.
-- Second: whether it stands at a leyline at all.
function M.arrived(at, left)
    local ok, far = pcall(nearest, at)
    if not ok then infinifusion.log("leylines: " .. tostring(far)) return false, false end
    local there = far <= NEAR
    return there and not (left and distance(left, at) < SAME), there, far
end

-- The black picture of the game. What it says while nothing is going on is learned during play.
local usual
local function state()
    local ok, now = pcall(call, FADE, "GetFadeState")
    return ok and now ~= nil and tostring(now) or nil
end
function M.learn() usual = state() end

-- Whether the picture is bright again, waited seconds after the controls came back. Never waits for long.
function M.bright(waited)
    if waited >= 3 then return true end
    local now = usual and state()
    if not now then return waited >= 1 end
    return waited >= 0.3 and now == usual
end

return M
