local assets =
{
    Asset("ANIM", "anim/spear_trap.zip"),
}

local prefabs =
{
    "stariliad_spear_trap_broken",
}

local CANT_TAGS = { "INLIMBO", "FX", "DECOR", "playerghost", "flight", "invisible", "notarget", "noattack",
    "stariliad_spear_trap" }

local function SetAttackable(inst, attackable)
    if attackable then
        inst:RemoveTag("noattack")
        inst:AddTag("hostile")
        if inst.components.health ~= nil then
            inst.components.health:SetInvincible(false)
        end
    else
        inst:AddTag("noattack")
        inst:RemoveTag("hostile")
        if inst.components.health ~= nil then
            inst.components.health:SetInvincible(true)
        end
    end
end

local function SetExtended(inst, extended)
    if extended then
        inst.extended = true
        inst.Physics:SetActive(true)

        inst.AnimState:SetLayer(LAYER_WORLD)
        inst.AnimState:SetSortOrder(0)

        inst.components.named:SetName(STRINGS.NAMES.STARILIAD_SPEAR_TRAP_ACTIVATED)
    else
        inst.extended = nil
        inst.Physics:SetActive(false)

        inst.AnimState:SetLayer(LAYER_BACKGROUND)
        inst.AnimState:SetSortOrder(3)

        inst.components.named:SetName(STRINGS.NAMES.STARILIAD_SPEAR_TRAP)
    end
end

local function InflictDamage(inst)
    local x, y, z = inst.Transform:GetWorldPosition()
    local ents = TheSim:FindEntities(x, y, z, TUNING.STARILIAD_SPEAR_TRAP_RADIUS, { "_combat" }, CANT_TAGS)
    for _, ent in ipairs(ents) do
        if ent ~= inst
            and ent:IsValid()
            and ent.components.combat ~= nil
            and ent.components.combat:CanBeAttacked(inst)
            and not IsEntityDeadOrGhost(ent, true) then
            -- if ent.components.combat:GetAttacked(inst, inst.components.combat.defaultdamage)
            --     and ent:IsValid()
            --     and not IsEntityDeadOrGhost(ent, true) then
            --     ent:PushEvent("knockback", {
            --         knocker = inst,
            --         radius = TUNING.STARILIAD_SPEAR_TRAP_KNOCKBACK_RADIUS,
            --     })
            -- end

            ent.components.combat:GetAttacked(inst, inst.components.combat.defaultdamage)
            ent.components.grogginess:AddGrogginess(4, 3)
            ent:PushEvent("knockback", {
                knocker = inst,
                radius = TUNING.STARILIAD_SPEAR_TRAP_KNOCKBACK_RADIUS,
            })
        end
    end
end

local function GetStatus(inst)
    return inst.extended and "ACTIVE" or "INACTIVE"
end

local function OnSave(inst, data)
    if inst.extended then
        data.extended = true
    end
end

local function OnLoad(inst, data)
    if data ~= nil and data.extended then
        inst.sg:GoToState("idle_extend")
    end
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    MakeObstaclePhysics(inst, .5)
    inst.Physics:SetActive(false)

    inst.AnimState:SetBank("spear_trap")
    inst.AnimState:SetBuild("spear_trap")
    inst.AnimState:PlayAnimation("idle_retract", true)

    inst:AddTag("stariliad_spear_trap")
    inst:AddTag("structure")
    inst:AddTag("object")
    inst:AddTag("blocker")
    inst:AddTag("epic")
    inst:AddTag("noepicmusic")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.extended = nil

    inst.SetExtended = SetExtended
    inst.SetAttackable = SetAttackable
    inst.InflictDamage = InflictDamage

    inst:AddComponent("inspectable")
    inst.components.inspectable.getstatus = GetStatus

    inst:AddComponent("health")
    inst.components.health:SetMaxHealth(TUNING.STARILIAD_SPEAR_TRAP_HEALTH)
    inst.components.health.nofadeout = true
    inst.components.health.canheal = false

    inst:AddComponent("combat")
    inst.components.combat:SetDefaultDamage(TUNING.STARILIAD_SPEAR_TRAP_DAMAGE)
    -- inst.components.combat.canattack = false
    -- inst.components.combat.battlecryenabled = false

    inst:AddComponent("named")

    inst:SetStateGraph("SGstariliad_spear_trap")

    inst.OnSave = OnSave
    inst.OnLoad = OnLoad

    return inst
end

local function brokenfn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("spear_trap")
    inst.AnimState:SetBuild("spear_trap")
    inst.AnimState:PlayAnimation("broken")

    inst:AddTag("stariliad_spear_trap_broken")
    inst:AddTag("structure")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inspectable")

    return inst
end

return Prefab("stariliad_spear_trap", fn, assets, prefabs),
    Prefab("stariliad_spear_trap_broken", brokenfn, assets)
