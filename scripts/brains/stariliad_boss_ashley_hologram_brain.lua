require "behaviours/chaseandattack"
require "behaviours/runaway"
require "behaviours/follow"
require "behaviours/wander"

local MAX_WANDER_DIST = 12
local MAX_CHASE_TIME = 20
local MAX_CHASE_DIST = 40
local RUN_AWAY_DIST = 5
local STOP_RUN_AWAY_DIST = 10

local MIN_FOLLOW_DIST = 2
local TARGET_FOLLOW_DIST = 4
local MAX_FOLLOW_DIST = 8

local function GetLeader(inst)
    return inst.components.follower ~= nil and inst.components.follower:GetLeader() or nil
end

local function GetTargetPos(inst)
    local target = inst.components.combat.target
    if target ~= nil then
        return target:GetPosition()
    end
end

local function GetWanderPos(inst)
    local leader = GetLeader(inst)
    if leader ~= nil then
        return leader:GetPosition()
    end
end

local StariliadBossAshleyHologramBrain = Class(Brain, function(self, inst)
    Brain._ctor(self, inst)
end)

function StariliadBossAshleyHologramBrain:OnStart()
    local root = PriorityNode(
        {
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

            Follow(self.inst, GetLeader, MIN_FOLLOW_DIST, TARGET_FOLLOW_DIST, MAX_FOLLOW_DIST),

            Wander(self.inst, GetWanderPos, MAX_WANDER_DIST, nil, nil, nil, nil, { should_run = true }),
        }, .1)

    self.bt = BT(self.inst, root)
end

return StariliadBossAshleyHologramBrain
