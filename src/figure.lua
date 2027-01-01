-- One demon on the field. Its collision and own movement are off, only this mod decides where it is.
local TAG = "DemonFollowers"
local get, call = unreal.object.get, unreal.object.call
local world = unreal.gameplay_statics
local cap = require "cap"
local veil = require "veil"

local M = {}
local loaded = {}                   -- demons whose figure and effect were loaded beforehand
local leaving = {}                  -- those that fade out: { one =, age = (below 0 while it still waits), gone = }

local function same(a, b) return math.abs(a - b) < 0.005 end
local function cube(v) return { X = v, Y = v, Z = v } end

-- Height of the demon's feet (from the position of the actor). The origin of the figure (Mesh) is the ground it was made on.
-- Floating demons float by their animation (the origin of the navigator Pixie was within 5 cm of the ground too).
local function ground_of(actor)
    return call(get(actor, "Mesh"), "K2_GetComponentLocation").Z - call(actor, "K2_GetActorLocation").Z
end

-- For the log: the bottom of the collision shape. Of no use as the feet (it is off the ground for the hero).
local function capsule_of(actor)
    local capsule = get(actor, "CapsuleComponent")
    return capsule and call(capsule, "K2_GetComponentLocation").Z - call(capsule, "GetScaledCapsuleHalfHeight") - call(actor, "K2_GetActorLocation").Z or 0
end

-- For the log: size, origin of the figure, bottom of the collision shape, height and lower end of the figure (from the position of the actor).
function M.describe(actor)
    local ok, middle, box = pcall(call, actor, "GetActorBounds", false, false)
    local z = call(actor, "K2_GetActorLocation").Z
    return ("scale %.3f mesh %.3f origin %.1f capsule %.1f height %.0f lowest %.1f"):format(call(actor, "GetActorScale3D").X,
        get(get(actor, "Mesh"), "RelativeScale3D").X, ground_of(actor), capsule_of(actor), ok and box.Z * 2 or 0, ok and middle.Z - box.Z - z or 0)
end

-- Removes demons left over from an earlier run and gives their number.
function M.sweep()
    local left = world.GetAllActorsWithTag(TAG) or {}
    for _, actor in ipairs(left) do pcall(call, actor, "K2_DestroyActor") end
    return #left
end

local Figure = {}
Figure.__index = Figure

local function still(actor)         -- stops collision and its own movement
    call(actor, "SetActorEnableCollision", false)
    for _, part in ipairs(call(actor, "K2_GetComponentsByClass", "/Script/Engine.MovementComponent") or {}) do
        call(part, "SetComponentTickEnabled", false)
    end
end

-- The people of the story who fight along for a while have no motion for running: their tables have nothing there, or standing (npc609).
-- They have one for walking, made for the scenes of the story. It is not in the table, so it is played by its path.
local WALKERS = { npc605 = true, npc607 = true, npc609 = true, npc611 = true, npc629 = true }
local WALK_SPEED, SLOWEST, FASTEST = 140, 0.8, 2.2     -- cm per second it is played at its own speed for (they are made for 96 to 138), and the limits of its speed

local function walk_of(actor)
    local folder, name = tostring(get(get(actor, "Mesh"), "SkeletalMesh")):match("(/Game/.*)/Mesh/SK_(npc%d+)")
    if not name or not WALKERS[name] then return end
    local file = "AN_" .. name .. "_EVT_v_walk_loop"
    local path = ("%s/Anim/Event/%s.%s"):format(folder, file, file)
    local ok, there = pcall(unreal.system.LoadAsset_Blocking, path)
    if ok and there then return path end
    infinifusion.log("no motion for walking: " .. path)
end

-- Loads a demon with its effect, so that nothing stops when it appears.
function M.prepare(id)
    if loaded[id] then return end
    loaded[id] = true
    pcall(function()
        local class = smtvv.devil_asset_table.GetDevilAssetClassData(id)
        if class and unreal.system.LoadClassAsset_Blocking(class) then veil.prepare(class) end
    end)
end

-- factor is set by the player. 1 (100%) is the demon's own size or the size that fits the limit (cap.lua), the same as 100% in ADN.
function M.spawn(id, at, yaw, factor)
    local class = smtvv.devil_asset_table.GetDevilAssetClassData(id)
    if not class or not unreal.system.LoadClassAsset_Blocking(class) then return nil, "no figure for " .. id end
    local turn = math.rad(yaw) / 2
    -- Only X, Y and Z: points of the trail may carry more (air), and the game refuses those.
    local place = { Translation = { X = at.X, Y = at.Y, Z = at.Z }, Rotation = { X = 0, Y = 0, Z = math.sin(turn), W = math.cos(turn) }, Scale3D = cube(1) }
    local actor = world.BeginDeferredActorSpawnFromClass(class, place, "AlwaysSpawn", nil)
    if not actor then return nil, "not spawned: " .. tostring(class) end
    local self = setmetatable({ actor = actor, id = id, yaw = yaw, factor = factor, size = factor, lift = 0, visible = true, rate = 1, checked = 0 }, Figure)
    local ok, why = pcall(function()
        call(actor, "SetActorEnableCollision", false)
        world.FinishSpawningActor(actor, place)
        still(actor)
        self.cap = cap.of(actor, id)
        self.size = factor * self.cap
        self.tag = unreal.object { object = actor, persistent = true, restore = false, set = { Tags = { TAG, TAG .. "_speaker" } } }     -- the second one is for a talk (talk.lua)
        self:fit()
        self.player = call(actor, "GetComponentByClass", "/Script/Project.CharaMotionPlayerComponent")
        self.walk = walk_of(actor)
        self.going = self.walk and "WALK" or call(actor, "HasValidMotion", "RUN") and "RUN" or nil      -- the motion for moving
        self:play("IDLE01")
    end)
    if not ok then self:destroy(); return nil, tostring(why) end
    infinifusion.log(("figure: %d %s %s radius=%.0f moves=%s"):format(id, tostring(class):match("[^.]+$"), M.describe(actor), self.radius, tostring(self.going)))
    return self
end

-- Sets the size and measures the height of the feet again. Measures the width only when the size changed.
function Figure:fit()
    if not same(call(self.actor, "GetActorScale3D").X, self.size) then call(self.actor, "SetActorScale3D", cube(self.size)) end
    self.foot = ground_of(self.actor)
    if self.measured ~= self.size then
        self.measured = self.size
        local ok, _, box = pcall(call, self.actor, "GetActorBounds", false, false)
        local capsule = get(self.actor, "CapsuleComponent")
        self.middle = ok and math.max(30, math.min(200, box.Z)) or 80         -- about half its height
        self.radius = math.min(250, math.max(capsule and call(capsule, "GetScaledCapsuleRadius") or 40, ok and box.Z * 0.5 or 0))
    end
end

function Figure:resize(factor)
    self.factor, self.size = factor, factor * self.cap
    self:fit()
end

function Figure:alive() return (pcall(call, self.actor, "K2_GetActorLocation")) end

function Figure:destroy()
    if self.tag then pcall(self.tag.remove, self.tag); self.tag = nil end
    return (pcall(call, self.actor, "K2_DestroyActor"))
end

function Figure:play(motion)
    self.motion = motion
    if motion == "WALK" then
        unreal.system.LoadAsset_Blocking(self.walk)     -- the game may have put it away meanwhile
        call(self.actor, "EventPlayMotion", self.walk, true, 0.2, 0)
        self.rate = 1                                   -- it always begins with this
        return
    end
    call(self.actor, "PlayMotion", motion, false, 0, false, 0, 0)
end

-- Plays another motion on the spot until rest, or for its length in seconds, if it ends by itself.
function Figure:act(motion, long)
    local before = self.acting
    self.acting = { motion = motion, left = long, age = 0, before = before and before.motion }
    if self.player and self.rate ~= 1 then self.rate = 1; call(self.player, "SetPlayRate", 1) end
    self:switch(motion, before)
end

-- Back to standing, at once.
function Figure:rest()
    local before = self.acting
    if not before then return end
    self.acting = nil
    self:switch("IDLE01", before)
end

-- A motion that ends by itself lets the next one wait until it is over, so that one is cut short here.
function Figure:switch(motion, before)
    local cut = before and before.left and self.player
    if cut then pcall(call, self.player, "InitMotionQueue") end
    self:play(motion)
    if cut then pcall(call, self.player, "ForceProgressCurrentAnim") end
end

-- Every frame while it acts. At the end, standing is put in line shortly before, so that one goes over into the other.
function Figure:go_on(seconds)
    local now = self.acting
    now.age = now.age + seconds
    if now.before and now.before ~= now.motion and now.age > 0.3 then       -- once: whether the game took the new one
        local ok, id = pcall(call, self.player, "GetCurrentMotionID")
        if ok and type(id) == "string" and id:match("[^:]+$") == now.before then
            infinifusion.log(("%s of %d did not give way to %s"):format(now.before, self.id, now.motion))
            call(self.actor, "StopMotion")
            self:play(now.motion)
        end
        now.before = nil
    end
    if not now.left then return end
    now.left = now.left - seconds
    if now.left <= 0.3 and not now.ending then now.ending = true; self:play("IDLE01") end
    if now.left <= 0 then self.acting = nil end
end

-- Not to be seen at first, then there little by little. effect: with the one of its kind. It stands still meanwhile.
-- waits: until it is its turn (due) and it stands at its place (begin).
function Figure:arrive(effect, waits)
    self.coming = { age = 0, long = veil.SOFT, effect = effect, waits = waits }
    veil.fade(self.actor, 1)
end

-- To be called when it stands at its place.
function Figure:begin()
    local now = self.coming
    if not now or not now.due then return end
    if not self.visible then return self:here() end         -- no light where nobody is seen
    now.waits, now.due = nil, nil
    if now.effect then now.long = veil.come(self.actor, self.size) end
end

-- There at once.
function Figure:here()
    if not self.coming then return end
    self.coming = nil
    veil.fade(self.actor, 0)
end

-- Every frame, whatever else it does.
function Figure:appear(seconds)
    local now = self.coming
    if not now or now.waits then return end
    now.age = now.age + seconds
    if now.age >= now.long then return self:here() end
    veil.fade(self.actor, 1 - now.age / now.long)
end

-- Goes with the effect after delay seconds, by itself. It no longer belongs to the others.
function M.leave(one, delay)
    one:here()
    leaving[#leaving + 1] = { one = one, age = -delay }
end

function M.tick(seconds)
    for i = #leaving, 1, -1 do
        local it = leaving[i]
        it.age = it.age + seconds
        if it.age >= 0 and not it.gone then it.gone = true; veil.go(it.one.actor, it.one.size) end
        if it.age >= veil.GO or it.gone and not veil.fade(it.one.actor, it.age / veil.GO) then
            table.remove(leaving, i)
            it.one:destroy()
        end
    end
end

-- Those that still fade out are gone at once.
function M.clear()
    for _, it in ipairs(leaving) do it.one:destroy() end
    leaving = {}
end

function Figure:show(visible)
    local now = self.coming
    visible = visible and not (now and now.waits and not now.due)
    if self.visible == visible then return end
    self.visible = visible
    call(self.actor, "SetActorHiddenInGame", not visible)
end

-- lift is the small difference between trail and ground. Changes smoothly, not at once.
function Figure:settle(lift, seconds) self.lift = self.lift + (lift - self.lift) * (1 - math.exp(-15 * seconds)) end

-- Looks at an actor with the head and the eyes, as people in the game do. nil: straight ahead. Demons made without it do nothing.
function Figure:look(actor)
    if self.seeing == actor then return end
    self.seeing = actor
    pcall(function()
        if actor then
            call(self.actor, "BI_LookAt", get(actor, "Mesh"), "Gaze_Target")
            call(self.actor, "BI_SetLimitLookAtRange", true)            -- not over the shoulder
        else
            call(self.actor, "BI_LookAt", nil, "None")
        end
    end)
end

-- Puts the feet at at and turns smoothly to where it goes. speed is the distance per second.
function Figure:move(at, yaw, speed, seconds)
    if yaw then
        local turn = (yaw - self.yaw + 180) % 360 - 180
        self.yaw = self.yaw + turn * (1 - math.exp(-10 * seconds))
    end
    call(self.actor, "K2_SetActorLocationAndRotation", { X = at.X, Y = at.Y, Z = at.Z + self.lift - self.foot },
        { Pitch = 0, Yaw = self.yaw, Roll = 0 }, false, true)
    if self.acting and speed < 60 then self:go_on(seconds); return end
    self:rest()                     -- it has to walk
    local want = self.motion
    if self.going and speed > 60 then want = self.going elseif speed < 25 then want = "IDLE01" end
    if want ~= self.motion then self:play(want) end
    local rate = 1
    if self.motion == "RUN" then rate = math.max(0.5, math.min(1.4, speed / 600))
    elseif self.motion == "WALK" then rate = math.max(SLOWEST, math.min(FASTEST, speed / (WALK_SPEED * self.size))) end
    if self.player and math.abs(rate - self.rate) > 0.1 then
        self.rate = rate
        call(self.player, "SetPlayRate", rate)
    end
    self.checked = self.checked + seconds
    if self.checked < 1 then return end
    self.checked = 0
    local before = self.foot
    self:fit()                      -- corrects it if the game changed the size or the position of the figure
    if math.abs(before - self.foot) > 1 then infinifusion.log(("foot of %d: %.1f -> %.1f"):format(self.id, before, self.foot)) end
    if self.motion ~= "WALK" and not call(self.actor, "IsSameMotion", self.motion) then       -- starts the animation again if it ended
        self.again = (self.again or 0) + 1
        if self.again <= 5 then infinifusion.log(("motion of %d ended: %s"):format(self.id, self.motion)) end
        self:play(self.motion)
    end
end

return M
