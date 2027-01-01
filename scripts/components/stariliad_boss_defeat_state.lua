-- 与 TheShard:GetShardId()、SHARDID 使用同一类型。
-- Shard RPC 的 sender 有时是数字，写入前对齐成这个官方类型。
local function ToOfficialShardId(shardid)
    local official = TheShard:GetShardId()
    if shardid == nil or shardid == official then
        return official
    end
    if type(shardid) == type(official) then
        return shardid
    end
    if type(official) == "string" then
        return tostring(shardid)
    end
    if type(official) == "number" then
        return tonumber(shardid) or shardid
    end
    return shardid
end

local StarIliadBossDefeatState = Class(function(self, inst)
    self.inst = inst
    -- [boss_prefab] = { shardid = TheShard:GetShardId() 的返回值 }
    self.records = {}

    self._sync = net_string(inst.GUID, "stariliad_boss_defeat_state._sync", "stariliad_bossdefeatstatedirty")

    if not TheWorld.ismastershard then
        inst:ListenForEvent("stariliad_bossdefeatstatedirty", function()
            self:OnSyncDirty()
        end)
        inst:DoTaskInTime(0, function()
            self:OnSyncDirty()
        end)
    end
end)

function StarIliadBossDefeatState:ApplyDefeat(boss_prefab, shardid)
    if not TheWorld.ismastershard or type(boss_prefab) ~= "string" or self.records[boss_prefab] ~= nil then
        return
    end

    shardid = ToOfficialShardId(shardid)
    self.records[boss_prefab] = { shardid = shardid }

    print("Print records in ApplyDefeat()")
    self:PrintRecords()

    self:Resync()
    TheWorld:PushEvent("stariliad_boss_defeat_state_changed", {
        boss = boss_prefab,
        shardid = shardid,
        records = self.records,
    })
end

function StarIliadBossDefeatState:IsDefeated(boss_prefab)
    return self.records[boss_prefab] ~= nil
end

function StarIliadBossDefeatState:GetShardId(boss_prefab)
    local record = self.records[boss_prefab]
    return record ~= nil and record.shardid or nil
end

function StarIliadBossDefeatState:Resync()
    if not TheWorld.ismastershard then
        return
    end

    local raw = json.encode(self.records)
    if type(raw) ~= "string" then
        return
    end

    -- set_local 后再 set，下一次 set 一定会标脏。
    -- 晚连上的世界读不到连接之前已经写好的值。
    self._sync:set_local("")
    self._sync:set(raw)
end

function StarIliadBossDefeatState:OnSyncDirty()
    local raw = self._sync:value()
    if raw == nil or raw == "" or raw == self._last_raw then
        return
    end

    local ok, decoded = pcall(json.decode, raw)
    if not ok or type(decoded) ~= "table" then
        return
    end

    local old = self.records
    self.records = decoded
    self._last_raw = raw

    for boss_prefab, record in pairs(decoded) do
        if old[boss_prefab] == nil then
            TheWorld:PushEvent("stariliad_boss_defeat_state_changed", {
                boss = boss_prefab,
                shardid = record.shardid,
                records = self.records,
            })
        end
    end

    print("Print records in OnSyncDirty()")
    self:PrintRecords()
end

function StarIliadBossDefeatState:PrintRecords()
    print("Stariliad boss defeat state records:")
    for boss_prefab, record in pairs(self.records) do
        print(string.format(" [%s] shardid: %s", boss_prefab, tostring(record.shardid)))
    end
end

function StarIliadBossDefeatState:OnSave()
    if not TheWorld.ismastershard then
        return nil
    end
    return { records = self.records }
end

function StarIliadBossDefeatState:OnLoad(data)
    if not TheWorld.ismastershard or data == nil or type(data.records) ~= "table" then
        return
    end
    self.records = data.records

    print("Print records in OnLoad()")
    self:PrintRecords()

    self:Resync()
end

-- dumptable(TheWorld.shard.components.stariliad_boss_defeat_state.records)
-- TheWorld.shard.components.stariliad_boss_defeat_state:PrintRecords()
-- print(TheWorld.shard.components.stariliad_boss_defeat_state:IsDefeated("stariliad_boss_ashley"))
return StarIliadBossDefeatState
