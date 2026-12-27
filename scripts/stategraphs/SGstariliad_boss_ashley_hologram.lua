require("stategraphs/commonstates")

local actionhandlers =
{
}

local events =
{
    CommonHandlers.OnLocomote(true, false),
    EventHandler("attacked", function(inst)
        if inst.components.health ~= nil and not inst.components.health:IsDead() then
            inst.sg:GoToState("hit")
        end
    end),

    CommonHandlers.OnDeath(),

    EventHandler("doattack", function(inst, data)
        if inst.components.health ~= nil and not inst.components.health:IsDead() and
            (not inst.sg:HasStateTag("busy") or
                (inst.sg:HasStateTag("hit") and not inst.sg:HasStateTag("electrocute"))
            )
        then
            local target = data ~= nil and data.target or inst.components.combat.target
            if target ~= nil and target:IsValid() then
                inst.sg:GoToState("attack", { target = target })
            end
        end
    end),
}

local function DoFoleySounds(inst)
    if inst.foleysound ~= nil then
        inst.SoundEmitter:PlaySound(inst.foleysound)
    end
end

local function DoRunSounds(inst)
    if inst.sg.mem.footsteps > 3 then
        PlayFootstep(inst, .6)
    else
        inst.sg.mem.footsteps = inst.sg.mem.footsteps + 1
        PlayFootstep(inst, 1)
    end
end

local function ResetFootsteps(inst)
    inst.sg.mem.footsteps = 0
end

local states =
{
    State {
        name = "hit",
        tags = { "hit", "busy" },

        onenter = function(inst)
            inst.components.locomotor:Stop()
            inst:ClearBufferedAction()

            inst.AnimState:PlayAnimation("hit")

            -- inst:StartHologramGlitch(0.2, 1)
            inst:StartHologramGlitch(0.1, 0.4)

            inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/stariliad_boss_ashley/hologram_hurt")

            inst.sg:SetTimeout(6 * FRAMES)
        end,

        ontimeout = function(inst)
            inst.sg:GoToState("idle", true)
        end,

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
        name = "attack",
        tags = { "attack", "busy" },

        onenter = function(inst, data)
            inst.components.combat:StartAttack()
            inst.components.locomotor:Stop()

            inst.AnimState:PlayAnimation("atk_pre")
            inst.AnimState:PushAnimation("atk", false)

            inst.SoundEmitter:PlaySound("dontstarve/wilson/attack_weapon")

            local target = data ~= nil and data.target or inst.components.combat.target
            inst.sg.statemem.target = target
            if target ~= nil and target:IsValid() then
                inst:ForceFacePoint(target:GetPosition())
            end
        end,

        timeline =
        {
            TimeEvent(8 * FRAMES, function(inst)
                inst.components.combat:DoAttack(inst.sg.statemem.target)
                inst.sg:RemoveStateTag("attack")
                inst.sg:RemoveStateTag("busy")
            end),
        },

        events =
        {
            EventHandler("animqueueover", function(inst)
                if inst.AnimState:AnimDone() then
                    inst.sg:GoToState("idle")
                end
            end),
        },
    },

    State {
        name = "death",
        tags = { "busy", "dead", "nointerrupt" },

        onenter = function(inst)
            inst:StopBrain()
            inst.components.locomotor:Stop()
            inst:ClearBufferedAction()

            if inst.components.combat ~= nil then
                inst.components.combat:DropTarget()
            end

            inst:StopHologramGlitch()
            inst:StartHologramDeathFade()

            local combat = inst.components.combat
            if combat ~= nil
                and combat.lastattacker ~= nil
                and combat.lastattacker:IsValid()
                and GetTime() - combat:GetLastAttackedTime() <= 0.5 then
                inst:ForceFacePoint(combat.lastattacker:GetPosition())
            end

            inst.AnimState:PlayAnimation("hit")
            inst.Physics:SetMotorVel(-15, 0, 0)

            inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/stariliad_boss_ashley/hologram_hurt")

            inst.sg.statemem.exploded = false
        end,

        onupdate = function(inst)
            local t = inst.sg:GetTimeInState()
            if t < 1 then
                inst.Physics:SetMotorVel(-15 * (1 - t), 0, 0)
            elseif not inst.sg.statemem.exploded then
                inst.Physics:Stop()
            end

            if not inst.sg.statemem.exploded then
                if inst.sg.statemem.last_explode_time == nil or GetTime() - inst.sg.statemem.last_explode_time > 0.05 then
                    local offset = Vector3FromTheta(math.random() * TWOPI, math.random() * 1)
                    offset.y = GetRandomMinMax(0.2, 2.0)

                    -- local fx2 = SpawnAt("stariliad_ball_explode_red_fx2", inst, { 0.3, 0.3, 0.3 }, offset)
                    -- fx2.AnimState:SetDeltaTimeMultiplier(0.3)

                    local fx3 = SpawnAt("stariliad_ball_explode_red_fx3", inst, { 0.4, 0.4, 0.4 }, offset)
                    inst.sg.statemem.last_explode_time = GetTime()

                    if inst.sg.statemem.last_explode_sound_time == nil or GetTime() - inst.sg.statemem.last_explode_sound_time > 0.1 then
                        inst.SoundEmitter:PlaySound(
                            "stariliad_sound2/sfx/prefabs/stariliad_boss_ashley/hologram_death_explode1")
                        inst.sg.statemem.last_explode_sound_time = GetTime()
                    end
                end
            end
        end,

        timeline =
        {
            TimeEvent(0 * FRAMES, function(inst)
                -- local frames = inst.AnimState:GetCurrentAnimationNumFrames()
                -- local percent = frames > 0 and math.min(1, 6 / frames) or 1
                -- inst.AnimState:SetPercent("hit", percent)
                -- inst.AnimState:Pause()

                local percent = inst.AnimState:GetCurrentAnimationTime() / inst.AnimState:GetCurrentAnimationLength()
                inst.AnimState:SetPercent("hit", percent)
            end),

            TimeEvent(1.5, function(inst)
                inst.sg.statemem.exploded = true

                SpawnAt("stariliad_laser_ring", inst, { 0.85, 0.85, 0.85 })
                SpawnAt("stariliad_laser_explosion", inst, { 0.85, 0.85, 0.85 })

                for angle = 0, 315, 45 do
                    local fx = SpawnAt("stariliad_ball_explode_red_fx", inst)
                    fx:SetMinMaxScale(0.3, 0.6)
                    fx.Transform:SetRotation(angle)
                    fx.Physics:SetMotorVel(10, 0, 0)
                end

                inst.SoundEmitter:PlaySound(
                    "stariliad_sound2/sfx/prefabs/stariliad_boss_ashley/hologram_death_explode2")

                inst.Physics:SetActive(false)

                inst:Hide()
            end),

            TimeEvent(5, function(inst)
                inst:Remove()
            end),
        },
    },
}

CommonStates.AddIdle(states, nil, "idle_loop")

CommonStates.AddRunStates(states,
    {
        starttimeline =
        {
            TimeEvent(4 * FRAMES, function(inst)
                PlayFootstep(inst)
                DoFoleySounds(inst)
            end),
        },
        runtimeline =
        {
            TimeEvent(7 * FRAMES, function(inst)
                DoRunSounds(inst)
                DoFoleySounds(inst)
            end),
            TimeEvent(15 * FRAMES, function(inst)
                DoRunSounds(inst)
                DoFoleySounds(inst)
            end),
        },
    },
    {
        startrun = "run_pre",
        run = "run_loop",
        stoprun = "run_pst",
    },
    nil,
    nil,
    {
        startonenter = ResetFootsteps,
    }
)

return StateGraph("SGstariliad_boss_ashley_hologram", states, events, "idle", actionhandlers)
