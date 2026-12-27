local assets =
{
    Asset("ANIM", "anim/whip.zip"),
    Asset("ANIM", "anim/swap_whip.zip"),
    Asset("ANIM", "anim/stariliad_electric_whip.zip"),

    Asset("IMAGE", "images/inventoryimages/stariliad_electric_whip.tex"),
    Asset("ATLAS", "images/inventoryimages/stariliad_electric_whip.xml"),
}

local ANIM_SPARKS_DEFINE = {
    {
        symbol_name = "whipline",
        pos = Vector3(-16, -67, 0),
        symbol_index = { 0 },
    },

    {
        symbol_name = "whipline",
        pos = Vector3(3.4, 174, 0),
        symbol_index = { 1 },
    },

    {
        symbol_name = "whipline",
        pos = Vector3(-2, -66, 0),
        symbol_index = { 2 },
    },

    {
        symbol_name = "whipline",
        pos = Vector3(45, -95.5, 0),
        symbol_index = { 3 },
    },

    {
        symbol_name = "whipline",
        -- pos = Vector3(64, -87.5, 0),
        pos = Vector3(-9, -93, 0),
        symbol_index = { 4 },
    },

    {
        symbol_name = "whipline",
        pos = Vector3(75, 14.5, 0),
        symbol_index = { 5 },
    },

    {
        symbol_name = "whipline",
        pos = Vector3(-50, -17.6, 0),
        symbol_index = { 6 },
    },

    {
        symbol_name = "whipline",
        pos = Vector3(-42.8, -10.1, 0),
        symbol_index = { 7 },
    },
}

local SYMBOL_INDICES_1 = { 0, 2, 3, 4, 5, 6, 7 }
local SYMBOL_INDICES_2 = { 0, 1, 2, 3, 4, 5, 6, 7 }

local function OnOwnerSkillChange(inst, owner, force_clear)
    local wave_beam_bonus = false
    local plasma_beam_bonus = false

    if not force_clear and owner and owner:IsValid() and owner.components.blythe_skiller then
        wave_beam_bonus = owner.components.blythe_skiller:IsLearned("wave_beam")
        plasma_beam_bonus = owner.components.blythe_skiller:IsLearned("plasma_beam")
    end

    if wave_beam_bonus then
        inst.components.planardamage:AddBonus(inst, TUNING.STARILIAD_ELECTRIC_WHIP_WAVE_BEAM_BONUS, inst.prefab)
    else
        inst.components.planardamage:RemoveBonus(inst, inst.prefab)
    end

    if plasma_beam_bonus then
        inst.components.stariliad_spdamage_beam:AddBonus(inst, TUNING.STARILIAD_ELECTRIC_WHIP_PLASMA_BEAM_BONUS,
            inst.prefab)
    else
        inst.components.stariliad_spdamage_beam:RemoveBonus(inst, inst.prefab)
    end
end

local function AttachSparksToOwner(inst, owner)
    inst.sparks = {}

    -- for i = 0, 7 do
    --     local spark = inst:SpawnChild("stariliad_electric_whip_sparks")
    --     spark.entity:AddFollower()
    --     spark.Follower:FollowSymbol(owner.GUID, "whipline", 0, 0, 0, true, nil, i)

    --     local anim_len = spark.AnimState:GetCurrentAnimationLength()
    --     spark.AnimState:SetTime(math.random() * anim_len)

    --     table.insert(inst.sparks, spark)
    -- end

    for _, define in ipairs(ANIM_SPARKS_DEFINE) do
        local pos = define.pos or {}
        local symbol_index = define.symbol_index or {}

        local spark = inst:SpawnChild("stariliad_electric_whip_sparks")
        spark.entity:AddFollower()
        spark.Follower:FollowSymbol(owner.GUID, define.symbol_name, pos.x, pos.y, pos.z, true, nil, symbol_index[1],
            symbol_index[2])

        local anim_len = spark.AnimState:GetCurrentAnimationLength()
        spark.AnimState:SetTime(math.random() * anim_len)

        table.insert(inst.sparks, spark)
    end
end

local function DetachSparksFromOwner(inst, owner)
    if inst.sparks then
        for _, spark in ipairs(inst.sparks) do
            spark:Remove()
        end
        inst.sparks = nil
    end
end

local function AttachSymbolsToOwner(inst, owner)
    inst.symbols = {}
    for _, define in ipairs(SYMBOL_INDICES_1) do
        local symbol = inst:SpawnChild("stariliad_electric_whip_symbol_swap_whip_elec_" .. tostring(define))
        symbol.entity:AddFollower()
        symbol.Follower:FollowSymbol(owner.GUID, "swap_whip", 0, 0, 0, true, nil, define)
        table.insert(inst.symbols, symbol)
    end

    for _, define in ipairs(SYMBOL_INDICES_2) do
        local symbol = inst:SpawnChild("stariliad_electric_whip_symbol_whipline_elec_" .. tostring(define))
        symbol.entity:AddFollower()
        symbol.Follower:FollowSymbol(owner.GUID, "whipline", 0, 0, 0, true, nil, define)
        table.insert(inst.symbols, symbol)
    end
end

local function DetachSymbolsFromOwner(inst, owner)
    for _, symbol in ipairs(inst.symbols) do
        symbol:Remove()
    end
    inst.symbols = nil
end

local function KillLightningBallsLater(inst)
    for ball, _ in pairs(inst.lightning_balls) do
        if ball and ball:IsValid() then
            if ball.KillFX then
                ball:KillFX()
            else
                ball:Remove()
            end
        end
    end
    inst.lightning_balls = {}
end

local function OnEquip(inst, owner)
    local skin_build = inst:GetSkinBuild()
    if skin_build ~= nil then
        owner:PushEvent("equipskinneditem", inst:GetSkinName())
        owner.AnimState:OverrideItemSkinSymbol("swap_object", skin_build, "swap_whip", inst.GUID, "swap_whip")
        owner.AnimState:OverrideItemSkinSymbol("whipline", skin_build, "whipline", inst.GUID, "swap_whip")
    else
        -- owner.AnimState:OverrideSymbol("swap_object", "swap_whip", "swap_whip")
        -- owner.AnimState:OverrideSymbol("whipline", "swap_whip", "whipline")

        owner.AnimState:OverrideSymbol("swap_object", "stariliad_electric_whip", "swap_whip")
        owner.AnimState:OverrideSymbol("whipline", "stariliad_electric_whip", "whipline")
    end
    owner.AnimState:Show("ARM_carry")
    owner.AnimState:Hide("ARM_normal")

    inst._on_owner_skill_change = function()
        OnOwnerSkillChange(inst, owner)
    end
    inst:ListenForEvent("blythe_skiller_skill_learned", inst._on_owner_skill_change, owner)

    OnOwnerSkillChange(inst, owner)
    AttachSparksToOwner(inst, owner)
    AttachSymbolsToOwner(inst, owner)
end

local function OnUnequip(inst, owner)
    owner.AnimState:Hide("ARM_carry")
    owner.AnimState:Show("ARM_normal")
    local skin_build = inst:GetSkinBuild()
    if skin_build ~= nil then
        owner:PushEvent("unequipskinneditem", inst:GetSkinName())
    end

    inst:RemoveEventCallback("blythe_skiller_skill_learned", inst._on_owner_skill_change, owner)

    OnOwnerSkillChange(inst, owner, true)
    DetachSparksFromOwner(inst, owner)
    DetachSymbolsFromOwner(inst, owner)
    KillLightningBallsLater(inst)
end

local function OnAttack(inst, attacker, target)
    SpawnAt("electrichitsparks", target):AlignToTarget(target, attacker, true)

    if attacker:HasTag("blythe_can_counter") then
        attacker.components.blythe_skill_parry:SetCanCounter(false)
        local init_offset = (target:GetPosition() - attacker:GetPosition()):GetNormalized()
        local offsets = { init_offset }

        if attacker.components.blythe_skiller and attacker.components.blythe_skiller:IsLearned("wide_beam") then
            table.insert(offsets, StarIliadMath.RotateVector3(init_offset, Vector3(0, 1, 0), -30))
            table.insert(offsets, StarIliadMath.RotateVector3(init_offset, Vector3(0, 1, 0), 30))
        end

        for _, offset in ipairs(offsets) do
            local offset2 = StarIliadMath.RotateVector3(offset, Vector3(0, 1, 0), GetRandomMinMax(-10, 10))

            local lightning_ball = SpawnAt("stariliad_electric_whip_lightning_ball", target)

            lightning_ball:SetUp(attacker, GetRandomMinMax(5, 8), offset2)
            -- table.insert(inst.lightning_balls, lightning_ball)
            inst.lightning_balls[lightning_ball] = true

            lightning_ball:ListenForEvent("onremove", function()
                inst.lightning_balls[lightning_ball] = nil
            end)
        end

        if attacker.SoundEmitter then
            attacker.SoundEmitter:PlaySound("dontstarve_DLC001/common/shocked")
        end
    end

    -- Test done
    -- client side:
    -- Hit duration: 	0.60000003129244	

    -- server side:
    -- predict:
    -- [00:03:46]: Hit duration: 	0.60000003129244	
    -- [00:03:47]: Hit duration: 	0.60000003129244	
    -- [00:03:47]: Hit duration: 	0.60000003129244	
    -- [00:03:48]: Hit duration: 	0.60000003129244	
    -- [00:03:48]: Hit duration: 	0.60000003129244	
    -- [00:03:49]: Hit duration: 	0.60000003129244	
    -- [00:03:50]: Hit duration: 	0.60000003129244	
    -- [00:03:50]: Hit duration: 	0.56666669622064	
    -- [00:03:51]: Hit duration: 	0.60000003129244	
    -- [00:03:51]: Hit duration: 	0.63333336636424	
    -- [00:03:52]: Hit duration: 	0.60000003129244	
    -- [00:03:53]: Hit duration: 	0.56666669622064	
    -- [00:03:53]: Hit duration: 	0.63333336636424	
    -- [00:03:54]: Hit duration: 	0.60000003129244	
    -- [00:03:54]: Hit duration: 	0.60000003129244	
    -- [00:03:55]: Hit duration: 	0.60000003129244	
    -- [00:03:56]: Hit duration: 	0.60000003129244	
    -- [00:03:56]: Hit duration: 	0.60000003129244	
    -- [00:03:57]: Hit duration: 	0.60000003129244	
    -- [00:03:57]: Hit duration: 	0.60000003129244	
    -- [00:03:58]: Hit duration: 	0.60000003129244	
    -- [00:03:59]: Hit duration: 	0.56666669622064	
    -- [00:03:59]: Hit duration: 	0.63333336636424	
    -- [00:04:00]: Hit duration: 	0.60000003129244	
    -- [00:04:00]: Hit duration: 	0.56666669622064	
    -- [00:04:01]: Hit duration: 	0.63333336636424	
    -- [00:04:02]: Hit duration: 	0.60000003129244	
    -- [00:04:02]: Hit duration: 	0.60000003129244	
    -- [00:04:03]: Hit duration: 	0.60000003129244	
    -- no predict:
    -- [00:04:42]: Hit duration: 	0.60000003129244	
    -- [00:04:43]: Hit duration: 	0.60000003129244	
    -- [00:04:44]: Hit duration: 	0.60000003129244	
    -- [00:04:44]: Hit duration: 	0.60000003129244	
    -- [00:04:45]: Hit duration: 	0.60000003129244	
    -- [00:04:45]: Hit duration: 	0.60000003129244	
    -- [00:04:46]: Hit duration: 	0.60000003129244	
    -- [00:04:47]: Hit duration: 	0.60000003129244	
    -- [00:04:47]: Hit duration: 	0.60000003129244	
    -- [00:04:48]: Hit duration: 	0.60000003129244	
    -- [00:04:48]: Hit duration: 	0.60000003129244	
    -- [00:04:49]: Hit duration: 	0.60000003129244	
    -- [00:04:50]: Hit duration: 	0.60000003129244	
    -- [00:04:50]: Hit duration: 	0.60000003129244	
    -- [00:04:51]: Hit duration: 	0.60000003129244	
    -- [00:04:51]: Hit duration: 	0.60000003129244	
    -- [00:04:52]: Hit duration: 	0.60000003129244	
    -- [00:04:53]: Hit duration: 	0.60000003129244
    -- if inst.last_hit_target_time ~= nil then
    --     print("Hit duration: ", GetTime() - inst.last_hit_target_time)
    -- end

    -- inst.last_hit_target_time = GetTime()
end

local function CalcBatteryChargeMult(inst, battery)
    local pct = inst.components.finiteuses:GetPercent()
    return math.clamp(1 - pct, 0, 1)
end

local function OnBatteryUsed(inst, battery, mult)
    local oldpct = inst.components.finiteuses:GetPercent()
    if oldpct >= 1 or mult <= 0 then
        return false, "CHARGE_FULL"
    end

    inst.components.finiteuses:SetPercent(math.clamp(oldpct + mult, 0, 1))

    local spawn_ent = inst.components.inventoryitem.owner or inst
    SpawnPrefab("electrichitsparks"):AlignToTarget(spawn_ent, battery, true)

    return true
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)

    inst.AnimState:SetBank("stariliad_electric_whip")
    inst.AnimState:SetBuild("stariliad_electric_whip")
    inst.AnimState:PlayAnimation("idle")

    inst:AddTag("whip")
    inst:AddTag("stariliad_electric_whip")

    MakeInventoryFloatable(inst, "med", nil, 0.9)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("weapon")
    inst.components.weapon:SetDamage(0)
    inst.components.weapon:SetRange(TUNING.STARILIAD_ELECTRIC_WHIP_RANGE)
    inst.components.weapon:SetOnAttack(OnAttack)
    inst.components.weapon:SetElectric(1.01, 0.5)

    inst:AddComponent("stariliad_spdamage_beam")
    inst.components.stariliad_spdamage_beam:SetBaseDamage(TUNING.STARILIAD_ELECTRIC_WHIP_DAMAGE)

    inst:AddComponent("planardamage")
    inst.components.planardamage:SetBaseDamage(0)

    inst:AddComponent("finiteuses")
    inst.components.finiteuses:SetMaxUses(TUNING.STARILIAD_ELECTRIC_WHIP_USES)
    inst.components.finiteuses:SetUses(TUNING.STARILIAD_ELECTRIC_WHIP_USES)
    inst.components.finiteuses:SetOnFinished(inst.Remove)

    inst:AddComponent("inspectable")

    inst:AddComponent("inventoryitem")
    -- StarIliadDebug.SetDebugInventoryImage(inst)
    inst.components.inventoryitem.imagename = "stariliad_electric_whip"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/stariliad_electric_whip.xml"

    inst:AddComponent("equippable")
    inst.components.equippable:SetOnEquip(OnEquip)
    inst.components.equippable:SetOnUnequip(OnUnequip)
    inst.components.equippable.restrictedtag = "blythe"

    inst:AddComponent("forgerepairable")
    inst.components.forgerepairable:SetRepairMaterial(FORGEMATERIALS.BLYTHE_BLASTER)
    inst.components.forgerepairable:SetOnRepaired(function()

    end)

    inst:AddComponent("batteryuser")
    inst.components.batteryuser:SetChargeMultFn(CalcBatteryChargeMult)
    inst.components.batteryuser:SetOnBatteryUsedFn(OnBatteryUsed)
    inst.components.batteryuser:SetAllowPartialCharge(true)

    inst.lightning_balls = {}

    MakeHauntableLaunch(inst)

    return inst
end

----------------------------------------------------------------------------------------------------------

local function LightningBallAoe(inst)
    if not (inst.attacker and inst.attacker:IsValid() and inst.attacker.components.combat) then
        return
    end

    local range = inst.components.weapon.hitrange
    local x, y, z = inst.Transform:GetWorldPosition()
    local ents = TheSim:FindEntities(x, y, z, range, { "_combat", "_health" }, { "FX", "INLIMBO" })
    for _, ent in ipairs(ents) do
        if ent:IsValid()
            and inst.attacker.components.combat:CanTarget(ent)
            and not inst.attacker.components.combat:IsAlly(ent)
            and (inst.victims[ent] == nil or GetTime() - inst.victims[ent] > 1) then
            -- targ, weapon, projectile, stimuli, instancemult, instrangeoverride, instpos
            inst.attacker.components.combat:DoAttack(ent, inst, nil, nil, nil, math.huge)
            inst.victims[ent] = GetTime()
        end
    end
end

local function LightningBallBlur(inst)
    local cur_pos = inst:GetPosition()
    if not inst.last_pos then
        inst.last_pos = cur_pos
        return
    end

    local delta = cur_pos - inst.last_pos
    if delta:Length() > 1 then
        SpawnAt("stariliad_electric_whip_lightning_ball", cur_pos):KillFX()
        inst.last_pos = cur_pos
    end
end

local function LightningBallStopChasing(inst)
    if inst.chasing_task then
        inst.chasing_task:Cancel()
        inst.chasing_task = nil
    end

    if inst.chasing_stop_task then
        inst.chasing_stop_task:Cancel()
        inst.chasing_stop_task = nil
    end

    inst.Physics:Stop()

    inst.restart_chasing_task = inst:DoTaskInTime(TUNING.STARILIAD_ELECTRIC_WHIP_LIGHTNING_BALL_STATIC_DURATION,
        inst.StartChasing)
end

local function LightningBallStartChasing(inst, init_offset)
    inst.victims = {}

    if not (inst.attacker and inst.attacker:IsValid()) or not inst:IsNear(inst.attacker, 40) then
        inst:KillFX()
        return
    end

    local chasing_target = nil

    if not init_offset then
        local x, y, z = inst.Transform:GetWorldPosition()
        local ents = TheSim:FindEntities(x, y, z, 20, { "_combat", "_health" }, { "FX", "INLIMBO" })
        for _, ent in ipairs(ents) do
            if ent:IsValid()
                and inst.attacker.components.combat:CanTarget(ent)
                and not inst.attacker.components.combat:IsAlly(ent) then
                chasing_target = ent
                break
            end
        end
    end

    local my_pos = inst:GetPosition()

    if init_offset then
        local pos = my_pos + init_offset
        inst:ForceFacePoint(pos)
    elseif chasing_target then
        local target_pos = chasing_target:GetPosition()
        local dist_to_target = (target_pos - my_pos):Length()

        if dist_to_target < inst.components.weapon.hitrange then
            inst.Transform:SetRotation(math.random(-180, 180))
        else
            inst:ForceFacePoint(target_pos)
        end
    else
        inst.Transform:SetRotation(math.random(-180, 180))
    end

    inst.chasing_task = inst:DoPeriodicTask(0, function()
        inst.Physics:SetMotorVel(TUNING.STARILIAD_ELECTRIC_WHIP_LIGHTNING_BALL_SPEED, 0, 0)
    end)
    inst.chasing_stop_task = inst:DoTaskInTime(TUNING.STARILIAD_ELECTRIC_WHIP_LIGHTNING_BALL_CHASING_DURATION,
        inst.StopChasing)
end

local function LightningBallSetUp(inst, attacker, duration, init_offset)
    inst.attacker = attacker

    inst.aoe_task = inst:DoPeriodicTask(0, LightningBallAoe)
    inst.blur_task = inst:DoPeriodicTask(0, LightningBallBlur)
    inst:StartChasing(init_offset)
    inst:DoTaskInTime(duration, inst.KillFX)
end

local function LightningBallKillFX(inst)
    inst.killing = true

    if inst.SoundEmitter:PlayingSound("loop") then
        inst.SoundEmitter:KillSound("loop")
    end

    inst.AnimState:PlayAnimation("decay")
    inst:ListenForEvent("animover", inst.Remove)
end


local function lightning_ball_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    inst.AnimState:SetBank("static_ball")
    inst.AnimState:SetBuild("static_ball")
    inst.AnimState:PlayAnimation("appear")
    inst.AnimState:PushAnimation("idle", true)

    inst.AnimState:SetLightOverride(1)

    inst.Transform:SetTwoFaced()

    inst:AddTag("FX")

    MakeProjectilePhysics(inst)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:AddComponent("weapon")
    inst.components.weapon:SetDamage(0)
    inst.components.weapon:SetRange(TUNING.STARILIAD_ELECTRIC_WHIP_LIGHTNING_BALL_RANGE)
    inst.components.weapon:SetElectric(1.01, 0.5)

    inst:AddComponent("stariliad_spdamage_beam")
    inst.components.stariliad_spdamage_beam:SetBaseDamage(TUNING.STARILIAD_ELECTRIC_WHIP_LIGHTNING_BALL_DAMAGE)

    inst:AddComponent("planardamage")
    inst.components.planardamage:SetBaseDamage(0)

    --------------------------------------------------------------------

    inst.victims = {}

    inst.SetUp = LightningBallSetUp
    inst.KillFX = LightningBallKillFX
    inst.StartChasing = LightningBallStartChasing
    inst.StopChasing = LightningBallStopChasing

    -- inst:ListenForEvent("animover", function()
    --     if inst.killing then
    --         if inst.AnimState:IsCurrentAnimation("idle") then
    --             inst.AnimState:PlayAnimation("decay")
    --             if inst.aoe_task then
    --                 inst.aoe_task:Cancel()
    --                 inst.aoe_task = nil
    --             end
    --         elseif inst.AnimState:IsCurrentAnimation("decay") then
    --             inst:Remove()
    --         end
    --     end
    -- end)


    inst:DoTaskInTime(0, function()
        if not inst.killing then
            inst.SoundEmitter:PlaySound("moonstorm/common/static_ball_contained/idle_LP", "loop")
        end
    end)

    return inst
end

----------------------------------------------------------------------------------------------------------

local function PlayRandomSparksAnimation(inst)
    -- inst.AnimState:PlayAnimation("sparks_" .. math.random(3))
    inst.AnimState:PlayAnimation("sparks_" .. math.random(2))
end

local function sparks_fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()


    inst.AnimState:SetBank("elec_hit_fx")
    inst.AnimState:SetBuild("elec_hit_fx")
    -- inst.AnimState:PlayAnimation("sparks_" .. math.random(3))
    PlayRandomSparksAnimation(inst)

    inst.AnimState:HideSymbol("sprk_1")
    inst.AnimState:HideSymbol("sprk_2")
    inst.AnimState:HideSymbol("glow")

    inst.AnimState:SetLightOverride(1)

    inst:AddTag("FX")


    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst.persists = false

    inst:ListenForEvent("animover", function()
        PlayRandomSparksAnimation(inst)
    end)

    inst:DoPeriodicTask(0, function()
        local num_frames = inst.AnimState:GetCurrentAnimationFrame()
        if num_frames >= 8 then
            PlayRandomSparksAnimation(inst)
        end
    end)

    return inst
end

----------------------------------------------------------------------------------------------------------

local function MakeSymbol(basename, index)
    local full_anim = basename .. "_" .. tostring(index)
    local function fn()
        local inst = CreateEntity()

        inst.entity:AddTransform()
        inst.entity:AddAnimState()
        inst.entity:AddNetwork()

        inst.AnimState:SetBank("stariliad_electric_whip")
        inst.AnimState:SetBuild("stariliad_electric_whip")
        inst.AnimState:PlayAnimation(full_anim)

        inst.AnimState:SetLightOverride(1)


        inst:AddTag("FX")

        inst.entity:SetPristine()

        if not TheWorld.ismastersim then
            return inst
        end

        inst.persists = false

        inst:AddComponent("highlightchild")

        return inst
    end

    return Prefab("stariliad_electric_whip_symbol_" .. full_anim, fn, assets)
end

local symbol_prefabs = {}

for _, v in ipairs(SYMBOL_INDICES_1) do
    table.insert(symbol_prefabs, MakeSymbol("swap_whip_elec", v))
end

for _, v in ipairs(SYMBOL_INDICES_2) do
    table.insert(symbol_prefabs, MakeSymbol("whipline_elec", v))
end

return Prefab("stariliad_electric_whip", fn, assets),
    Prefab("stariliad_electric_whip_sparks", sparks_fn, assets),
    Prefab("stariliad_electric_whip_lightning_ball", lightning_ball_fn, assets),
    unpack(symbol_prefabs)
