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

-- The black picture of the game: none, out (getting dark), fade (dark), in (getting bright). nil if the game does not tell.
local NAMES = { ["0"] = "none", ["1"] = "out", ["2"] = "in", ["3"] = "fade" }
local ENOUGH = 0.7      -- it takes a second to get bright. From here on, the hero is seen well
local picture
M.fading = 0            -- seconds it has been getting bright

-- To be called every frame while it matters. Gives the picture.
function M.poll(seconds)
    local ok, now = pcall(call, FADE, "GetFadeState")
    now = ok and now ~= nil and tostring(now) or ""
    now = now:match("(%w+)$") or ""             -- the last word of E_UI_FADE_STATE_IN, or a number
    picture = NAMES[now] or now:lower()
    if picture ~= "none" and picture ~= "out" and picture ~= "in" and picture ~= "fade" then picture = nil end
    M.fading = picture == "in" and M.fading + seconds or 0
    return picture
end

-- Whether the picture is bright enough, after they waited so many seconds. Never waits for long.
function M.bright(waited)
    if waited >= 3 or picture == "none" then return true end
    if not picture then return waited >= 1 end
    return picture == "in" and M.fading >= ENOUGH
end

return M
