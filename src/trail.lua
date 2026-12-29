-- The trail of the hero's feet. Finds positions behind by the distance along it. Uses no functions of the game.
local STEP = 10                     -- adds a point each time this distance is covered (cm)
local KEEP = 4000                   -- length to keep (cm)

local Trail = {}
Trail.__index = Trail

local function far(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2 + (a.Z - b.Z) ^ 2) end

-- back has the points behind the hero where the demons line up first (nearest first). at is the hero's feet.
function Trail.new(back, at)
    local self = setmetatable({ points = {}, first = 1, last = 0, head = 0, now = at }, Trail)
    for i = #back, 1, -1 do self:add(back[i]) end
    self:add(at)
    return self
end

function Trail:add(at)
    local last = self.points[self.last]
    self.head = last and last.s + far(last.at, at) or 0
    self.last = self.last + 1
    self.points[self.last] = { at = at, s = self.head }
end

function Trail:push(at)
    local last = self.points[self.last]
    local d = far(last.at, at)
    self.now, self.head = at, last.s + d
    if d < STEP then return end
    self.last = self.last + 1
    self.points[self.last] = { at = at, s = self.head }
    while self.last - self.first > 1 and self.points[self.first + 1].s < self.head - KEEP do
        self.points[self.first] = nil
        self.first = self.first + 1
    end
end

-- The position s from the start of the trail.
function Trail:at(s)
    local a = self.points[self.first]
    if s <= a.s then return a.at end
    local b = { at = self.now, s = self.head }
    for i = self.last, self.first, -1 do
        local p = self.points[i]
        if p.s <= s then a = p; break end
        b = p
    end
    local k = b.s > a.s and math.min(1, (s - a.s) / (b.s - a.s)) or 1
    return { air = a.at.air or b.at.air, X = a.at.X + (b.at.X - a.at.X) * k, Y = a.at.Y + (b.at.Y - a.at.Y) * k, Z = a.at.Z + (b.at.Z - a.at.Z) * k }
end

return Trail
