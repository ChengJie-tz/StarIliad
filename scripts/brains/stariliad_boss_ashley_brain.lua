require "behaviours/chaseandattack"
require "behaviours/runaway"
require "behaviours/wander"

local MAX_WANDER_DIST = 12
local MAX_CHASE_TIME = 20
local MAX_CHASE_DIST = 50
local RUN_AWAY_DIST = 5
local STOP_RUN_AWAY_DIST = 15

local function CanCastCommon(inst, can_busy)
    if IsEntityDead(inst, true) then
        return false
    end

    if not can_busy and inst.sg:HasStateTag("busy") then
        return false
    end

    return true
end

local function CanCastDodge(inst)
    if not CanCastCommon(inst, true) then
        return false
    end

    if GetTime() - inst.last_dodge_time < 2 then
        return false
    end

    if inst.sg:HasStateTag("nododge") then
        return false
    end

    local cooldown = inst.components.combat:GetCooldown()

    return inst.components.combat:HasTarget() and cooldown < 0.2
end

local function DistanceCheckWrapper(mypos, targetpos, old_dist, aggressive)
    if aggressive then
        return function(new_pos)
            return (new_pos - mypos):Length() < old_dist
        end
    else
        return function(new_pos)
            return (new_pos - mypos):Length() >= old_dist and (targetpos - new_pos):Length() < STOP_RUN_AWAY_DIST
        end
    end
end

local function CastDodge(inst)
    -- local x, y, z = inst.Transform:GetWorldPosition()
    -- local ents = TheSim:FindEntities(x, y, z, 4, nil, { "FX", "INLIMBO" }, { "_combat", "projectile" })

    -- local threads
    -- for _, v in pairs(ents) do

    -- end

    local dodge_pos
    local target = inst.components.combat.target
    local mypos = inst:GetPosition()
    if target then
        local targetpos = target:GetPosition()
        local towards = targetpos - mypos
        local dist = towards:Length()

        local cooldown = inst.components.combat:GetCooldown()

        if cooldown > 0.2 then
            -- Faraway
            local offset = FindWalkableOffset(inst:GetPosition(), math.random() * 360, 8, 10, nil, false,
                DistanceCheckWrapper(mypos, targetpos, dist, true), true,
                false)

            if offset then
                dodge_pos = mypos + offset
            else
                dodge_pos = mypos - towards
            end

            -- print("Faraway", cooldown)
        else
            -- Close to
            local offset = FindWalkableOffset(inst:GetPosition(), math.random() * 360, 8, 10, nil, false,
                DistanceCheckWrapper(mypos, targetpos, dist, false), true,
                false)

            if offset then
                dodge_pos = mypos + offset
            else
                dodge_pos = mypos + towards
            end

            -- print("Close to", cooldown)
        end
    else
        local offset = FindWalkableOffset(inst:GetPosition(), math.random() * 360, 4, 10, nil, false, nil, true, false) or
            Vector3FromTheta(math.random() * PI2)

        dodge_pos = mypos + offset
    end

    inst.sg:GoToState("dodge", { pos = dodge_pos })

    inst.last_dodge_time = GetTime()
end

local function CanCastDeployDrones(inst)
    if not CanCastCommon(inst) then
        return false
    end

    if inst.components.health:GetPercent() > 0.8 then
        return false
    end

    if GetTime() - inst.last_deploy_drones_time < 30 then
        return false
    end

    -- if inst.components.leader:GetNumFollowers() > 1 then
    --     return false
    -- end


    if inst:GetNumDrones() >= 2 then
        return false
    end


    return true
end

local function CastDeployDrones(inst)
    inst.sg:GoToState("deploy_drones")

    inst.last_deploy_drones_time = GetTime()
end

local function CanCastSwordDash(inst)
    if not CanCastCommon(inst) then
        return false
    end

    if inst.components.health:GetPercent() > 0.6 then
        return false
    end

    if GetTime() - inst.last_sword_dash_time < 10 then
        return false
    end

    local target = inst.components.combat.target

    return target and target:IsValid() and inst:IsNear(target, 12)
end

local function CastSwordDash(inst)
    if inst.components.combat.target then
        inst.sg:GoToState("sword_dash_yell", { target = inst.components.combat.target })
    end

    inst.last_sword_dash_time = GetTime()
end

local function CanCastThrowIce(inst)
    if not CanCastCommon(inst) then
        return false
    end

    if inst.components.health:GetPercent() > 0.5 then
        return false
    end

    if GetTime() - inst.last_throw_ice_time < 13 then
        return false
    end

    local target = inst.components.combat.target

    return target and target:IsValid() and inst:IsNear(target, 15)
end

local function CastThrowIce(inst)
    if inst.components.combat.target then
        inst.sg:GoToState("throw_ice_pre", { target = inst.components.combat.target })
    end

    inst.last_throw_ice_time = GetTime()
end

local function CanCastSpawnHologram(inst)
    if not CanCastCommon(inst) then
        return false
    end

    if inst.components.health:GetPercent() > 0.4 then
        return false
    end

    if GetTime() - inst.last_spawn_hologram_time < 60 then
        return false
    end



    if inst:GetNumHolograms() >= 2 then
        return false
    end

    local target = inst.components.combat.target

    return target and target:IsValid() and inst:IsNear(target, 15)
end

local function CastSpawnHologram(inst)
    inst.sg:GoToState("spawn_hologram")

    inst.last_spawn_hologram_time = GetTime()
end


local function GetTargetPos(inst)
    local target = inst.components.combat.target
    if target then
        return target:GetPosition()
    end
end

local function GetHomePos(inst)
    return inst.components.knownlocations and inst.components.knownlocations:GetLocation("home")
end

local StariliadBossAshleyBrain = Class(Brain, function(self, inst)
    Brain._ctor(self, inst)
end)

function StariliadBossAshleyBrain:OnStart()
    local root = PriorityNode(
        {
            WhileNode(function() return CanCastDodge(self.inst) end,
                "CastDodge",
                ActionNode(function()
                    CastDodge(self.inst)
                end)
            ),

            WhileNode(function() return CanCastDeployDrones(self.inst) end,
                "CastDeployDrones",
                ActionNode(function()
                    CastDeployDrones(self.inst)
                end)
            ),

            WhileNode(function() return CanCastSwordDash(self.inst) end,
                "CastSwordDash",
                ActionNode(function()
                    CastSwordDash(self.inst)
                end)
            ),

            WhileNode(function() return CanCastThrowIce(self.inst) end,
                "CastThrowIce",
                ActionNode(function()
                    CastThrowIce(self.inst)
                end)
            ),

            WhileNode(function() return CanCastSpawnHologram(self.inst) end,
                "CastSpawnHologram",
                ActionNode(function()
                    CastSpawnHologram(self.inst)
                end)
            ),

            WhileNode(
                function()
                    return self.inst.components.combat.target ~= nil
                        and self.inst.components.combat:InCooldown()
                end,
                "AvoidTarget",
                PriorityNode(
                    {
                        RunAway(self.inst, {
                            getfn = function()
                                return self.inst.components.combat.target
                            end
                        }, RUN_AWAY_DIST, STOP_RUN_AWAY_DIST),
                        Wander(self.inst, GetTargetPos, MAX_WANDER_DIST, {
                            minwaittime = 0,
                            randwaittime = 0,
                        }, nil, nil, nil, { should_run = true }),
                    },
                    0.1)
            ),

            ChaseAndAttack(self.inst, MAX_CHASE_TIME, MAX_CHASE_DIST),

            Wander(self.inst, GetHomePos, MAX_WANDER_DIST, nil, nil, nil, nil, { should_run = true }),
        }, .1)

    self.bt = BT(self.inst, root)
end

return StariliadBossAshleyBrain
