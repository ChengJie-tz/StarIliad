require("stategraphs/commonstates")
local easing = require("easing")

local actionhandlers =
{
}

local events =
{
    CommonHandlers.OnDeath(),
}

local function SetShadowScale(inst, scale)
    inst.DynamicShadow:SetSize(1.2 * scale, 0.75 * scale)
end

local function LaunchProjectile(inst, pos)
    inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/common/mega_shot")

    local proj = SpawnAt("stariliad_green_donut_projectile", inst)
    table.insert(proj.no_tags, "stariliad_space_pirate")
    proj.components.complexprojectile:Launch(pos, inst)

    -- local rotation = inst.Transform:GetRotation()
    -- local cloud = SpawnAt("stariliad_pistol_shoot_cloud_green", inst)
    -- cloud.Transform:SetRotation(rotation)
end

local states =
{
    -- State {
    --     name = "spawned",
    --     tags = { "busy" },

    --     onenter = function(inst)
    --         inst.AnimState:PlayAnimation("deploy")
    --         SetShadowScale(inst, 0)
    --         inst.sg.statemem.t = 0
    --     end,

    --     onupdate = function(inst, dt)
    --         local t = inst.sg.statemem.t
    --         if t then
    --             t = t + dt
    --             inst.sg.statemem.t = t
    --             local len1 = 10 * FRAMES --pop up time
    --             local len2 = 6 * FRAMES  --drop down time
    --             if t < len1 then
    --                 SetShadowScale(inst, easing.outQuad(t, 0, 0.7, len1))
    --             else
    --                 t = t - len1
    --                 if t < len2 then
    --                     SetShadowScale(inst, easing.inOutQuad(t, 0.7, 0.3, len2))
    --                 else
    --                     SetShadowScale(inst, 1)
    --                     inst.sg.statemem.t = nil
    --                 end
    --             end
    --         end
    --     end,

    --     timeline =
    --     {
    --         TimeEvent(0 * FRAMES, function(inst) inst.SoundEmitter:PlaySound("WX_rework/shadowdebuffer/start") end),
    --     },

    --     events =
    --     {
    --         EventHandler("animover", function(inst)
    --             if inst.AnimState:AnimDone() then
    --                 inst.sg:GoToState("idle")
    --             end
    --         end),
    --     },

    --     onexit = function(inst)
    --         SetShadowScale(inst, 1)
    --         inst.DynamicShadow:Enable(true)
    --     end,
    -- },

    State {
        name = "spawned",
        tags = { "busy" },

        onenter = function(inst)
            inst.AnimState:PlayAnimation("revive_from_death2")
        end,

        timeline =
        {
            TimeEvent(0 * FRAMES, function(inst) inst.SoundEmitter:PlaySound("WX_rework/shadowdebuffer/start") end),
        },

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:AnimDone() then
                    inst.sg:GoToState("idle")
                end
            end),
        },
    },

    State {
        name = "attacking_pre",
        tags = { "attack", "busy" },
        onenter = function(inst)
            inst.AnimState:PlayAnimation("debuffscan_pre")
        end,

        events = {
            EventHandler("animover", function(inst)
                inst.sg:GoToState("attacking")
            end),
        },
    },

    State {
        name = "attacking",
        tags = { "attack", "busy" },
        onenter = function(inst)
            if not inst.AnimState:IsCurrentAnimation("debuffscan_loop") then
                inst.AnimState:PlayAnimation("debuffscan_loop", true)
            end
        end,

        onupdate = function(inst)
            local target = inst.components.combat.target
            if target then
                inst:ForceFacePoint(target:GetPosition())

                if not inst.components.combat:InCooldown() then
                    inst.components.combat:StartAttack()
                    LaunchProjectile(inst, target:GetPosition())
                end
            end
        end,
    },

    State {
        name = "attacking_pst",
        tags = {},
        onenter = function(inst)
            inst.AnimState:PlayAnimation("debuffscan_pst")
        end,

        events = {
            EventHandler("animover", function(inst)
                inst.sg:GoToState("idle")
            end),
        },
    },
}

CommonStates.AddIdle(states)

CommonStates.AddDeathState(states, {
    --#SFX
    TimeEvent(0 * FRAMES, function(inst)
        inst.SoundEmitter:PlaySound("WX_rework/shadowdebuffer/stop", nil, 0.6)
    end),
    TimeEvent(8 * FRAMES, function(inst)
        inst.Light:Enable(false)
        inst.DynamicShadow:Enable(false)
        inst.Physics:SetActive(false)
        inst.persists = false
    end),
    TimeEvent(9 * FRAMES, function(inst)
        inst.SoundEmitter:PlaySound("rifts5/wagstaff_boss/missile_explode", nil, 0.3)
    end),

})

return StateGraph("SGstariliad_boss_ashley_drone", states, events, "spawned", actionhandlers)
