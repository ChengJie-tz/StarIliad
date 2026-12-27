local assets = {
    Asset("ANIM", "anim/whirlbigportal.zip"),
    Asset("SOUND", "sound/rifts6.fsb"),
}

---------------------------------------------------------------------------------------------------
-- whirlpool anims
local function AddAnimLayer(inst, layer, height)
    local fx = CreateEntity()

    fx:AddTag("FX")
    fx:AddTag("NOCLICK")
    --[[Non-networked entity]]
    fx.entity:SetCanSleep(TheWorld.ismastersim)
    fx.persists = false

    fx.entity:AddTransform()
    fx.entity:AddAnimState()

    fx.AnimState:SetBuild("whirlbigportal")
    fx.AnimState:SetBank("whirlbigportal")
    fx.AnimState:PlayAnimation("closed")
    fx.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    fx.AnimState:SetLayer(LAYER_BACKGROUND)
    fx.AnimState:SetSortOrder(ANIM_SORT_ORDER.OCEAN_UNDERWATER)
    fx.AnimState:SetOceanBlendParams(TUNING.OCEAN_SHADER.EFFECT_TINT_AMOUNT)
    fx.AnimState:Hide("edge")
    fx.AnimState:Hide(layer == "deep" and "mid" or "deep")

    fx.entity:SetParent(inst.entity)
    fx.Transform:SetPosition(0, height, 0)

    return fx
end

local function DoSyncPlayAnim(inst, anim, loop)
    for _, v in ipairs(inst._animlayers) do
        v.AnimState:PlayAnimation(anim, loop)
    end
end

local function DoSyncPushAnim(inst, anim, loop)
    for _, v in ipairs(inst._animlayers) do
        v.AnimState:PushAnimation(anim, loop)
    end
end

local function DoSyncAnimTime(inst, t)
    for _, v in ipairs(inst._animlayers) do
        v.AnimState:SetTime(t)
    end
end

---------------------------------------------------------------------------------------------------

local whirlpool_scale = 1.5

-- attract boat config
-- local WHIRLPOOL_RADIUS = 14
local WHIRLPOOL_RADIUS = 16 * whirlpool_scale
local TANGENTIAL_SPEED = 2.5
-- local TANGENTIAL_SPEED = 3
-- local ATTRACT_SPEED = 0.6
-- local ATTRACT_SPEED = 1.2
local ATTRACT_SPEED = 1.0
local CLOCKWISE = true
local WHIRLPOOL_PHYSICS_CANT_TAGS = { "FX", "DECOR", "INLIMBO", "oceanwhirlportal", "flying", "ghost", "playerghost",
    "shadow" }

-- inst is the whirlpool
-- boat is the boat
local function AttractBoat(inst, boat)
    local x, _, z = inst.Transform:GetWorldPosition()
    local bx, _, bz = boat.Transform:GetWorldPosition()
    local dx, dz = bx - x, bz - z
    local dist = math.sqrt(dx * dx + dz * dz)

    if dist < 0.01 then
        return
    end

    local out_x, out_z = dx / dist, dz / dist
    local tan_x, tan_z = out_z, -out_x

    if not CLOCKWISE then
        tan_x, tan_z = -tan_x, -tan_z
    end

    if boat.components.physicsmodifiedexternally == nil then
        boat:AddComponent("physicsmodifiedexternally")
    end
    boat.components.physicsmodifiedexternally:AddSource(inst)
    boat.components.physicsmodifiedexternally:SetVelocityForSource(inst,
        tan_x * TANGENTIAL_SPEED - out_x * ATTRACT_SPEED,
        tan_z * TANGENTIAL_SPEED - out_z * ATTRACT_SPEED)
end

local function WhirlUpdate(inst)
    if inst.last_attract_boats == nil then
        inst.last_attract_boats = {}
    end

    local cur_attract_boats = {}
    local x, _, z = inst.Transform:GetWorldPosition()
    local ents = TheSim:FindEntities(x, 0, z, WHIRLPOOL_RADIUS + MAX_PHYSICS_RADIUS, nil, WHIRLPOOL_PHYSICS_CANT_TAGS)
    for _, ent in ipairs(ents) do
        if ent:HasTag("boat") then
            AttractBoat(inst, ent)
            cur_attract_boats[ent] = GetTime()
        end

        if ent:IsOnOcean() then

        end
    end

    for boat, last_time in pairs(inst.last_attract_boats) do
        if not cur_attract_boats[boat] then
            boat.components.physicsmodifiedexternally:RemoveSource(inst)
        end
    end

    inst.last_attract_boats = cur_attract_boats
end

local function WhirlpoolLoop(inst)
    inst.AnimState:PlayAnimation("open_loop", true)
    inst._play_anim_loop:set("open_loop")

    if not inst.SoundEmitter:PlayingSound("wave") then
        inst.SoundEmitter:PlaySound("rifts6/whirlpool/whirlpool_LP", "wave")
        inst.SoundEmitter:SetVolume("wave", 0.2)
    end
end

local function WhirlpoolOpen(inst)
    inst.AnimState:PlayAnimation("open_pre")
    inst._play_anim:set("open_pre")

    inst.SoundEmitter:PlaySound("rifts6/whirlpool/whirlpool_pre")
end


local function WhirlpoolClose(inst)
    inst.AnimState:PlayAnimation("open_pst")
    inst.AnimState:PushAnimation("closed", true)
    inst._play_anim:set("open_pre")
    inst._push_anim_loop:set("closed")

    inst.SoundEmitter:PlaySound("rifts6/whirlpool/whirlpool_pst")
    if inst.SoundEmitter:PlayingSound("wave") then
        inst.SoundEmitter:KillSound("wave")
    end
end

local function whirlpool_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddMiniMapEntity()
    inst.entity:AddNetwork()

    inst.AnimState:SetBuild("whirlbigportal")
    inst.AnimState:SetBank("whirlbigportal")
    inst.AnimState:PlayAnimation("closed")
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_BACKGROUND)
    inst.AnimState:SetSortOrder(ANIM_SORT_ORDER.OCEAN_WHIRLPORTAL)
    inst.AnimState:SetOceanBlendParams(TUNING.OCEAN_SHADER.EFFECT_TINT_AMOUNT)
    inst.AnimState:Hide("mid")
    inst.AnimState:Hide("deep")

    inst.Transform:SetScale(whirlpool_scale, whirlpool_scale, whirlpool_scale)

    inst.MiniMapEntity:SetIcon("oceanwhirlbigportal.png")
    inst.MiniMapEntity:SetPriority(-2)
    inst.MiniMapEntity:SetCanUseCache(false)
    inst.MiniMapEntity:SetEnabled(false)

    inst:AddTag("birdblocker")
    inst:AddTag("ignorewalkableplatforms")
    inst:AddTag("NOCLICK")

    inst:SetDeployExtraSpacing(TUNING.OCEANWHIRLBIGPORTAL_RADIUS)

    inst.highlightoverride = { 0.1, 0.1, 0.3 }

    inst._play_anim = net_string(inst.GUID, "inst._play_anim", "inst._play_anim")
    inst._play_anim_loop = net_string(inst.GUID, "inst._play_anim_loop", "inst._play_anim_loop")
    inst._push_anim = net_string(inst.GUID, "inst._push_anim", "inst._push_anim")
    inst._push_anim_loop = net_string(inst.GUID, "inst._push_anim_loop", "inst._push_anim_loop")

    if not TheNet:IsDedicated() then
        inst._animlayers = {
            -- AddAnimLayer(inst, "mid", -1),
            -- AddAnimLayer(inst, "deep", -2),
            AddAnimLayer(inst, "mid", -0.05),
            AddAnimLayer(inst, "deep", -0.07),
        }

        inst:ListenForEvent("inst._play_anim", function(inst)
            DoSyncPlayAnim(inst, inst._play_anim:value(), false)
        end)
        inst:ListenForEvent("inst._play_anim_loop", function(inst)
            DoSyncPlayAnim(inst, inst._play_anim_loop:value(), true)
        end)
        inst:ListenForEvent("inst._push_anim", function(inst)
            DoSyncPushAnim(inst, inst._push_anim:value(), false)
        end)
        inst:ListenForEvent("inst._push_anim_loop", function(inst)
            DoSyncPushAnim(inst, inst._push_anim_loop:value(), true)
        end)
    end

    inst:AddComponent("updatelooper")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.Open = WhirlpoolOpen
    inst.Close = WhirlpoolClose

    inst.components.updatelooper:AddOnUpdateFn(WhirlUpdate)

    inst:ListenForEvent("animover", function()
        if inst.AnimState:IsCurrentAnimation("open_pre") then
            WhirlpoolLoop(inst)
        end
    end)

    WhirlpoolOpen(inst)

    return inst
end

return Prefab("stariliad_boss_insatiable_sea_serpent_whirlpool", whirlpool_fn, assets)
