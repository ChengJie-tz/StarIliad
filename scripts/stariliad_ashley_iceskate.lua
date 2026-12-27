require("util/pool")

local ICE_MIN_LIFETIME, ICE_MAX_LIFETIME = 0.5, 1

local HEX_RAD = 1
local HEX_ROW_HT = HEX_RAD / 2
local HEX_COL_WID = math.sqrt(3) * HEX_ROW_HT
local HEX_RANGE_SQ = 1.21 * HEX_RAD * HEX_RAD
HEX_RAD = nil

local _undericepool
local _icepool
local _gridfx = {}

local function IsSkatingSurface(inst)
    if inst:GetCurrentPlatform() ~= nil then
        return false, false
    end

    return IsOceanOrIceAtPoint(inst.Transform:GetWorldPosition())
end

local function KillIceFx(fx)
    local anim = "disappear" .. fx.variation
    fx.AnimState:PlayAnimation(anim)
    fx.under.AnimState:PlayAnimation(anim)
end

local function InitIcePools()
    if _icepool ~= nil then
        return
    end

    _undericepool = ClientSleepableEntityPool(
        function()
            local fx = CreateEntity()

            fx:AddTag("FX")
            fx:AddTag("NOCLICK")
            --[[Non-networked entity]]
            fx.persists = false

            fx.entity:AddTransform()
            fx.entity:AddAnimState()

            fx.AnimState:SetBank("skate_ice")
            fx.AnimState:SetBuild("skate_ice")
            fx.AnimState:Hide("over")
            fx.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
            fx.AnimState:SetLayer(LAYER_BACKGROUND)
            fx.AnimState:SetSortOrder(2)
            fx.AnimState:SetOceanBlendParams(TUNING.OCEAN_SHADER.EFFECT_TINT_AMOUNT * 0.25)

            fx.entity:CallPrefabConstructionComplete()

            return fx
        end
    )

    _icepool = ClientSleepableEntityPool(
        function()
            local fx = CreateEntity()

            fx:AddTag("FX")
            fx:AddTag("NOCLICK")
            --[[Non-networked entity]]
            fx.persists = false

            fx.entity:AddTransform()
            fx.entity:AddAnimState()

            fx.AnimState:SetBank("skate_ice")
            fx.AnimState:SetBuild("skate_ice")
            fx.AnimState:Hide("under")
            fx.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
            fx.AnimState:SetLayer(LAYER_BACKGROUND)
            fx.AnimState:SetSortOrder(3)

            fx:ListenForEvent("animqueueover", function(fx)
                _icepool:Recycle(fx)
            end)

            fx.KillFx = KillIceFx

            fx.entity:CallPrefabConstructionComplete()

            return fx
        end,
        function(fx)
            fx.under = _undericepool:Get()
            fx.under.entity:SetParent(fx.entity)

            fx.variation = tostring(math.random(3))

            local anim = "appear" .. fx.variation
            fx.AnimState:PlayAnimation(anim)
            fx.under.AnimState:PlayAnimation(anim)

            anim = "idle" .. fx.variation
            fx.AnimState:PushAnimation(anim, true)
            fx.under.AnimState:PushAnimation(anim, true)
        end,
        nil,
        function(fx)
            if fx._task ~= nil then
                fx._task:Cancel()
                fx._task = nil
            end
            if fx.under ~= nil then
                _undericepool:Recycle(fx.under)
                fx.under = nil
            end
        end
    )
end

local function KillGridFx(fx, id)
    _gridfx[id] = nil
    fx._task = nil
    fx:KillFx()
end

local function SpawnOceanIceAt(x, z)
    local map = TheWorld.Map
    local col0 = math.floor(x / HEX_COL_WID + 0.5)
    local row0 = math.floor(z / HEX_ROW_HT + 0.5)
    local d = bit.band(col0, 1) == bit.band(row0, 1) and 1 or 2

    for col = col0 - 1, col0 + 1 do
        for row = row0 - d, row0 + d, 2 do
            local x1 = col * HEX_COL_WID
            local z1 = row * HEX_ROW_HT
            if math2d.DistSq(x, z, x1, z1) < HEX_RANGE_SQ then
                -- Ice tiles and land are visual ground; only open ocean needs a generated ice path.
                local overwater = not map:IsVisualGroundAtPoint(x1, 0, z1)
                    and map:GetPlatformAtPoint(x1, z1) == nil
                if overwater then
                    local id = string.format("%d_%d", col, row)
                    local fx = _gridfx[id]
                    local lifetime = GetRandomMinMax(ICE_MIN_LIFETIME, ICE_MAX_LIFETIME)
                    if fx == nil then
                        fx = _icepool:Get()
                        fx.Transform:SetPosition(x1, 0, z1)
                        _gridfx[id] = fx
                    elseif fx._task then
                        lifetime = (lifetime + GetTaskRemaining(fx._task)) * 0.5
                        fx._task:Cancel()
                    end
                    fx._task = fx:DoTaskInTime(lifetime, KillGridFx, id)
                end
            end
        end
        d = bit.bxor(d, 3)
    end
end

local function UpdateIceTrail(inst)
    if inst:IsAsleep() or not TheWorld.has_ocean then
        return
    end

    local on_ocean_or_ice, on_ice = IsSkatingSurface(inst)
    if not on_ocean_or_ice or on_ice then
        return
    end

    local x, _, z = inst.Transform:GetWorldPosition()
    SpawnOceanIceAt(x, z)
end

local function StartClientIceTrail(inst)
    if TheNet:IsDedicated() or not TheWorld.has_ocean then
        return
    end

    InitIcePools()
    inst._iceskate_trail_task = inst:DoPeriodicTask(0, UpdateIceTrail)
end

return {
    IsSkatingSurface = IsSkatingSurface,
    StartClientIceTrail = StartClientIceTrail,
}
