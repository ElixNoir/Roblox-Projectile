--- Author: COMT

--!native


-- -- State

local Module = {}
Module.__index = Module

export type Projectile = typeof(setmetatable({} :: {
    Acceleration: vector,
    BasePart: BasePart,
    Velocity: vector,
    RaycastParameters: RaycastParams

    Identity: number,

    update: (self: Projectile, raycastDirection: vector) -> ...any
}, Module))


-- -- Helpers

local os_clock = os.clock()


-- -- State

local FreeList: {number}
local FreeTop = 10000 -- Maximum expected projectiles
local Projectiles: {Projectile} = {}

local BaseParts: {BasePart} = table.create(FreeTop)
local CFrames: {CFrame} = table.create(FreeTop)

local FixedStepTime = 1 / 60 -- The smaller the fixed step, the less performant yet more accurate
local LastTime = os_clock()

do
    local cframe = CFrame.new()
    for identity = 1, FreeTop do
        CFrames[identity] = cframe
        Projectiles[identity] = setmetatable({
            Acceleration = vector.zero,
            Identity = identity,
            Velocity = vector.zero
        }, Module)
    end
end


-- -- Functions

function Module.fetch(): Projectile
    local identity = FreeList[FreeTop]
    FreeTop -= 1
    return Projectiles[identity]
end

function Module.step()
    local now = os_clock()
    local deltaTime = now - LastTime
    LastTime = now
  
    for identity, projectile in Projectiles do
        local velocity = self.Velocity
        CFrames[identity] = self.BasePart.CFrame + velocity * deltaTime
        self.Velocity = velocity + self.Acceleration * deltaTime
        projectile:update(velocity)
    end
  
    workspace:BulkMoveTo(BaseParts, CFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

--[[
    A more accurate variant of 'step()', but also less performant.
]]
function Module.fixedStep()
    local steps = (now - LastTime) // FixedStepTime
    
    if steps == 0 then
        return
    end
    
    for identity, projectile in Projectiles do
        local velocity = projectile.Velocity
        local cframe = projectile.BasePart.CFrame
    
        for _ = 1, steps do
            cframe += velocity * FixedStepTime
            velocity += projectile.Acceleration * FixedStepTime
        end
    
        CFrames[identity] = cframe
        projectile.Velocity = velocity
    
        projectile:update(velocity)
    end
    
    LastTime += steps * FixedStepTime
    
    workspace:BulkMoveTo(BaseParts, CFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

--[[
    A variant of 'fixedStep()' which updates projectiles every fixed step rather than after a whole step.  This is even less performant.
]]
function Module.fixedStepSimultaneous()
    local steps = (now - LastTime) // FixedStepTime
    
    if steps == 0 then
        return
    end

    for _ = 1, steps do
        for identity, projectile in Projectiles do
            local velocity = projectile.Velocity
            local cframe = projectile.BasePart.CFrame
        
            cframe += velocity * FixedStepTime
            velocity += projectile.Acceleration * FixedStepTime
        
            CFrames[identity] = cframe
            projectile.Velocity = velocity
        
            projectile:update(velocity)
        end
    end
    
    LastTime += steps * FixedStepTime
    
    workspace:BulkMoveTo(BaseParts, CFrames, Enum.BulkMoveMode.FireCFrameChanged)
end


-- -- Methods

function Module.release(self: Projectile)
    local identity = self.Identity
  
    local basePart = BaseParts[identity]
    basePart.Parent = nil

    FreeTop += 1
    FreeList[FreeTop] = identity
end

function Module.update(self: Projectile, raycastDirection: vector) -- default implementation
    local cast = workspace:ShapeCast(self.BasePart, raycastDirection, self.RaycastParameters)
    -- to-do
end


-- -- End

return Module
