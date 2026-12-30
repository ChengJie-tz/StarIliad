local easing = require("easing")

local assets = {
    Asset("ANIM", "anim/stariliad_unparryable_tip.zip"),
}

local ANIM1_MAX_TIME = 1.0

local ANIM1_COLOUR_ENVELOPE = {
    { 0,    { 1, 1, 1, 0 } },
    { 0.15, { 1, 1, 1, 1 } },
    { 0.5,  { 1, 1, 1, 1 } },
    { 1,    { 1, 1, 1, 0 } },
}

local ANIM1_SCALE_ENVELOPE = {
    { 0,    { 0.2, 0.2, 0.2 } },
    { 0.15, { 0.5, 0.5, 0.5 } },
    { 0.5,  { 0.5, 0.5, 0.5 } },
    { 1,    { 0.4, 0.4, 0.4 } },
}

local ANIM2_MAX_TIME = 1.3

local ANIM2_COLOUR_ENVELOPE = {
    { 0,    { 1, 1, 1, 0 } },
    { 0.15, { 1, 1, 1, 1 } },
    { 0.3,  { 1, 1, 1, 1 } },
    { 0.7,  { 1, 1, 1, 0 } },
    { 1,    { 1, 1, 1, 0 } },
}

local ANIM2_SCALE_ENVELOPE = {
    { 0,    { 0.12, 0.12, 0.12 } },
    { 0.15, { 0.31, 0.31, 0.31 } },
    { 0.25, { 0.5, 0.5, 0.5 } },
    { 1,    { 0.6, 0.6, 0.6 } },
}

local function OnUpdateWrapper(max_t, colour_envelope, scale_envelope)
    local function fn(inst)
        local t = (GetTime() - inst._start_time) / max_t
        if t > 1 or t < 0 then
            inst:Remove()
            return
        end

        if not inst.entity:IsVisible() then
            inst:Show()
        end

        while inst._head_color < #colour_envelope do
            local c1 = colour_envelope[inst._head_color]
            local c2 = colour_envelope[inst._head_color + 1]

            if t >= c1[1] and t <= c2[1] then
                local factor = (t - c1[1]) / (c2[1] - c1[1])
                local r = easing.linear(factor, c1[2][1], c2[2][1] - c1[2][1], 1)
                local g = easing.linear(factor, c1[2][2], c2[2][2] - c1[2][2], 1)
                local b = easing.linear(factor, c1[2][3], c2[2][3] - c1[2][3], 1)
                local a = easing.linear(factor, c1[2][4], c2[2][4] - c1[2][4], 1)
                inst.AnimState:SetMultColour(r, g, b, a)
                break
            end

            if t > c2[1] then
                inst._head_color = inst._head_color + 1
            end
        end

        while inst._head_scale < #scale_envelope do
            local s1 = scale_envelope[inst._head_scale]
            local s2 = scale_envelope[inst._head_scale + 1]

            if t >= s1[1] and t < s2[1] then
                local factor = (t - s1[1]) / (s2[1] - s1[1])
                local sx = easing.linear(factor, s1[2][1], s2[2][1] - s1[2][1], 1)
                local sy = easing.linear(factor, s1[2][2], s2[2][2] - s1[2][2], 1)
                local sz = easing.linear(factor, s1[2][3], s2[2][3] - s1[2][3], 1)
                inst.Transform:SetScale(sx, sy, sz)
                break
            end

            if t >= s2[1] then
                inst._head_scale = inst._head_scale + 1
            end
        end
    end

    return fn
end

local function OnUpdateFadeInWrapper(max_t)
    local function fn(inst)
        local t = GetTime() - inst._start_time
        local alpha = easing.linear(t, 0, 1, max_t)
        inst.AnimState:SetMultColour(1, 1, 1, math.clamp(alpha, 0, 1))
    end

    return fn
end

local function OnUpdateInner(inst)
    -- local speed = 1
    -- local r, g, b, a = inst.AnimState:GetMultColour()

    -- local new_a = math.max(0, a - FRAMES * speed)

    -- inst.AnimState:SetMultColour(r, g, b, new_a)

    -- if new_a <= 0 then
    --     inst:Remove()
    -- end

    local t = GetTime() - inst._start_time
end

local function OnUpdateOuter(inst)
    local t = GetTime() - inst._start_time
    local max_t = 0.67
    local reached = false

    if t >= max_t then
        t = max_t
        reached = true
    end

    local easing_fn = easing.outCubic

    local alpha = easing_fn(t, 1, -1, max_t)
    local scale = easing_fn(t, 1, 0.5, max_t)

    inst.Transform:SetScale(scale, scale, scale)
    inst.AnimState:SetMultColour(1, 1, 1, alpha)

    if reached then
        inst:Remove()
    end


    -- local t = GetTime() - inst._start_time

    -- local max_t_scale = 0.67
    -- local scale = easing.inCubic(math.min(t, max_t_scale), 1, 0.5, max_t_scale)
    -- inst.Transform:SetScale(scale, scale, scale)

    -- local t2 = t - 0.1
    -- if t2 >= 0 then
    --     local max_t_alpha = 1
    --     local alpha = easing.linear(math.min(t2, max_t_alpha), 1, -1, max_t_alpha)
    --     inst.AnimState:SetMultColour(1, 1, 1, alpha)

    --     if alpha <= 0 then
    --         inst:Remove()
    --     end
    -- end
end


local function CreateAnim()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddFollower()

    inst.AnimState:SetBank("stariliad_unparryable_tip")
    inst.AnimState:SetBuild("stariliad_unparryable_tip")
    inst.AnimState:PlayAnimation("idle", true)

    inst.AnimState:SetLightOverride(1)
    inst.AnimState:SetDeltaTimeMultiplier(10)
    -- inst.AnimState:SetHaunted(true)

    -- inst.init_scale = 0.5
    -- local s = 0.5
    -- inst.AnimState:SetScale(s, s, s)


    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    -- inst:AddComponent("updatelooper")

    inst:AddComponent("stariliad_colour_scale_envelope")

    --[[Non-networked entity]]
    inst.entity:SetCanSleep(false)
    inst.persists = false

    inst._start_time = GetTime()
    inst._head_color = 1
    inst._head_scale = 1


    inst:ListenForEvent("stariliad_colour_scale_envelope_update_all_stop", function()
        inst:Remove()
    end)

    -- inst:Hide()

    return inst
end

local function OnAligned(inst)
    local target = inst._target:value()
    if not target then
        return
    end

    local symbol = inst._symbol:value()
    local offset_x = inst._offset_x:value()
    local offset_y = inst._offset_y:value()
    local offset_z = inst._offset_z:value()

    -- local fade_t1 = 0.2
    -- local fade_t2 = 0.2

    -- local fadein_fn1 = OnUpdateFadeInWrapper(fade_t1)
    -- local fadein_fn2 = OnUpdateFadeInWrapper(fade_t2)

    inst._anim1 = CreateAnim()
    inst._anim1.AnimState:HideSymbol("outer")
    target:AddChild(inst._anim1)
    inst._anim1.Follower:FollowSymbol(target.GUID, symbol, offset_x, offset_y, offset_z)
    inst._anim1.components.stariliad_colour_scale_envelope:DefineMultColourEnvelope("multcolour", ANIM1_COLOUR_ENVELOPE,
        ANIM1_MAX_TIME)
    inst._anim1.components.stariliad_colour_scale_envelope:DefineScaleEnvelope("scale", ANIM1_SCALE_ENVELOPE,
        ANIM1_MAX_TIME)
    inst._anim1.components.stariliad_colour_scale_envelope:StartUpdating()



    -- inst._anim1.components.updatelooper:AddOnUpdateFn(OnUpdateWrapper(ANIM1_MAX_TIME, ANIM1_COLOUR_ENVELOPE,
    --     ANIM1_SCALE_ENVELOPE))
    -- inst._anim1:DoTaskInTime(fade_t1, function()
    --     inst._anim1.components.updatelooper:RemoveOnUpdateFn(fadein_fn1)
    -- end)
    -- inst._anim1:DoTaskInTime(0.8, function()
    --     inst._anim1.components.updatelooper:AddOnUpdateFn(OnUpdateInner)
    -- end)

    inst._anim2 = CreateAnim()
    inst._anim2.AnimState:HideSymbol("inner")
    target:AddChild(inst._anim2)
    inst._anim2.Follower:FollowSymbol(target.GUID, symbol, offset_x, offset_y, offset_z)
    inst._anim2.components.stariliad_colour_scale_envelope:DefineMultColourEnvelope("multcolour", ANIM2_COLOUR_ENVELOPE,
        ANIM2_MAX_TIME)
    inst._anim2.components.stariliad_colour_scale_envelope:DefineScaleEnvelope("scale", ANIM2_SCALE_ENVELOPE,
        ANIM2_MAX_TIME)
    inst._anim2.components.stariliad_colour_scale_envelope:StartUpdating()

    -- inst._anim2.components.updatelooper:AddOnUpdateFn(OnUpdateWrapper(ANIM2_MAX_TIME, ANIM2_COLOUR_ENVELOPE,
    --     ANIM2_SCALE_ENVELOPE))
    -- inst._anim2:DoTaskInTime(fade_t2, function()
    --     inst._anim2.components.updatelooper:RemoveOnUpdateFn(fadein_fn2)
    --     inst._anim2._start_time = GetTime()
    --     inst._anim2.components.updatelooper:AddOnUpdateFn(OnUpdateOuter)
    -- end)
    -- inst._anim2:DoTaskInTime(0.3, function()
    --     inst._anim2._start_time = GetTime()
    --     inst._anim2.components.updatelooper:AddOnUpdateFn(OnUpdateOuter)
    -- end)
end

local function AlignToTarget(inst, target, symbol, offset)
    target:AddChild(inst)

    inst.Transform:SetPosition(0, 0, 0)

    inst.SoundEmitter:PlaySound("stariliad_sound2/sfx/prefabs/common/unbreakeable")

    -- inst.anim1 = inst:SpawnChild("stariliad_unparryable_tip_anim")
    -- inst.anim1.AnimState:HideSymbol("outer")
    -- inst.anim1.entity:AddFollower()
    -- inst.anim1.Follower:FollowSymbol(target.GUID, symbol, offset.x, offset.y, offset.z)
    -- inst.anim1:DoTaskInTime(0.8, function()
    --     inst.anim1.components.updatelooper:AddOnUpdateFn(FadeOut)
    -- end)

    -- inst.anim2 = inst:SpawnChild("stariliad_unparryable_tip_anim")
    -- inst.anim2.entity:AddFollower()
    -- inst.anim2.Follower:FollowSymbol(target.GUID, symbol, offset.x, offset.y, offset.z)
    -- inst.anim2:DoTaskInTime(0.5, function()
    --     -- inst.anim2.AnimState:PlayAnimation("target_fx_pst")
    --     -- inst.anim2:ListenForEvent("animover", inst.anim2.Remove)
    -- end)

    inst._symbol:set(symbol)
    inst._offset_x:set(offset.x)
    inst._offset_y:set(offset.y)
    inst._offset_z:set(offset.z)
    inst._target:set(target)

    inst:DoTaskInTime(5, function()
        inst:Remove()
    end)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst._target = net_entity(inst.GUID, "inst._target", "inst._target")

    inst._symbol = net_string(inst.GUID, "inst._symbol", "inst._symbol")
    inst._symbol:set("")

    inst._offset_x = net_float(inst.GUID, "inst._offset_x", "inst._offset_x")
    inst._offset_x:set(0)

    inst._offset_y = net_float(inst.GUID, "inst._offset_y", "inst._offset_y")
    inst._offset_y:set(0)

    inst._offset_z = net_float(inst.GUID, "inst._offset_z", "inst._offset_z")
    inst._offset_z:set(0)

    if not TheNet:IsDedicated() then
        inst:ListenForEvent("inst._target", OnAligned)
    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst.AlignToTarget = AlignToTarget

    -- inst:ListenForEvent("onremove", function()
    --     if inst.anim1 and inst.anim1:IsValid() then
    --         inst.anim1:Remove()
    --     end

    --     if inst.anim2 and inst.anim2:IsValid() then
    --         inst.anim2:Remove()
    --     end
    -- end)

    return inst
end

-- c_spawn("stariliad_unparryable_tip"):AlignToTarget(ThePlayer,"swap_object",Vector3(0,-180,0))
-- return Prefab("stariliad_unparryable_tip_anim", anim_fn, assets),
--     Prefab("stariliad_unparryable_tip", fn, assets)


return Prefab("stariliad_unparryable_tip", fn, assets)
