local assets = {

}

local MAX_TRAIL_POINTS = 5
local HIDING_RADIUS = 4
local TRAIL_MIN_DIST = 12
local TRAIL_MAX_DIST = 17
local TRAIL_CLEARANCE = 2
local AMBUSH_DELAY = 1

local TRAIL_CLEARANCE_CANT_TAGS = { "INLIMBO", "FX", "NOCLICK", "CLASSIFIED" }
local TRAIL_FIXED_LOOT = {
    [1] = "armorwood",
    [2] = "footballhat",
}

local function DistSqXZ(a, b)
    local dx = a.x - b.x
    local dz = a.z - b.z
    return dx * dx + dz * dz
end

local function IsTrailPointClear(pt)
    return #TheSim:FindEntities(pt.x, pt.y, pt.z, TRAIL_CLEARANCE, nil, TRAIL_CLEARANCE_CANT_TAGS) == 0
end

local function FindNextTrailPoint(origin, prev)
    local prev_dist_sq = DistSqXZ(origin, prev)
    local start_angle
    if prev_dist_sq <= 1e-4 then
        start_angle = math.random() * PI2
    else
        start_angle = math.atan2(-(prev.z - origin.z), prev.x - origin.x)
            + (math.random() * 2 - 1) * (PI / 5)
    end

    for _ = 1, 6 do
        local radius = GetRandomMinMax(TRAIL_MIN_DIST, TRAIL_MAX_DIST)
        local offset = FindWalkableOffset(prev, start_angle, radius, 12, nil, true, function(pt)
            return DistSqXZ(origin, pt) > prev_dist_sq and IsTrailPointClear(pt)
        end, false, false)
        if offset ~= nil then
            return prev + offset
        end
        start_angle = start_angle + (math.random() * 2 - 1) * (PI / 3)
    end
end

local function SpawnTrailLoot(prefab, pt)
    local loot = SpawnPrefab(prefab)
    if loot ~= nil then
        loot.Transform:SetPosition(pt:Get())
    end
end

local function SpawnTrailMarker(pt, look_at, index)
    local fixed_loot = TRAIL_FIXED_LOOT[index]
    if fixed_loot ~= nil then
        SpawnTrailLoot(fixed_loot, pt)
        return
    end

    if math.random() < 0.5 then
        SpawnTrailLoot(PickRandomTrinket(), pt)
        return
    end

    local sign = SpawnPrefab("arrowsign_post")
    if sign == nil then
        return
    end

    sign.Transform:SetPosition(pt:Get())
    sign:ForceFacePoint(look_at)
    if sign.components.writeable ~= nil then
        sign.components.writeable:SetText(GetRandomItem(STRINGS.STARILIAD_NPC_SPEECH.STARILIAD_TRIGGER_ASHLEY_AMBUSH
            .SIGN_TEXTS))
    end
end

local function SpawnTrail(inst)
    local origin = inst:GetPosition()
    local prev = origin
    for i = 1, MAX_TRAIL_POINTS do
        local pt = FindNextTrailPoint(origin, prev)
        if pt == nil then
            return
        end
        SpawnTrailMarker(pt, prev, i)
        prev = pt
    end
end

local function TriggerAmbush(inst, picker)
    if inst.ambush_triggered then
        return
    end
    inst.ambush_triggered = true

    local trap = inst.components.entitytracker:GetEntity("spear_trap")
    if trap ~= nil and trap:IsValid() then
        trap:PushEvent("active")
    end

    inst:DoTaskInTime(AMBUSH_DELAY, function()
        local hiding = inst.components.entitytracker:GetEntity("ashley_hiding")
        if hiding == nil or not hiding:IsValid() then
            return
        end

        local x, y, z = hiding.Transform:GetWorldPosition()
        hiding:Remove()

        local ashley = SpawnAt("stariliad_boss_ashley", Vector3(x, y, z))
        inst.components.entitytracker:TrackEntity("ashley", ashley)

        ashley.sg:GoToState("intro_1", { target = picker })
    end)
end

local function SetupAmbush(inst)
    if inst._ambush_bound then
        return
    end

    local bait = inst.components.entitytracker:GetEntity("bait")
    if bait == nil or not bait:IsValid() then
        return
    end

    inst._ambush_bound = true
    inst:ListenForEvent("stariliad_ashley_bait_picked", function(_bait, data)
        TriggerAmbush(inst, data ~= nil and data.picker or nil)
    end, bait)
end

local function OnInitiate(inst)
    local origin = inst:GetPosition()
    local hiding_offset = FindWalkableOffset(origin, math.random() * PI2, HIDING_RADIUS, 16, nil, true, nil, false, false)
    if hiding_offset == nil then
        inst:Remove()
        return
    end

    local trap = SpawnAt("stariliad_spear_trap", origin)
    local bait = SpawnAt("stariliad_ashley_bait_energy_tank", origin)
    local hiding = SpawnAt("stariliad_boss_ashley_hiding", origin, nil, hiding_offset)

    inst.components.entitytracker:TrackEntity("spear_trap", trap)
    inst.components.entitytracker:TrackEntity("bait", bait)
    inst.components.entitytracker:TrackEntity("ashley_hiding", hiding)

    SpawnTrail(inst)
    SetupAmbush(inst)
end

-- local function GetAshleyHiding(inst)
--     return inst.components.entitytracker:GetEntity("ashley_hiding")
-- end

-- local function GetAshley(inst)
--     return inst.components.entitytracker:GetEntity("ashley")
-- end

local function HasPlayerNearAshley(inst)
    local ashley = inst.components.entitytracker:GetEntity("ashley_hiding")
        or inst.components.entitytracker:GetEntity("ashley")
    if not ashley then
        return false
    end

    return FindClosestPlayerToInst(ashley, 40) ~= nil
end

local function RemoveAshley(inst)
    local ashley = inst.components.entitytracker:GetEntity("ashley")
    if ashley and ashley:IsValid() then
        ashley:Remove()
    end

    local hiding = inst.components.entitytracker:GetEntity("ashley_hiding")
    if hiding and hiding:IsValid() then
        hiding:Remove()
    end
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddNetwork()

    inst:AddTag("CLASSIFIED")
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("stariliad_trigger")
    inst.components.stariliad_trigger:SetOnInitiateFn(OnInitiate)
    inst.components.stariliad_trigger:SetOnLoadFn(SetupAmbush)

    -- inst.GetAshleyHiding = GetAshleyHiding
    -- inst.GetAshley = GetAshley
    inst.HasPlayerNearAshley = HasPlayerNearAshley
    inst.RemoveAshley = RemoveAshley

    TheWorld.stariliad_trigger_ashley_ambush = inst

    return inst
end

return Prefab("stariliad_trigger_ashley_ambush", fn, assets)
