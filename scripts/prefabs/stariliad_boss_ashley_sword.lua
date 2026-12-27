local assets =
{
    Asset("ANIM", "anim/stariliad_boss_ashley_sword.zip"),

    Asset("IMAGE", "images/inventoryimages/stariliad_boss_ashley_sword.tex"),
    Asset("ATLAS", "images/inventoryimages/stariliad_boss_ashley_sword.xml"),
}

local function anim_common_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("stariliad_boss_ashley_sword")
    inst.AnimState:SetBuild("stariliad_boss_ashley_sword")

    inst.AnimState:SetSymbolLightOverride("blade_green", 1)
    inst.AnimState:SetSymbolLightOverride("blade_blue", 1)

    inst.AnimState:SetSymbolMultColour("blade_green", 1, 1, 1, 0.8)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:AddComponent("highlightchild")

    return inst
end

local function anim_green_fn()
    local inst = anim_common_fn()

    inst.AnimState:PlayAnimation("hand_green")


    if not TheWorld.ismastersim then
        return inst
    end


    return inst
end

local function anim_blue_fn()
    local inst = anim_common_fn()

    inst.AnimState:PlayAnimation("hand_blue")

    if not TheWorld.ismastersim then
        return inst
    end

    return inst
end

local function SetAnimOwner(inst, index, owner)
    local anim = inst.anims[index]
    if owner then
        owner:AddChild(anim)
        anim.Follower:FollowSymbol(owner.GUID, "swap_object", 0, 0, 0, true)
        anim.components.highlightchild:SetOwner(owner)
        anim:Show()
    else
        anim.Follower:StopFollowing()
        inst:AddChild(anim)
        anim.components.highlightchild:SetOwner(inst)
        anim:Hide()
    end
end

local function OnOwnerSkillChange(inst, owner, force_clear)
    local wave_beam_bonus = false
    local plasma_beam_bonus = false

    if not force_clear and owner and owner:IsValid() and owner.components.blythe_skiller then
        wave_beam_bonus = owner.components.blythe_skiller:IsLearned("wave_beam")
        plasma_beam_bonus = owner.components.blythe_skiller:IsLearned("plasma_beam")
    end

    if wave_beam_bonus then
        inst.components.planardamage:AddBonus(inst, TUNING.STARILIAD_BOSS_ASHLEY_SWORD_WAVE_BEAM_BONUS, inst.prefab)
    else
        inst.components.planardamage:RemoveBonus(inst, inst.prefab)
    end

    if plasma_beam_bonus then
        inst.components.stariliad_spdamage_beam:AddBonus(inst, TUNING.STARILIAD_BOSS_ASHLEY_SWORD_PLASMA_BEAM_BONUS,
            inst.prefab)
    else
        inst.components.stariliad_spdamage_beam:RemoveBonus(inst, inst.prefab)
    end
end

local function OnEquip(inst, owner)
    owner.AnimState:Show("ARM_carry")
    owner.AnimState:Hide("ARM_normal")

    owner.AnimState:ClearOverrideSymbol("swap_object")

    -- owner.AnimState:OverrideSymbol("swap_object", "stariliad_boss_ashley_sword", "bar")

    inst._on_owner_skill_change = function()
        OnOwnerSkillChange(inst, owner)
    end

    inst._start_cast_skill_fn = function()
        inst:SetAnimOwner(1, nil)
        inst:SetAnimOwner(2, owner)
    end

    inst._stop_cast_skill_fn = function()
        inst:SetAnimOwner(1, owner)
        inst:SetAnimOwner(2, nil)
    end


    inst:ListenForEvent("blythe_skiller_skill_learned", inst._on_owner_skill_change, owner)
    inst:ListenForEvent("stariliad_weapon_skill_start", inst._start_cast_skill_fn, owner)
    inst:ListenForEvent("stariliad_weapon_skill_stop", inst._stop_cast_skill_fn, owner)

    inst:SetAnimOwner(1, owner)

    OnOwnerSkillChange(inst, owner)
end

local function OnUnequip(inst, owner)
    owner.AnimState:Hide("ARM_carry")
    owner.AnimState:Show("ARM_normal")

    inst:RemoveEventCallback("blythe_skiller_skill_learned", inst._on_owner_skill_change, owner)
    inst:RemoveEventCallback("stariliad_weapon_skill_start", inst._start_cast_skill_fn, owner)
    inst:RemoveEventCallback("stariliad_weapon_skill_stop", inst._stop_cast_skill_fn, owner)

    inst:SetAnimOwner(1, nil)
    inst:SetAnimOwner(2, nil)

    OnOwnerSkillChange(inst, owner, true)
end

local function OnAttack(inst, attacker, target)
    if attacker.components.health and not attacker.components.health:IsDead() then
        attacker.components.health:DoDelta(TUNING.STARILIAD_BOSS_ASHLEY_SWORD_HEAL)
    end
end

local function WeaponSkillFn(inst, doer, pos)
    local proj = SpawnAt("stariliad_boss_ashley_ice_projectile", doer)
    proj:AddTag("stariliad_unparryable")

    proj.components.weapon:SetDamage(TUNING.STARILIAD_BOSS_ASHLEY_SWORD_SKILL_DAMAGE)
    if doer.components.blythe_skiller then
        if doer.components.blythe_skiller:IsLearned("wave_beam") then
            if not proj.components.planardamage then
                proj:AddComponent("planardamage")
            end
            proj.components.planardamage:AddBonus(proj, TUNING.STARILIAD_BOSS_ASHLEY_SWORD_SKILL_WAVE_BEAM_BONUS,
                proj.prefab)
        end

        if doer.components.blythe_skiller:IsLearned("plasma_beam") then
            if not proj.components.stariliad_spdamage_beam then
                proj:AddComponent("stariliad_spdamage_beam")
            end
            proj.components.stariliad_spdamage_beam:AddBonus(proj,
                TUNING.STARILIAD_BOSS_ASHLEY_SWORD_SKILL_PLASMA_BEAM_BONUS,
                proj.prefab)
        end
    end

    proj.components.complexprojectile:Launch(pos, doer)

    inst.components.rechargeable:Discharge(5)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)

    inst.AnimState:SetBank("stariliad_boss_ashley_sword")
    inst.AnimState:SetBuild("stariliad_boss_ashley_sword")
    inst.AnimState:PlayAnimation("idle_green")

    inst.AnimState:SetSymbolLightOverride("blade_green_ground", 1)
    inst.AnimState:SetSymbolLightOverride("blade_blue_ground", 1)

    inst.AnimState:SetSymbolMultColour("blade_green_ground", 1, 1, 1, 0.8)

    MakeInventoryFloatable(inst, "small", 0.42, { 0.8, 1.1, 1.0 })

    StarIliadWeaponSkill.AddAoetargetingClient(inst, "line", nil, 12)
    inst.components.aoetargeting.reticule.reticuleprefab = "reticulelong"
    inst.components.aoetargeting.reticule.pingprefab = "reticulelongping"
    inst.components.aoetargeting.reticule.validcolour = { 0.0, 1.0, 1.0, 1 }
    inst.components.aoetargeting.reticule.invalidcolour = { 0.5, 0, 0, 1 }
    inst.components.aoetargeting:SetAlwaysValid(true)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.anims = {
        inst:SpawnChild("stariliad_boss_ashley_sword_anim_green"),
        inst:SpawnChild("stariliad_boss_ashley_sword_anim_blue")
    }

    for _, anim in ipairs(inst.anims) do
        anim.entity:AddFollower()
        anim:Hide()
    end

    inst:AddComponent("inspectable")

    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.imagename = "stariliad_boss_ashley_sword"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/stariliad_boss_ashley_sword.xml"

    inst:AddComponent("equippable")
    inst.components.equippable:SetOnEquip(OnEquip)
    inst.components.equippable:SetOnUnequip(OnUnequip)

    inst:AddComponent("weapon")
    inst.components.weapon:SetDamage(0)
    inst.components.weapon:SetOnAttack(OnAttack)

    inst:AddComponent("planardamage")
    inst.components.planardamage:SetBaseDamage(TUNING.STARILIAD_BOSS_ASHLEY_SWORD_DAMAGE)

    inst:AddComponent("stariliad_spdamage_beam")

    StarIliadWeaponSkill.AddAoetargetingServer(inst, WeaponSkillFn)

    inst.SetAnimOwner = SetAnimOwner

    return inst
end

return Prefab("stariliad_boss_ashley_sword", fn, assets),
    Prefab("stariliad_boss_ashley_sword_anim_green", anim_green_fn, assets),
    Prefab("stariliad_boss_ashley_sword_anim_blue", anim_blue_fn, assets)
