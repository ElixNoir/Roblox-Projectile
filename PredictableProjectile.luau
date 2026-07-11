--- Author: COMT

--!native


-- -- State

local Module = {}
Module.__index = Module

export type PredictableProjectile = typeof(setmetatable({} :: {
    BasePart: BasePart,
      
    InitialAcceleration: vector,
    InitialCFrame: CFrame,
    InitialVelocity: vector,
      
    RaycastParameters: RaycastParams,

    Identity: number,

    update: (self: PredictableProjectile, raycastDirection: vector) -> ...any
}, Module))


-- -- Helpers

local os_clock = os.clock()


-- -- State

local FreeList: {number}
local FreeTop = 10000 -- Maximum expected projectiles
local Projectiles: {PredictableProjectile} = {}

local BaseParts: {BasePart} = table.create(FreeTop)
local CFrames: {CFrame} = table.create(FreeTop)

local FixedStepTime = 1 / 60 -- The smaller the fixed step, the less performant yet more accurate

do
    local cframe = CFrame.new()
    for identity = 1, FreeTop do
        CFrames[identity] = cframe
        Projectiles[identity] = setmetatable({
            InitialAcceleration = vector.zero,
            InitialCFrame = cframe,
            InitialVelocity = vector.zero,

            Identity = identity
        }, Module)
    end
end


-- -- Functions

function Module.fetch(): PredictableProjectile
    local identity = FreeList[FreeTop]
    FreeTop -= 1
    return Projectiles[identity]
end

function Module.step()
    local elapsedTime = now - self.InitialTime
    local initialAcceleration, initialCFrame, initialVelocity = self.InitialAcceleration, self.InitialCFrame, self.InitialVelocity
  
    for identity, projectile in Projectiles do
        CFrames[identity] = initialCFrame + initialVelocity * elapsedTime + initialAcceleration * elapsedTime * elapsedTime / 2
        projectile:update(initialVelocity + initialAcceleration * elapsedTime)
    end
  
    workspace:BulkMoveTo(BaseParts, CFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

--[[
    A more accurate variant of 'step()', but also less performant.
]]
function Module.fixedStep()
    local now = os_clock()
    local steps = (now - LastTime) // FixedStepTime
    
    if steps == 0 then
        return
    end

    local initialAcceleration, initialCFrame, initialVelocity = self.InitialAcceleration, self.InitialCFrame, self.InitialVelocity
  
    for elapsedTime = LastTime, now, steps do
        local cframe = projectile.BasePart.CFrame
        for identity, projectile in Projectiles do
            CFrames[identity] = initialCFrame + initialVelocity * elapsedTime + initialAcceleration * elapsedTime * elapsedTime / 2
            projectile:update(initialVelocity + initialAcceleration * elapsedTime)
        end

        workspace:BulkMoveTo(BaseParts, CFrames, Enum.BulkMoveMode.FireCFrameChanged)
    end
    
    LastTime += steps * FixedStepTime
end


-- -- Methods

function Module.release(self: PredictableProjectile)
    local identity = self.Identity
  
    local basePart = BaseParts[identity]
    basePart.Parent = nil

    FreeTop += 1
    FreeList[FreeTop] = identity
end

function Module.update(self: PredictableProjectile, raycastDirection: vector) -- default implementation
    local cast = workspace:ShapeCast(self.BasePart, raycastDirection, self.RaycastParameters)
    -- to-do
end


-- -- End

return Module
