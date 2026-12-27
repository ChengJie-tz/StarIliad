local events =
{
    EventHandler("active", function(inst)
        if inst.sg:HasStateTag("retracted")
            and not inst.sg:HasStateTag("busy")
            and not inst.sg:HasStateTag("dead")
            and not (inst.components.health ~= nil and inst.components.health:IsDead()) then
            inst.sg:GoToState("extending")
        end
    end),

    EventHandler("attacked", function(inst)
        if inst.sg.currentstate.name == "idle_extend"
            and not (inst.components.health ~= nil and inst.components.health:IsDead()) then
            inst.sg:GoToState("hit")
        end
    end),

    EventHandler("death", function(inst)
        if not inst.sg:HasStateTag("dead") then
            inst.sg:GoToState("death")
        end
    end),
}

local states =
{
    State {
        name = "idle_retract",
        tags = { "idle", "retracted" },

        onenter = function(inst)
            inst:SetExtended(false)
            inst:SetAttackable(false)
            inst.AnimState:PlayAnimation("idle_retract", true)
        end,
    },

    State {
        name = "extending",
        tags = { "busy" },

        onenter = function(inst)
            inst:SetExtended(true)
            inst.AnimState:PlayAnimation("extending")
            inst.SoundEmitter:PlaySound("dontstarve_DLC003/common/traps/spear")
        end,

        timeline =
        {
            TimeEvent(5 * FRAMES, function(inst)
                inst:InflictDamage()
            end),
        },

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:AnimDone() then
                    inst.sg:GoToState("idle_extend")
                end
            end),
        },
    },

    State {
        name = "idle_extend",
        tags = { "idle", "extended" },

        onenter = function(inst)
            inst:SetExtended(true)
            inst:SetAttackable(true)
            inst.AnimState:PlayAnimation("idle_extend")
        end,
    },

    State {
        name = "hit",
        tags = { "busy", "hit", "extended" },

        onenter = function(inst)
            inst.AnimState:PlayAnimation("hit")
        end,

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:AnimDone() then
                    if inst.components.health ~= nil and inst.components.health:IsDead() then
                        inst.sg:GoToState("death")
                    else
                        inst.sg:GoToState("idle_extend")
                    end
                end
            end),
        },
    },

    State {
        name = "death",
        tags = { "busy", "dead" },

        onenter = function(inst)
            inst.persists = false
            inst.AnimState:PlayAnimation("breaking")
            inst.SoundEmitter:PlaySound("dontstarve_DLC003/common/traps/speartrap_break")
        end,

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:AnimDone() then
                    SpawnAt("stariliad_spear_trap_broken", inst)
                    inst:Remove()
                end
            end),
        },
    },
}

return StateGraph("SGstariliad_spear_trap", states, events, "idle_retract")
