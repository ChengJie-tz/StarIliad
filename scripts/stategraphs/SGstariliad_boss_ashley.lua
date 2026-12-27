require("stategraphs/commonstates")

local AshleyIceSkate = require("stariliad_ashley_iceskate")

local actionhandlers =
{
}

local events =
{
    CommonHandlers.OnLocomote(true, false),
    CommonHandlers.OnAttacked(1, nil, function()
        return false
    end),

    EventHandler("doattack", function(inst, data)
        if inst.components.health and not inst.components.health:IsDead() and
            (not inst.sg:HasStateTag("busy") or
                (inst.sg:HasStateTag("hit") and not inst.sg:HasStateTag("electrocute"))
            )
        then
            local target = data and data.target or inst.components.combat.target
            if not (target and target:IsValid()) then
                return
            end

            inst.sg:GoToState("attack_lumin", { target = target, remain_count = 2 })
        end
    end),

    CommonHandlers.OnKnockback(),

    EventHandler("minhealth", function(inst, data)
        if not inst.sg:HasStateTag("defeated") then
            inst.sg:GoToState("defeated")
        end
    end),
}

local function DoFoleySounds(inst)
    if inst.foleysound ~= nil then
        inst.SoundEmitter:PlaySound(inst.foleysound)
    end
end

-- SGwilson: the first four steps stay full volume, later steps drop to 0.6.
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

local function IsSkatingSurface(inst)
    return AshleyIceSkate.IsSkatingSurface(inst)
end

local function GetIdleAnim(inst)
    return IsSkatingSurface(inst) and "skate_ice_idle" or "idle_loop"
end

local function GetRunStartAnim(inst)
    return IsSkatingSurface(inst) and "skate_ice_pre" or "run_pre"
end

local function GetRunAnim(inst)
    return IsSkatingSurface(inst) and "skate_ice_loop" or "run_loop"
end

local function GetRunStopAnim(inst)
    return IsSkatingSurface(inst) and "skate_ice_pst" or "run_pst"
end

local function GetWalkStartAnim(inst)
    return IsSkatingSurface(inst) and "skate_ice_pre" or "idle_walk_pre"
end

local function GetWalkAnim(inst)
    return IsSkatingSurface(inst) and "skate_ice_loop" or "idle_walk"
end

local function GetWalkStopAnim(inst)
    return IsSkatingSurface(inst) and "skate_ice_pst" or "idle_walk_pst"
end

local function RefreshLocoAnim(inst, anim, loop)
    if not inst.AnimState:IsCurrentAnimation(anim) then
        inst.AnimState:PlayAnimation(anim, loop)
    end
end

local function UpdateRunAnim(inst)
    RefreshLocoAnim(inst, GetRunAnim(inst), true)
end

local function UpdateWalkAnim(inst)
    RefreshLocoAnim(inst, GetWalkAnim(inst), true)
end

local function DoSkateOrRunSounds(inst)
    if IsSkatingSurface(inst) then
        inst.SoundEmitter:PlaySound("dontstarve/wilson/ice_skate")
    else
        DoRunSounds(inst)
        DoFoleySounds(inst)
    end
end


local function ThrowKunai(inst, pos)
    inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/stariliad_lumin_kunai/throw")

    local proj = SpawnAt("stariliad_lumin_kunai_projectile", inst)
    proj.components.weapon:SetDamage(TUNING.STARILIAD_BOSS_ASHLEY_KUNAI_DAMAGE)
    proj.components.complexprojectile:Launch(pos, inst)
end

local function SpawnClone(inst)
    local clone = SpawnAt("blythe_clone", inst)
    clone.AnimState:SetBuild("stariliad_boss_ashley")

    clone.Transform:SetRotation(inst.Transform:GetRotation())

    return clone
end

local function SpawnCloneDodge(inst)
    local clone = SpawnClone(inst)

    clone.AnimState:SetPercent("blythe_speedrun_loop", 0.1)

    clone.AnimState:SetAddColour(100 / 255, 240 / 255, 230 / 255, 1)
    clone.AnimState:SetMultColour(1, 1, 1, 0)
    clone.AnimState:SetLightOverride(1)

    clone.acc = -12
    clone.speed = 6
    clone.Physics:SetMotorVel(clone.speed, 0, 0)
    clone.speed_task = clone:DoPeriodicTask(0, function()
        clone.speed = math.max(0, clone.speed + clone.acc * FRAMES)
        clone.Physics:SetMotorVel(clone.speed, 0, 0)

        if clone.speed <= 0 then
            clone.speed_task:Cancel()
            clone.speed_task = nil
        end
    end)

    clone:FadeIn(0.1)

    clone:DoTaskInTime(0.1 + FRAMES, function()
        clone:FadeOut(0.4)
    end)
end

local function OnDodgeStart(inst, pos)
    inst.components.locomotor:Stop()

    if pos then
        inst:ForceFacePoint(pos)
    end
    inst.Physics:SetMotorVelOverride(40, 0, 0)

    inst.components.health:SetInvincible(true)

    inst.AnimState:SetAddColour(50 / 255, 229 / 255, 232 / 255, 1)
    inst.AnimState:SetHaunted(true)

    SpawnAt("blythe_dodge_start_circle", inst)

    local fx1 = inst:SpawnChild("blythe_dodge_tail_blue")
    fx1:DoTaskInTime(0.15, fx1.Remove)

    SpawnCloneDodge(inst)
end

local function OnDodgeStop(inst)
    inst.Physics:ClearMotorVelOverride()
    inst.Physics:Stop()

    inst.AnimState:SetMultColour(1, 1, 1, 1)
    inst.AnimState:SetAddColour(0, 0, 0, 0)
    inst.AnimState:SetHaunted(false)

    inst.components.health:SetInvincible(false)
end

local function SpawnDroneAt(inst, pos)
    local drone = SpawnAt("stariliad_boss_ashley_drone", pos)
    drone.components.follower:SetLeader(inst)

    if inst.components.combat.target then
        drone.components.combat:SetTarget(inst.components.combat.target)
    end
end

local function SpawnCloneSwordDash(inst)
    local clone = SpawnClone(inst)

    clone.Transform:SetEightFaced()

    local percent = inst.AnimState:GetCurrentAnimationTime() / inst.AnimState:GetCurrentAnimationLength()
    clone.AnimState:SetPercent("multithrust", percent)

    clone.AnimState:Show("ARM_carry")
    clone.AnimState:Hide("ARM_normal")
    -- clone.AnimState:OverrideSymbol("swap_object", "swap_spear_wathgrithr", "swap_spear_wathgrithr")
    clone.AnimState:SetAddColour(1, 1, 0, 1)
    clone.AnimState:SetLightOverride(1)

    -- clone:FadeIn(0.1)

    -- clone:DoTaskInTime(0.1 + FRAMES, function()
    --     clone:FadeOut(0.4)
    -- end)


    clone:FadeOut(0.6)
end

local function DoDamageSwordDash(inst)
    local x, y, z = inst.Transform:GetWorldPosition()
    local ents = TheSim:FindEntities(x, y, z, 3, nil, { "INLIMBO", "stariliad_space_pirate" })
    for _, v in ipairs(ents) do
        if not inst.sg.statemem.victims[v] then
            local dist = math.sqrt(inst:GetDistanceSqToInst(v))
            local physics_radius_sum = inst:GetPhysicsRadius(0) + v:GetPhysicsRadius(0)

            -- Collide
            if physics_radius_sum > dist
                and v.Physics
                and v.Physics:IsActive()
                and v.Physics:GetCollisionGroup() == COLLISION.OBSTACLES
                and StarIliadBasic.CanPhysicsCollide(inst, v)
                and (inst.sg.statemem.start_pos - Vector3(x, y, z)):Length() > 3 then
                inst.SoundEmitter:PlaySound("dontstarve/creatures/lava_arena/trails/hide_pre")
                inst:PushEvent("knockback", { knocker = v, radius = 4 })

                if v.components.workable
                    and v.components.workable:CanBeWorked()
                    and v.components.workable.action ~= ACTIONS.NET then
                    v.components.workable:WorkedBy(inst, 4)
                end

                inst.sg.statemem.victims[v] = true
            elseif physics_radius_sum + 0.66 > dist
                and inst.components.combat:CanTarget(v)
                and not inst.components.combat:IsAlly(v) then
                inst.components.combat:SetDefaultDamage(0)
                inst.components.planardamage:AddBonus(inst, TUNING.STARILIAD_BOSS_ASHLEY_SWORD_DODGE_DAMAGE, "sword_dash")

                inst.components.combat:DoAttack(v, nil, nil, nil, nil, math.huge)
                v:PushEvent("knockback", { knocker = inst, radius = 4 })

                inst.components.combat:SetDefaultDamage(TUNING.UNARMED_DAMAGE)
                inst.components.planardamage:RemoveBonus(inst, "sword_dash")

                inst.components.health:DoDelta(TUNING.STARILIAD_BOSS_ASHLEY_SWORD_DODGE_HEAL)

                inst.sg.statemem.victims[v] = true
            end
        end
    end
end

local function LaunchIceProjectile(inst, pos)
    local proj = SpawnAt("stariliad_boss_ashley_ice_projectile", inst)
    proj:AddTag("stariliad_unparryable")
    proj.components.weapon:SetDamage(TUNING.STARILIAD_BOSS_ASHLEY_THROW_ICE_DAMAGE)
    proj.components.complexprojectile:Launch(pos, inst)
end

local function SpawnHologramAt(inst, pos)
    local hologram = SpawnAt("stariliad_boss_ashley_hologram", pos)
    hologram.components.follower:SetLeader(inst)

    if inst.components.combat.target then
        hologram.components.combat:SetTarget(inst.components.combat.target)
    end

    hologram.components.combat:RestartCooldown()

    hologram:StartHologramGlitch(GetRandomMinMax(0.1, 0.3), GetRandomMinMax(0.8, 1.2))

    return hologram
end

--------------------------------------------------------------------------------------------------------------------
-- Knock back
local function ApplyKnockbackMotor(inst, data, speedscale)
    if data == nil or data.radius == nil or data.knocker == nil or not data.knocker:IsValid() then
        return
    end

    local x, y, z = data.knocker.Transform:GetWorldPosition()
    local distsq = inst:GetDistanceSqToPoint(x, y, z)
    local rangesq = data.radius * data.radius
    local rot = inst.Transform:GetRotation()
    local rot1 = distsq > 0 and inst:GetAngleToPoint(x, y, z) or data.knocker.Transform:GetRotation() + 180
    local drot = math.abs(rot - rot1)
    while drot > 180 do
        drot = math.abs(drot - 360)
    end

    -- k 在 -1 到 -0.7 之间，负的 motor vel 就是往回滑
    local k = distsq < rangesq and .3 * distsq / rangesq - 1 or -.7
    inst.sg.statemem.speed = (data.strengthmult or 1) * speedscale * k
    inst.sg.statemem.dspeed = 0
    if drot > 90 then
        inst.sg.statemem.reverse = true
        inst.Transform:SetRotation(rot1 + 180)
        inst.Physics:SetMotorVel(-inst.sg.statemem.speed, 0, 0)
    else
        inst.Transform:SetRotation(rot1)
        inst.Physics:SetMotorVel(inst.sg.statemem.speed, 0, 0)
    end
end

local function UpdateKnockbackMotor(inst)
    if inst.sg.statemem.speed == nil then
        return
    end

    inst.sg.statemem.speed = inst.sg.statemem.speed + inst.sg.statemem.dspeed
    if inst.sg.statemem.speed < 0 then
        inst.sg.statemem.dspeed = inst.sg.statemem.dspeed + .075
        inst.Physics:SetMotorVel(
            inst.sg.statemem.reverse and -inst.sg.statemem.speed or inst.sg.statemem.speed,
            0, 0)
    else
        inst.sg.statemem.speed = nil
        inst.sg.statemem.dspeed = nil
        inst.Physics:Stop()
    end
end

local function RememberKnockbackSafePos(inst, data)
    local x, y, z = inst.Transform:GetWorldPosition()
    inst.sg.statemem.ispassableatpt = GetActionPassableTestFnAt(x, y, z)
    if inst.sg.statemem.ispassableatpt(x, y, z, true) then
        inst.sg.statemem.safepos = Vector3(x, y, z)
    elseif data ~= nil and data.knocker ~= nil and data.knocker:IsValid() and data.knocker:IsOnPassablePoint(true) then
        local x1, _, z1 = data.knocker.Transform:GetWorldPosition()
        local radius = data.knocker:GetPhysicsRadius(0) - inst:GetPhysicsRadius(0)
        if radius > 0 then
            local dx, dz = x - x1, z - z1
            local distsq = dx * dx + dz * dz
            if distsq > 0 then
                local dist = radius / math.sqrt(distsq)
                local nx, nz = x1 + dx * dist, z1 + dz * dist
                if inst.sg.statemem.ispassableatpt(nx, 0, nz, true) then
                    x1, z1 = nx, nz
                end
            end
        end
        inst.sg.statemem.safepos = Vector3(x1, 0, z1)
    end
end

local function UpdateKnockbackSafePos(inst)
    local safepos = inst.sg.statemem.safepos
    if safepos == nil then
        return
    end

    local x, y, z = inst.Transform:GetWorldPosition()
    if inst.sg.statemem.ispassableatpt(x, y, z, true) then
        safepos.x, safepos.y, safepos.z = x, y, z
    elseif inst.sg.statemem.landed then
        local mass = inst.Physics:GetMass()
        if mass > 0 then
            inst.sg.statemem.restoremass = mass
            inst.Physics:SetMass(99999)
        end
        inst.Physics:Teleport(safepos.x, 0, safepos.z)
        inst.sg.statemem.safepos = nil
    end
end

local function ClearKnockbackPhysics(inst)
    if inst.sg.statemem.restoremass ~= nil then
        inst.Physics:SetMass(inst.sg.statemem.restoremass)
    end
    if inst.sg.statemem.speed ~= nil then
        inst.Physics:Stop()
    end
end



local states =
{
    -- c_spawn("stariliad_boss_ashley").sg:GoToState("intro_1", {target = ThePlayer})
    State {
        name = "intro_1",
        tags = { "busy", "intro", "nododge" },

        onenter = function(inst, data)
            inst.components.locomotor:Stop()

            inst:ShowSwapSymbol_Kunai()

            inst.AnimState:PlayAnimation("jumpout")
            inst.AnimState:SetTime(4 * FRAMES)

            if data and data.target and data.target:IsValid() then
                inst:ForceFacePoint(data.target:GetPosition())
                inst.sg.statemem.target = data.target
            end

            local fx = SpawnAt("collapse_small", inst)
            fx:SetMaterial("wood")

            -- local offset = Vector3FromTheta(math.random() * PI2)
            -- offset.y = 3
            -- local bush_hat = SpawnAt("bushhat", inst, nil, offset * (inst:GetPhysicsRadius(0) + 0.1))
            -- local vel = offset * GetRandomMinMax(4, 5)
            -- vel.y = GetRandomMinMax(9, 12)
            -- bush_hat.Physics:SetVel(vel:Get())

            local offset = Vector3FromTheta(math.random() * PI2)
            local offset_y = 2.5
            local radius = inst:GetPhysicsRadius(0) + 0.1
            local speed = GetRandomMinMax(4, 5)
            local y_speed = GetRandomMinMax(9, 12)

            local bush_hat = SpawnAt("bushhat", inst, nil, { offset.x * radius, offset_y, offset.z * radius })

            bush_hat.Physics:SetVel(offset.x * speed, y_speed, offset.z * speed)

            inst.SoundEmitter:PlaySound("dontstarve/movement/foley/hidebush")
        end,

        onupdate = function(inst)
            local target = inst.sg.statemem.target
            if target and target:IsValid() then
                inst:ForceFacePoint(target:GetPosition())
            end
        end,

        events =
        {
            EventHandler("animqueueover", function(inst)
                inst.sg:GoToState("intro_2", { target = inst.sg.statemem.target })
            end),
        },

    },

    State {
        name = "intro_2",
        tags = { "busy", "intro", "nododge" },

        onenter = function(inst, data)
            inst.components.locomotor:Stop()

            inst:ShowSwapSymbol_Kunai()

            inst.AnimState:PlayAnimation("emote_laugh")

            if data and data.target and data.target:IsValid() then
                inst:ForceFacePoint(data.target:GetPosition())
                inst.sg.statemem.target = data.target
            end

            inst.SoundEmitter:PlaySound("dontstarve/characters/wendy/emote")
        end,

        onupdate = function(inst)
            local target = inst.sg.statemem.target
            if target and target:IsValid() then
                inst:ForceFacePoint(target:GetPosition())
            end
        end,

        events =
        {
            EventHandler("animqueueover", function(inst)
                if inst.AnimState:AnimDone() then
                    inst.sg:GoToState("idle", true)
                end
            end),
        },

        onexit = function(inst)
            local target = inst.sg.statemem.target
            if target and target:IsValid() then
                inst.components.combat:SuggestTarget(target)
            end
        end,
    },

    State {
        name = "attack_lumin",
        tags = { "attack", "busy" },

        onenter = function(inst, data)
            inst.components.combat:StartAttack()
            inst.Physics:Stop()

            inst:ShowSwapSymbol_Kunai()

            inst.AnimState:PlayAnimation("atk_pre")
            inst.AnimState:PushAnimation("atk", false)

            inst.SoundEmitter:PlaySound("dontstarve/wilson/attack_weapon")

            inst.sg.statemem.target = data and data.target or inst.components.combat.target
            inst.sg.statemem.remain_count = data and data.remain_count

            inst.sg:SetTimeout(13 * FRAMES)
        end,

        ontimeout = function(inst)
            inst.sg:RemoveStateTag("attack")
            inst.sg:RemoveStateTag("busy")
            inst.sg:AddStateTag("idle")
        end,

        timeline =
        {
            TimeEvent(8 * FRAMES, function(inst)
                local target = inst.sg.statemem.target
                if target then
                    local pos = target:GetPosition()
                    local mypos = inst:GetPosition()
                    local towards = pos - mypos
                    local new_towards = StarIliadMath.RotateVector3(towards, Vector3(0, 1, 0), GetRandomMinMax(-5, 5))
                    ThrowKunai(inst, mypos + new_towards)
                end
            end),

            TimeEvent(9 * FRAMES, function(inst)
                if inst.sg.statemem.remain_count and inst.sg.statemem.remain_count > 0 then
                    local target = inst.sg.statemem.target

                    if target then
                        inst.sg:GoToState("attack_lumin", {
                            target = target,
                            remain_count = inst.sg.statemem.remain_count - 1,
                        })
                    end
                end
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
        name = "dodge",
        tags = { "busy", "nointerrupt", "noattack", "iframeskeepaggro" },

        onenter = function(inst, data)
            inst:StopBrain()

            inst.AnimState:Hide("ARM_carry")
            inst.AnimState:Show("ARM_normal")
            inst.AnimState:PlayAnimation("blythe_speedrun_pre")
            inst.AnimState:PushAnimation("blythe_speedrun_loop", true)

            OnDodgeStart(inst, data.pos)

            inst.sg:SetTimeout(0.2)

            inst.sg.statemem.tick_pos = inst:GetPosition()
        end,

        onupdate = function(inst)
            inst.Physics:SetMotorVel(40, 0, 0)

            -- local pos = inst:GetPosition()
            -- if (pos - inst.sg.statemem.tick_pos):Length() > 2 then
            --     local face_vec = StarIliadBasic.GetFaceVector(inst)
            --     local proj = SpawnAt("stariliad_hulk_bomb_projectile", inst)
            --     proj.components.complexprojectile:Launch(pos - face_vec * 2, inst)
            --     proj:ListenForEvent("bomb_landed", function(proj, data)
            --         if data.bomb then
            --             data.bomb:SetDelayActive(5)
            --         end
            --     end)

            --     inst.sg.statemem.tick_pos = pos
            -- end
        end,

        timeline = {

        },

        ontimeout = function(inst)
            inst.AnimState:PlayAnimation(IsSkatingSurface(inst) and "skate_ice_pst" or "run_pst")
            inst.sg:GoToState("idle", true)
        end,

        onexit = function(inst)
            OnDodgeStop(inst)

            inst.AnimState:Show("ARM_carry")
            inst.AnimState:Hide("ARM_normal")

            inst:RestartBrain()
        end
    },

    State {
        name = "deploy_drones",
        tags = { "doing", "busy", },

        onenter = function(inst)
            inst.components.locomotor:Stop()

            inst.AnimState:PlayAnimation("pickup")
            inst.AnimState:PushAnimation("pickup_pst", false)
        end,

        timeline =
        {
            TimeEvent(6 * FRAMES, function(inst)
                for i = 1, 2 - inst:GetNumDrones() do
                    local offset = FindWalkableOffset(inst:GetPosition(), math.random() * 360, 4, 10, nil, false, nil,
                        true, false)
                    if offset then
                        SpawnDroneAt(inst, inst:GetPosition() + offset)
                    end
                end

                inst.SoundEmitter:PlaySound("dontstarve/common/place_structure_stone")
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

    -- c_findnext("stariliad_boss_ashley").sg:GoToState("sword_dash_yell", {target = ThePlayer})
    State {
        name = "sword_dash_yell",
        tags = { "attack", "busy", "nododge" },

        onenter = function(inst, data)
            inst.components.locomotor:Stop()

            inst:ShowSwapSymbol_SwordGreen()
            inst.AnimState:PlayAnimation("multithrust_yell")

            SpawnAt("stariliad_unparryable_tip", inst):AlignToTarget(inst, "swap_object", Vector3(0, -180, 0.1))

            inst:ForceFacePoint(data.target:GetPosition())

            inst.sg.statemem.target = data.target

            inst.sg:SetTimeout(20 * FRAMES)
        end,

        onupdate = function(inst)
            local target = inst.sg.statemem.target
            if target and target:IsValid() then
                inst:ForceFacePoint(target:GetPosition())
            end
        end,

        ontimeout = function(inst)
            inst.sg:GoToState("sword_dash")
        end,

        onexit = function(inst)
            inst:ShowSwapSymbol_Kunai()
        end,
    },

    State {
        name = "sword_dash",
        tags = { "attack", "busy", "nododge", "stariliad_unparryable" },

        onenter = function(inst)
            inst:StopBrain()

            inst.components.locomotor:Stop()

            inst.Transform:SetEightFaced()

            inst:ShowSwapSymbol_SwordGreen()
            inst.AnimState:PlayAnimation("multithrust")

            inst.sg.statemem.victims = {}
            inst.sg.statemem.start_pos = inst:GetPosition()

            inst._dash_shadow_enable:set(true)
        end,

        onupdate = function(inst)
            if inst.sg.statemem.dashing then
                inst.Physics:SetMotorVel(50, 0, 0)

                -- local cur_pos = inst:GetPosition()
                -- if inst.sg.statemem.last_pos == nil or (cur_pos - inst.sg.statemem.last_pos):Length() > 1 then
                --     SpawnCloneSwordDash(inst)
                --     inst.sg.statemem.last_pos = cur_pos
                -- end

                DoDamageSwordDash(inst)
            else
                inst.Physics:Stop()
            end
        end,

        timeline =
        {
            TimeEvent(10 * FRAMES, function(inst)
                inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/stariliad_boss_ashley/dash_sword2")
                inst.AnimState:SetAddColour(1, 1, 0, 1)
                inst.sg.statemem.dashing = true
                inst.sg.statemem.tail = inst:SpawnChild("stariliad_boss_ashley_dash_tail")
            end),

            TimeEvent(17 * FRAMES, function(inst)
                inst.sg.statemem.dashing = false
                inst.AnimState:SetAddColour(0, 0, 0, 0)
                inst.Physics:Stop()

                if inst.sg.statemem.tail and inst.sg.statemem.tail:IsValid() then
                    inst.sg.statemem.tail:Remove()
                end
                inst.sg.statemem.tail = nil
            end),
        },

        events =
        {
            EventHandler("animover", function(inst)
                inst.sg:GoToState("idle", true)
            end),
        },

        onexit = function(inst)
            inst._dash_shadow_enable:set(false)

            inst.Transform:SetFourFaced()
            inst.AnimState:SetAddColour(0, 0, 0, 0)

            inst:ShowSwapSymbol_Kunai()

            if inst.sg.statemem.tail and inst.sg.statemem.tail:IsValid() then
                inst.sg.statemem.tail:Remove()
            end

            inst:RestartBrain()
        end,
    },

    -- c_findnext("stariliad_boss_ashley").sg:GoToState("throw_ice_pre", { target = ThePlayer })
    State {
        name = "throw_ice_pre",
        tags = { "attack", "busy", "nododge" },

        onenter = function(inst, data)
            inst.components.locomotor:Stop()

            inst:ShowSwapSymbol_SwordBlue()
            inst.AnimState:PlayAnimation("lunge_pre")
            inst.AnimState:PushAnimation("lunge_lag", true)

            SpawnAt("stariliad_unparryable_tip", inst):AlignToTarget(inst, "swap_object", Vector3(0, 0, 0.1))

            inst:ForceFacePoint(data.target:GetPosition())

            inst.sg.statemem.target = data.target

            inst.sg:SetTimeout(20 * FRAMES)
        end,

        onupdate = function(inst)
            local target = inst.sg.statemem.target
            if target and target:IsValid() and inst.sg:GetTimeInState() < 10 * FRAMES then
                inst:ForceFacePoint(target:GetPosition())
            end
        end,

        ontimeout = function(inst)
            inst.sg:GoToState("throw_ice")
        end,

        timeline = {
            TimeEvent(4 * FRAMES, function(inst)
                inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/stariliad_boss_ashley/hook_pre")
            end),
        },

        onexit = function(inst)
            inst:ShowSwapSymbol_Kunai()
        end,
    },

    State {
        name = "throw_ice",
        tags = { "attack", "busy", "nododge" },

        onenter = function(inst)
            inst.components.locomotor:Stop()

            inst:ShowSwapSymbol_SwordBlue()
            inst.AnimState:PlayAnimation("lunge_pst")

            -- inst.SoundEmitter:PlaySound("dontstarve/wilson/attack_icestaff")
            -- inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/stariliad_boss_ashley/hook")
            inst.SoundEmitter:PlaySound("dontstarve/common/freezecreature")

            LaunchIceProjectile(inst, inst:GetPosition() + StarIliadBasic.GetFaceVector(inst))
        end,

        timeline =
        {

        },

        events =
        {
            EventHandler("animover", function(inst)
                inst.sg:GoToState("idle", true)
            end),
        },

        onexit = function(inst)
            inst:ShowSwapSymbol_Kunai()
        end,
    },

    State {
        name = "spawn_hologram",
        tags = { "doing", "busy", },

        onenter = function(inst)
            inst.components.locomotor:Stop()

            inst.AnimState:PlayAnimation("pickup")
            inst.AnimState:PushAnimation("pickup_pst", false)
        end,

        timeline =
        {
            TimeEvent(6 * FRAMES, function(inst)
                for i = 1, 4 - inst:GetNumHolograms() do
                    local offset = FindWalkableOffset(inst:GetPosition(), math.random() * 360, 0.5, 10, nil, false, nil,
                        true, false)
                    if offset then
                        SpawnHologramAt(inst, inst:GetPosition() + offset)
                    end
                end

                inst.SoundEmitter:PlaySound("dontstarve/common/place_structure_stone")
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
        name = "hit",
        tags = { "busy" },

        onenter = function(inst, frozen)
            inst.components.locomotor:Stop()
            inst:ClearBufferedAction()

            inst.AnimState:PlayAnimation("hit")

            inst.SoundEmitter:PlaySound("dontstarve/wilson/hit")

            if frozen == "noimpactsound" then
                frozen = nil
            else
                inst.SoundEmitter:PlaySound("dontstarve/wilson/hit")
            end
            inst.SoundEmitter:PlaySound("dontstarve/characters/wendy/hurt")

            local stun_frames = math.min(inst.AnimState:GetCurrentAnimationNumFrames(), frozen and 10 or 6)
            inst.sg:SetTimeout(stun_frames * FRAMES)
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
        name = "knockback",
        tags = { "knockback", "busy", "nointerrupt", "nododge", "jumping" },

        onenter = function(inst, data)
            inst:StopBrain()
            inst.components.locomotor:Stop()
            inst:ClearBufferedAction()

            -- 威尔逊：空中起手 bucked，已经倒地 knockback_low，否则 knockback_high
            inst.AnimState:PlayAnimation(
                (data and data.starthigh and "bucked") or
                (inst.sg.lasttags and inst.sg.lasttags["lyingdown"] and "knockback_low") or
                "knockback_high"
            )

            ApplyKnockbackMotor(inst, data, 12)
            RememberKnockbackSafePos(inst, data)
        end,

        onupdate = function(inst)
            UpdateKnockbackMotor(inst)
            UpdateKnockbackSafePos(inst)
        end,

        timeline =
        {
            TimeEvent(8 * FRAMES, function(inst)
                inst.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
            end),
            TimeEvent(10 * FRAMES, function(inst)
                inst.sg.statemem.landed = true
                inst.sg:RemoveStateTag("nointerrupt")
                inst.sg:RemoveStateTag("jumping")
                inst.sg:AddStateTag("lyingdown")
            end),
        },

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:AnimDone() then
                    inst.sg:GoToState("knockback_pst")
                end
            end),
        },

        onexit = function(inst)
            ClearKnockbackPhysics(inst)
            inst:RestartBrain()
        end,
    },

    State {
        name = "knockback_pst",
        tags = { "knockback", "busy", "nododge", "lyingdown" },

        onenter = function(inst)
            inst:StopBrain()
            inst.AnimState:PlayAnimation("buck_pst")
        end,

        timeline =
        {
            TimeEvent(13 * FRAMES, function(inst)
                inst.sg:RemoveStateTag("lyingdown")
            end),
            TimeEvent(27 * FRAMES, function(inst)
                inst.sg:RemoveStateTag("knockback")
                inst.sg:RemoveStateTag("busy")
                inst.sg:RemoveStateTag("nododge")
            end),
        },

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:AnimDone() then
                    inst.sg:GoToState("idle")
                end
            end),
        },

        onexit = function(inst)
            inst:RestartBrain()
        end,
    },

    State {
        name = "knockbacklanded",
        tags = { "knockback", "busy", "nointerrupt", "nododge", "jumping" },

        onenter = function(inst, data)
            inst:StopBrain()
            inst.components.locomotor:Stop()
            inst:ClearBufferedAction()

            inst.AnimState:PlayAnimation("hit_spike_heavy")

            ApplyKnockbackMotor(inst, data, 8)
            RememberKnockbackSafePos(inst, data)

            inst.sg:SetTimeout(11 * FRAMES)
        end,

        onupdate = function(inst)
            UpdateKnockbackMotor(inst)
            UpdateKnockbackSafePos(inst)
        end,

        timeline =
        {
            TimeEvent(9 * FRAMES, function(inst)
                inst.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
            end),
            TimeEvent(10 * FRAMES, function(inst)
                inst.sg.statemem.landed = true
                inst.sg:RemoveStateTag("nointerrupt")
                inst.sg:RemoveStateTag("jumping")
            end),
        },

        ontimeout = function(inst)
            inst.sg:GoToState("idle", true)
        end,

        onexit = function(inst)
            ClearKnockbackPhysics(inst)
            inst:RestartBrain()
        end,
    },

    State {
        name = "defeated",
        tags = { "busy", "defeated" },

        onenter = function(inst)
            inst:AddTag("notarget")

            inst:StopBrain()
            inst.components.combat:DropTarget()
            inst.components.locomotor:Stop()
            inst:SetMusicLevel(1)

            local lastattacker = inst.components.combat.lastattacker
            if lastattacker then
                inst:ForceFacePoint(lastattacker:GetPosition())
            end

            inst.AnimState:PlayAnimation("knockback_high")

            inst.persists = false

            if inst.components.lootdropper then
                inst.components.lootdropper:DropLoot()
            end

            inst:SpawnChild("stariliad_normal_explode_particle")

            inst.Physics:SetMotorVel(-16, 0, 0)

            ShakeAllCameras(CAMERASHAKE.FULL, .35, .02, 0.5, inst, 40)

            StarIliadBasic.ReportBossDefeated(inst.prefab)

            inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/common/boss_explode_clean")
        end,

        timeline = {
            TimeEvent(8 * FRAMES, function(inst)
                inst.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
                inst.Physics:Stop()
            end),

            TimeEvent(33 * FRAMES, function(inst)
                inst.AnimState:PlayAnimation("wakeup")
                inst.AnimState:SetTime(10 * FRAMES)
            end),
        },

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:IsCurrentAnimation("wakeup") then
                    inst.sg:GoToState("talk_before_escape")
                end
            end),
        },

        onexit = function(inst)
            inst.Physics:Stop()
        end,
    },

    State {
        name = "talk_before_escape",
        tags = { "busy", "talking", "defeated" },

        onenter = function(inst)
            local lastattacker = inst.components.combat.lastattacker

            if lastattacker then
                inst:ForceFacePoint(lastattacker:GetPosition())
            end

            inst.AnimState:PlayAnimation("idle_hot_pre")
            inst.AnimState:PushAnimation("idle_hot_loop", true)

            -- inst.components.npc_talker:Say(
            --     STRINGS.GALE_CHATTYNODES.GALEBOSS_KATASH.ESCAPE,
            --     true
            -- )

            inst.sg.statemem.face_attacker = true
            inst.sg.statemem.lastattacker = lastattacker

            inst.sg:SetTimeout(3)
        end,

        onupdate = function(inst)
            if inst.sg.statemem.face_attacker and inst.sg.statemem.lastattacker and inst.sg.statemem.lastattacker:IsValid() then
                inst:ForceFacePoint(inst.sg.statemem.lastattacker:GetPosition())
            end
        end,

        ontimeout = function(inst)
            inst.sg.statemem.face_attacker = false
            -- inst.sg:GoToState("escape")
            inst.AnimState:PlayAnimation("idle_hot_pst")
        end,

        -- timeline = {
        --     TimeEvent(2.5, function(inst)
        --         if inst.components.npc_talker:haslines() then
        --             inst.components.npc_talker:donextline()
        --             inst.SoundEmitter:PlaySound(inst.sounds.talk)
        --         end
        --     end),

        --     TimeEvent(5, function(inst)
        --         if inst.components.npc_talker:haslines() then
        --             inst.components.npc_talker:donextline()
        --             inst.SoundEmitter:PlaySound(inst.sounds.talk)
        --         end
        --     end),

        --     TimeEvent(7.5, function(inst)
        --         if inst.components.npc_talker:haslines() then
        --             inst.components.npc_talker:donextline()
        --             inst.SoundEmitter:PlaySound(inst.sounds.talk)
        --         end
        --     end),
        -- },

        events =
        {
            EventHandler("animover", function(inst)
                if inst.AnimState:IsCurrentAnimation("idle_hot_pst") and inst.AnimState:AnimDone() then
                    inst.sg:GoToState("escape")
                end
            end),
        },

        -- onexit = function(inst)
        --     inst.components.npc_talker:resetqueue()
        -- end,
    },

    State {
        name = "escape",
        tags = { "busy", "defeated" },

        onenter = function(inst)
            inst.AnimState:PlayAnimation("superjump_pre")
            inst.AnimState:PushAnimation("superjump_lag", false)
        end,

        timeline = {
            TimeEvent(8 * FRAMES, function(inst)
                inst.sg.statemem.should_hide = true

                inst.AnimState:PlayAnimation("superjump")
                -- inst.SoundEmitter:PlaySound(inst.sounds.superjump)
                -- inst.SoundEmitter:PlaySound(inst.sounds.laugh_echo)
                inst.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
                inst.SoundEmitter:PlaySound("dontstarve/common/deathpoof")

                inst.DynamicShadow:Enable(false)
            end),

            -- TimeEvent(66 * FRAMES, function(inst)
            --     inst:SetMusicLevel(4)
            -- end),

            TimeEvent(120 * FRAMES, function(inst)
                inst:Remove()
            end),
        },

        events =
        {
            EventHandler("animqueueover", function(inst)
                if inst.AnimState:AnimDone() and inst.sg.statemem.should_hide then
                    inst:Hide()
                end
            end),
        },

        onexit = function(inst)
            inst:Remove()
        end,

    },

}

CommonStates.AddIdle(states, "funny_idle", GetIdleAnim)

CommonStates.AddSimpleState(states, "funny_idle", "idle_inaction", { "idle", "canrotate" })

-- idle_walk is Wilson's groggy walk. Steps land on frames 1 and 12.
CommonStates.AddWalkStates(states,
    {
        walktimeline =
        {
            TimeEvent(1 * FRAMES, function(inst)
                DoSkateOrRunSounds(inst)
            end),
            TimeEvent(12 * FRAMES, function(inst)
                DoSkateOrRunSounds(inst)
            end),
        },
    },
    {
        startwalk = GetWalkStartAnim,
        walk = GetWalkAnim,
        stopwalk = GetWalkStopAnim,
    },
    nil,
    nil,
    {
        startonenter = ResetFootsteps,
        startonupdate = function(inst)
            RefreshLocoAnim(inst, GetWalkStartAnim(inst), false)
        end,
        walkonupdate = UpdateWalkAnim,
    }
)

-- Normal run: one step on frame 4 of run_pre, then frames 7 and 15 of run_loop.
CommonStates.AddRunStates(states,
    {
        starttimeline =
        {
            TimeEvent(4 * FRAMES, function(inst)
                if IsSkatingSurface(inst) then
                    inst.SoundEmitter:PlaySound("dontstarve/wilson/ice_skate")
                else
                    PlayFootstep(inst)
                    DoFoleySounds(inst)
                end
            end),
        },
        runtimeline =
        {
            TimeEvent(7 * FRAMES, function(inst)
                DoSkateOrRunSounds(inst)
            end),
            TimeEvent(15 * FRAMES, function(inst)
                DoSkateOrRunSounds(inst)
            end),
        },
    },
    {
        startrun = GetRunStartAnim,
        run = GetRunAnim,
        stoprun = GetRunStopAnim,
    },
    nil,
    nil,
    {
        startonenter = ResetFootsteps,
        startonupdate = function(inst)
            RefreshLocoAnim(inst, GetRunStartAnim(inst), false)
        end,
        runonupdate = UpdateRunAnim,
    }
)



return StateGraph("SGstariliad_boss_ashley", states, events, "idle", actionhandlers)
