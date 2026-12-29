-- The upper limit of the size at 100%. For a demon above it, 100% is the size that fits. Small demons are not changed.
-- Keep this file the same in demon-followers and any-demon-navi.
--
-- Measured from the positions of the bones, in the idle pose right after spawning. There is no table of demons, so it also works
-- for demons that other mods add or change. Not GetActorBounds: it only sees one sphere on the body, which does not match the figure.
local HEIGHT = 260                  -- from the ground to the highest point (cm). 1.5 times the hero (about 173)
local WIDTH = 350                   -- the longer of depth and width (cm). About twice the hero, for wings and long bodies
-- Bones that are markers, not body parts. Those with this in the name are not measured
local MARKS = { "lookat", "ik_", "_ik", "virtual", "position", "target", "camera", "effect", "root", "vfx", "locator", "direction",
                "addpose", "ground", "^move", "ui_info", "_pos", "null", "dammy", "dummy", "nub" }
local get, call = unreal.object.get, unreal.object.call

local M = {}

local function is_mark(name)
    name = name:lower()
    for _, mark in ipairs(MARKS) do if name:find(mark) then return true end end
    return false
end

-- Height and width at size 1.0.
local function measure(actor)
    local mesh, scale = get(actor, "Mesh"), call(actor, "GetActorScale3D").X
    local base = call(mesh, "K2_GetComponentLocation")              -- the origin of the figure is at the feet
    local ahead, right = call(actor, "GetActorForwardVector"), call(actor, "GetActorRightVector")
    local low, high, back, front, left, far, count = 0, 0, math.huge, -math.huge, math.huge, -math.huge, 0
    for i = 0, call(mesh, "GetNumBones") - 1 do
        local name = call(mesh, "GetBoneName", i)
        if not is_mark(tostring(name)) then
            local at = call(mesh, "GetSocketLocation", name)
            local x, y, z = at.X - base.X, at.Y - base.Y, at.Z - base.Z
            local a, r = x * ahead.X + y * ahead.Y, x * right.X + y * right.Y
            low, high, count = math.min(low, z), math.max(high, z), count + 1
            back, front, left, far = math.min(back, a), math.max(front, a), math.min(left, r), math.max(far, r)
        end
    end
    if count >= 6 then return (high - low) / scale, math.max(front - back, far - left) / scale, count end
    local box = call(get(mesh, "SkeletalMesh"), "GetImportedBounds")        -- a figure with hardly any bones that does not move
    return box.Origin.Z + box.BoxExtent.Z, 2 * math.max(box.BoxExtent.X, box.BoxExtent.Y), count
end

-- The factor at 100% (1 or less). 1 if it cannot be measured.
function M.of(actor, id)
    local ok, height, width, count = pcall(measure, actor)
    if not ok or not (height > 0 and width >= 0) then
        infinifusion.log(("cap: cannot measure %d: %s"):format(id, tostring(height)))
        return 1
    end
    local factor = math.min(1, HEIGHT / height, WIDTH / math.max(1, width))
    infinifusion.log(("cap: %d height=%.0f width=%.0f bones=%d 100%%=%.2f"):format(id, height, width, count, factor))
    return factor
end

return M
