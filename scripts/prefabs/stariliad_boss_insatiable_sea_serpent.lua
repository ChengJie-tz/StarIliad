local SourceModifierList = require("util/sourcemodifierlist")

local assets = {
    Asset("ANIM", "anim/python_test.zip"),
    Asset("ANIM", "anim/python_segment_broken02_build.zip"),
}

local BREATH_SCALE_MIN = 1.0
local BREATH_SCALE_MAX = 1.1

local ATTACKED_SCALE_MIN = 0.9

-- local function AttachFloatFX(inst, symbol, size, scales)
local function AttachFloatFX(inst, pos, size, scales)
    if scales == nil then
        scales = { 1, 1, 1 }
    elseif type(scales) == "number" then
        scales = { scales, scales, scales }
    end

    local front = inst:SpawnChild("float_fx_front")
    front.entity:AddFollower()

    front.Transform:SetPosition(pos.x, pos.y, pos.z)

    -- front.Follower:FollowSymbol(inst.GUID, "wormmovefx01", 0, 0, 0, true)
    front.AnimState:PlayAnimation("idle_front_" .. size, true)
    front.Transform:SetScale(scales[1], scales[2], scales[3])

    -------------------------------------------------------------------

    local back = inst:SpawnChild("float_fx_back")
    back.entity:AddFollower()

    back.Transform:SetPosition(pos.x, pos.y, pos.z)

    back.AnimState:SetSortOrder(ANIM_SORT_ORDER.OCEAN_BOAT)

    -- back.Follower:FollowSymbol(inst.GUID, "wormmovefx01", 0, 0, 0, true)
    back.AnimState:PlayAnimation("idle_back_" .. size, true)
    back.Transform:SetScale(scales[1], scales[2], scales[3])

    return { front, back }
end

local function head_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    -- MakeObstaclePhysics(inst, 1)
    MakeWaterObstaclePhysics(inst, 1.33, 5, 0.75)

    inst.Transform:SetSixFaced()

    inst.Transform:SetScale(TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE,
        TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE,
        TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE)

    inst.AnimState:SetBank("giant_snake")
    inst.AnimState:SetBuild("python_test")
    inst.AnimState:PlayAnimation("head_idle_loop", true)

    -- inst.AnimState:HideSymbol("wormmovefx01")
    inst.AnimState:SetSymbolMultColour("wormmovefx01", 0, 0, 0, 0)

    inst:AddTag("ignorewalkableplatforms")

    if not TheNet:IsDedicated() then
        inst:DoTaskInTime(0, function()
            inst._float_fxs = AttachFloatFX(inst, Vector3(0, 0.5, 0), "large", { 0.7, 1, 1 })
        end)
    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    -- inst:DoTaskInTime(0, function()
    --     inst.whirlpool = SpawnAt("stariliad_boss_insatiable_sea_serpent_whirlpool", inst)
    -- end)

    return inst
end

---------------------------------------------------------------------------------------------------

local REST_SCALE, SIDE_SCALE, PEAK_SCALE = 1, 1.55 / 1.5, 1.6 / 1.5
-- local HIT_SCALE = 1 / 1.5
local HIT_SCALE = 0.95

local MAX_BREATH_T = 0.03
local PEAK_DIST = 2
local SIDE_DIST = 3

local function SetSegmentScale(segment, multiplier)
    local s = TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE * multiplier
    segment.Transform:SetScale(s, s, s)
    segment.scale = multiplier
end

local function UpdateBodyScale(inst, dt)
    inst.breath_t = (inst.breath_t or 0) - dt
    if inst.breath_t <= 0 then
        inst.breath_i = (inst.breath_i or 0) + 1
        if inst.breath_i > #inst.segments then
            inst.breath_i = 1
        end
        inst.breath_t = MAX_BREATH_T
    end

    local step = 0.008 * dt / FRAMES
    local hit = inst.hit or 0

    for i, segment in ipairs(inst.segments) do
        local dist = math.abs(i - inst.breath_i)
        local goal = dist <= PEAK_DIST and PEAK_SCALE or dist <= SIDE_DIST and SIDE_SCALE or REST_SCALE
        local scale = segment.scale or REST_SCALE

        if scale < goal then
            scale = math.min(scale + step, goal)
        else
            scale = math.max(scale - step, goal)
        end

        if hit > 0 then
            scale = Remap(hit, 1, 0, HIT_SCALE, REST_SCALE)
        end
        SetSegmentScale(segment, scale)
    end

    if hit > 0 then
        inst.hit = math.max(0, hit - dt * 5)
    end
end

local function BodyOnAttackedWrapper(body_entrance)
    local function cb(inst, data)
        body_entrance.hit = 1
    end

    return cb
end

local function BodyShareHealthWrapper(body_entrance)
    local function cb(inst)
        if not (body_entrance and body_entrance:IsValid()) then
            return
        end

        local ents = { body_entrance }

        if body_entrance.segments then
            for _, segment in ipairs(body_entrance.segments) do
                if segment:IsValid() then
                    table.insert(ents, segment)
                end
            end
        end

        if body_entrance.body_exit and body_entrance.body_exit:IsValid() then
            table.insert(ents, body_entrance.body_exit)
        end

        local val = inst.components.health.currenthealth
        for _, ent in ipairs(ents) do
            if ent ~= inst then
                ent.components.health:SetVal(val)
            end
        end
    end

    return cb
end


local function SetUpBody(inst, exit_pos, num_segments)
    num_segments = num_segments or 17

    if inst.segments then
        for _, segment in ipairs(inst.segments) do
            if segment:IsValid() then
                segment:Remove()
            end
        end
    end

    if inst.body_exit and inst.body_exit:IsValid() then
        inst.body_exit:Remove()
    end

    ---------------------------------------------------------------

    local cur_pos = inst:GetPosition()
    local angle = inst:GetAngleToPoint(exit_pos)
    local delta = exit_pos - cur_pos
    -- local count = num_segments + 2 - 1 -- +2 for entrance and exit
    -- local step = (exit_pos - cur_pos):Length() / count
    -- local step = (exit_pos - cur_pos):Length() / (num_segments - 1)
    local forward = (exit_pos - cur_pos):GetNormalized()

    inst.segments = {}
    -- inst.segments_data = {}

    -- for i = 1, count - 1 do
    --     local pos = cur_pos + forward * step * i
    --     local segment = SpawnAt("stariliad_boss_insatiable_sea_serpent_segment", pos)
    -- end

    -- for i = 0, num_segments - 1 do
    --     local pos = cur_pos + forward * step * i
    --     local segment = SpawnAt("stariliad_boss_insatiable_sea_serpent_segment", pos)

    --     segment.Transform:SetRotation(angle)
    --     segment.AnimState:SetPercent("test_segment", i / (num_segments - 1))

    --     table.insert(inst.segments, segment)
    -- end

    local percent_data = {}

    for i = 0, num_segments - 1 do
        table.insert(percent_data, i / (num_segments - 1))
        -- table.insert(inst.segments_data, { scale = REST_SCALE })
    end

    table.insert(percent_data, 0.03)

    -- table.insert(percent_data, 0.95)
    table.insert(percent_data, 0.98)

    -- for f = 0.95, 0.99, 0.02 do
    --     table.insert(percent_data, f)
    -- end

    -- dumptable(percent_data)


    table.sort(percent_data, function(a, b) return a < b end)

    local broken_percent = 0.1
    for _, percent in ipairs(percent_data) do
        local pos = cur_pos + delta * percent
        local segment = SpawnAt("stariliad_boss_insatiable_sea_serpent_segment", pos)

        segment.Transform:SetRotation(angle)
        segment.AnimState:SetPercent("test_segment", percent)

        -- local p2 = percent * PI * 4
        -- local p3 = math.sin(p2)

        -- segment.scale_sum:SetModifier(segment, Remap(percent, 0, 1, BREATH_SCALE_MAX, BREATH_SCALE_MIN), "breath")
        -- segment.scale_sum:SetModifier(segment, Remap(p3, -1, 1, BREATH_SCALE_MIN, BREATH_SCALE_MAX), "breath")

        if math.random() < broken_percent then
            segment:SetBroken()
            broken_percent = 0.1
        else
            broken_percent = broken_percent + 0.1
        end

        if percent > 0.33 and percent < 0.66 then
            segment:AddTag("noattack")
            segment:AddTag("notarget")
            segment.components.health:SetInvincible(true)
        end

        segment:ListenForEvent("attacked", BodyOnAttackedWrapper(inst))
        segment:ListenForEvent("healthdelta", BodyShareHealthWrapper(inst))

        table.insert(inst.segments, segment)
    end

    inst.body_exit = SpawnAt("stariliad_boss_insatiable_sea_serpent_body_exit", exit_pos)
    inst.body_exit:ListenForEvent("attacked", BodyOnAttackedWrapper(inst))
    inst.body_exit:ListenForEvent("healthdelta", BodyShareHealthWrapper(inst))

    inst.components.updatelooper:AddOnUpdateFn(UpdateBodyScale)

    inst.exit_pos = exit_pos
    inst.num_segments = num_segments
end

local function BodyOnSave(inst, data)
    data.exit_pos = {
        x = inst.exit_pos.x,
        y = inst.exit_pos.y,
        z = inst.exit_pos.z
    }
    data.num_segments = inst.num_segments
end

local function BodyOnLoad(inst, data)
    if data ~= nil then
        inst:SetUp(Vector3(data.exit_pos.x, data.exit_pos.y, data.exit_pos.z), data.num_segments)
        inst.components.health:DoDelta(0)
    end
end

local function body_common()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    -- inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    MakeWaterObstaclePhysics(inst, 1.33, 5, 0.75)

    inst:SetPrefabNameOverride("stariliad_boss_insatiable_sea_serpent")

    -- inst.Transform:SetSixFaced()

    inst.Transform:SetScale(TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE,
        TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE,
        TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE)

    -- inst.AnimState:SetBank("giant_snake")
    -- inst.AnimState:SetBuild("python_test")
    -- inst.AnimState:PlayAnimation("head_idle_loop", true)


    inst:AddTag("ignorewalkableplatforms")

    if not TheNet:IsDedicated() then
        inst:DoTaskInTime(0, function()
            inst._float_fxs = AttachFloatFX(inst, Vector3(0, 0, 0), "large", { 0.7, 1, 1 })
        end)
    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("health")
    inst.components.health:SetMaxHealth(1000)
    inst.components.health:SetMinHealth(1)

    inst:AddComponent("combat")

    inst:AddComponent("inspectable")

    return inst
end

local function body_entrance_fn()
    local inst = body_common()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("updatelooper")

    inst:SetStateGraph("SGstariliad_boss_insatiable_sea_serpent_body_entrance")

    inst:ListenForEvent("attacked", BodyOnAttackedWrapper(inst))
    inst:ListenForEvent("healthdelta", BodyShareHealthWrapper(inst))

    inst.SetUp = SetUpBody
    inst.OnSave = BodyOnSave
    inst.OnLoad = BodyOnLoad

    return inst
end

local function body_exit_fn()
    local inst = body_common()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    return inst
end

---------------------------------------------------------------------------------------------------

-- local function SegmentUpdateScale(inst, dt)
--     local scale_breath = inst.scale_sum._modifiers[inst].modifiers["breath"]

--     if inst.breath_inv_flag then
--         scale_breath = scale_breath - dt * 0.1
--         if scale_breath <= BREATH_SCALE_MIN then
--             local extra = BREATH_SCALE_MIN - scale_breath
--             scale_breath = BREATH_SCALE_MIN + extra
--             inst.breath_inv_flag = false
--         end
--     else
--         scale_breath = scale_breath + dt * 0.1
--         if scale_breath >= BREATH_SCALE_MAX then
--             local extra = scale_breath - BREATH_SCALE_MAX
--             scale_breath = BREATH_SCALE_MAX - extra
--             inst.breath_inv_flag = true
--         end
--     end

--     inst.scale_sum:SetModifier(inst, scale_breath, "breath")
--     --------------------------------------------------------------
--     local scale_attacked = inst.scale_sum._modifiers[inst].modifiers["attacked"]

--     --------------------------------------------------------------
--     local sum_scale = inst.scale_sum:Get()
--     inst.Transform:SetScale(sum_scale, sum_scale, sum_scale)
-- end

-- local function OnSegmentAttacked(inst)

-- end

local function SetSegmentBroken(inst)
    if math.random() < 0.4 then
        inst.AnimState:Show("broken01")
    elseif math.random() < 0.8 then
        inst.AnimState:Show("broken02")
    else
        inst.AnimState:Hide("broken01")
        inst.AnimState:Hide("broken02")
    end

    inst.AnimState:OverrideSymbol("segment_swap", "python_segment_broken02_build", "segment_swap")
end

local function segment_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    inst:SetPrefabNameOverride("stariliad_boss_insatiable_sea_serpent")

    inst.Transform:SetSixFaced()

    inst.Transform:SetScale(TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE,
        TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE,
        TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE)

    inst.AnimState:SetBank("giant_snake")
    inst.AnimState:SetBuild("python_test")
    inst.AnimState:SetPercent("test_segment", 0)

    inst.AnimState:Hide("broken01")
    inst.AnimState:Hide("broken02")


    inst:AddTag("ignorewalkableplatforms")

    if not TheNet:IsDedicated() then

    end

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst.SetBroken = SetSegmentBroken

    -- inst.scale_sum = SourceModifierList(inst, TUNING.STARILIAD_BOSS_INSATIABLE_SEA_SERPENT_SCALE)
    -- inst.scale_sum:SetModifier(inst, 1, "breath")
    -- inst.scale_sum:SetModifier(inst, 1, "attacked")

    -- inst.breath_inv_flag = false

    -- inst:AddComponent("updatelooper")
    -- inst.components.updatelooper:AddOnUpdateFn(SegmentUpdateScale)

    inst:AddComponent("health")
    inst.components.health:SetMaxHealth(1000)
    inst.components.health:SetMinHealth(1)

    inst:AddComponent("combat")

    inst:AddComponent("inspectable")

    return inst
end


-- local function tail_fn()
--     inst:SetPrefabNameOverride("stariliad_boss_insatiable_sea_serpent")
-- end

return Prefab("stariliad_boss_insatiable_sea_serpent", head_fn, assets),
    Prefab("stariliad_boss_insatiable_sea_serpent_body_entrance", body_entrance_fn, assets),
    Prefab("stariliad_boss_insatiable_sea_serpent_body_exit", body_exit_fn, assets),
    Prefab("stariliad_boss_insatiable_sea_serpent_segment", segment_fn, assets)
