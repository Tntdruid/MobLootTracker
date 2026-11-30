-- MobLootTracker.lua

MobLootTracker = LibStub("AceAddon-3.0"):NewAddon(
    "MobLootTracker",
    "AceConsole-3.0",
    "AceEvent-3.0",
    "AceHook-3.0"
)

local AceDB = LibStub("AceDB-3.0")

---------------------------------------------------------
-- SKINNING TARGET MATERIALS (Vanilla + BC + WotLK)
---------------------------------------------------------
local SKINNING_ITEMS = {
    -- Classic / vanilla skinning materials
    [783]=true,[2318]=true,[2319]=true,[2934]=true,[4231]=true,[4232]=true,[4233]=true,[4234]=true,[4235]=true,
    [4304]=true,[4461]=true,[6470]=true,[6471]=true,[7286]=true,[7287]=true,[7392]=true,
    [8167]=true,[8169]=true,[8170]=true,[8171]=true,[8172]=true,

    -- Burning Crusade
    [21887]=true,[25649]=true,[25700]=true,[25707]=true,[25708]=true,[25703]=true,[25702]=true,
    [23248]=true,[25421]=true,[25420]=true,

    -- WotLK
    [33568]=true,[33567]=true,[38557]=true,[38558]=true,[38561]=true,[44128]=true,
    [52976]=true,[52977]=true,[52978]=true,[52979]=true,[52980]=true,
}

function MobLootTracker:IsSkinningItem(itemID)
    return itemID and SKINNING_ITEMS[itemID] == true
end

function MobLootTracker:IsQuestItem(itemID)
    if not itemID or not GetItemInfo then
        return false
    end

    local itemType = select(6, GetItemInfo(itemID))
    return itemType == "Quest" or (ITEM_CLASS_QUEST and itemType == ITEM_CLASS_QUEST)
end

-- Gathering spells that open a corpse loot window (Skinning, Herb Gathering, Mining).
-- Everything looted right after one of these casts is profession loot, whatever the item is.
local GATHER_SPELL_IDS = { 8613, 2366, 2575 }
local gatherSpellNames = nil

function MobLootTracker:IsGatherSpell(spellName)
    if not spellName then
        return false
    end
    if not gatherSpellNames then
        gatherSpellNames = {}
        for _, spellID in ipairs(GATHER_SPELL_IDS) do
            local name = GetSpellInfo and GetSpellInfo(spellID)
            if name then
                gatherSpellNames[name] = true
            end
        end
    end
    return gatherSpellNames[spellName] == true
end

function MobLootTracker:GetLootCategory(itemID, fromGathering)
    -- Only loot from a gathering cast on a corpse is skinning loot. A leather that drops
    -- as normal corpse loot stays a regular drop.
    if fromGathering then
        if not self:GetSetting("enableSkinning") then
            return nil
        end
        return "skinning"
    end
    if self:IsQuestItem(itemID) and self:GetSetting("enableQuestItems") then
        return "quest"
    end
    return "loot"
end

-- Skinning rates are per skin, not per kill: not every kill gets skinned.
-- Falls back to kills for NPCs that have no recorded skins.
function MobLootTracker:GetSkinCount(npcData)
    local skins = npcData and tonumber(npcData.skins) or 0
    if skins > 0 then
        return skins
    end
    return npcData and tonumber(npcData.kills) or 0
end

-- Older data has skinning counts but no skin counter. Each skin normally yields one
-- leather/hide, so the sum of the existing skinning counts (capped at kills) is the estimate.
function MobLootTracker:MigrateSkinCounts(db)
    local migrated = 0
    for _, npcData in pairs(db or {}) do
        if type(npcData) == "table" and npcData.skins == nil and npcData.skinning and next(npcData.skinning) then
            local total = 0
            for _, itemData in pairs(npcData.skinning) do
                total = total + (tonumber(itemData.count) or 0)
            end
            local kills = tonumber(npcData.kills) or 0
            if kills > 0 and total > kills then
                total = kills
            end
            npcData.skins = total
            migrated = migrated + 1
        end
    end
    return migrated
end

-- Quest items only drop while their objective is active, so their rate is based on
-- kills made while the item was still needed. Items tracked before this existed
-- (no eligible counter yet) fall back to all kills.
function MobLootTracker:GetQuestRateBasis(npcData, itemData)
    local eligible = tonumber(itemData and itemData.eligible) or 0
    if eligible > 0 then
        return tonumber(itemData.eligibleCount) or 0, eligible
    end
    return tonumber(itemData and itemData.count) or 0, npcData and tonumber(npcData.kills) or 0
end

-- Names of quest items the player still needs, read from the quest log objectives
-- ("Item Name: 3/8"). Finished objectives are skipped because the item no longer drops.
function MobLootTracker:GetNeededQuestItemNames()
    local needed = {}
    if not GetNumQuestLogEntries or not GetQuestLogLeaderBoard or not GetNumQuestLeaderBoards then
        return needed
    end

    for questIndex = 1, (GetNumQuestLogEntries() or 0) do
        local isHeader = select(5, GetQuestLogTitle(questIndex))
        if not isHeader then
            for objective = 1, (GetNumQuestLeaderBoards(questIndex) or 0) do
                local text, objectiveType, finished = GetQuestLogLeaderBoard(objective, questIndex)
                if objectiveType == "item" and not finished and text then
                    local name = text:match("^(.-):%s*%d+%s*/%s*%d+")
                    if name and name ~= "" then
                        needed[name] = true
                    end
                end
            end
        end
    end
    return needed
end

function MobLootTracker:CountEligibleQuestKill(npcData)
    if not npcData or not npcData.quest or not next(npcData.quest) then
        return
    end

    local needed = self:GetNeededQuestItemNames()
    if not next(needed) then
        return
    end

    for itemID, itemData in pairs(npcData.quest) do
        local name = GetItemInfo(itemID)
        if name and needed[name] then
            if itemData.eligible == nil then
                itemData.eligibleCount = 0
            end
            itemData.eligible = (itemData.eligible or 0) + 1
        end
    end
end

---------------------------------------------------------
-- ITEM CACHE
-- GetItemInfo returns nil for items the client has not seen this session.
-- Setting a hidden tooltip to the item link asks the server for the data;
-- 3.3.5a has no GET_ITEM_INFO_RECEIVED event, so arrivals are polled.
---------------------------------------------------------
local ITEM_QUERIES_PER_TICK = 3
local ITEM_QUERY_INTERVAL = 0.1
local ITEM_QUERY_TIMEOUT = 10
local ITEM_QUERY_RETRY_DELAY = 60

local itemQueryTooltip = nil
local itemQueryQueue = {}
local itemQueryQueued = {}
local itemQueryWaiting = {}
local itemQueryFailedAt = {}
local itemQueryFrame = CreateFrame("Frame")
itemQueryFrame:Hide()

local function SendItemQuery(itemID)
    if not itemQueryTooltip then
        itemQueryTooltip = CreateFrame("GameTooltip", "MobLootTrackerItemQueryTooltip", UIParent, "GameTooltipTemplate")
    end
    itemQueryTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    itemQueryTooltip:SetHyperlink("item:" .. itemID .. ":0:0:0:0:0:0:0")
    itemQueryTooltip:Hide()
end

local elapsedSinceQuery = 0
itemQueryFrame:SetScript("OnUpdate", function(frame, elapsed)
    elapsedSinceQuery = elapsedSinceQuery + elapsed
    if elapsedSinceQuery < ITEM_QUERY_INTERVAL then
        return
    end
    elapsedSinceQuery = 0

    local now = GetTime()
    local received = false

    for itemID, sentAt in pairs(itemQueryWaiting) do
        if GetItemInfo(itemID) then
            itemQueryWaiting[itemID] = nil
            received = true
        elseif now - sentAt > ITEM_QUERY_TIMEOUT then
            itemQueryWaiting[itemID] = nil
            itemQueryFailedAt[itemID] = now
        end
    end

    local sent = 0
    while sent < ITEM_QUERIES_PER_TICK and #itemQueryQueue > 0 do
        local itemID = table.remove(itemQueryQueue, 1)
        itemQueryQueued[itemID] = nil
        if GetItemInfo(itemID) then
            received = true
        else
            SendItemQuery(itemID)
            itemQueryWaiting[itemID] = now
            sent = sent + 1
        end
    end

    if received then
        MobLootTracker:OnItemInfoReceived()
    end

    if #itemQueryQueue == 0 and not next(itemQueryWaiting) then
        frame:Hide()
    end
end)

function MobLootTracker:RequestItemInfo(itemID)
    itemID = tonumber(itemID)
    if not itemID or itemQueryQueued[itemID] or itemQueryWaiting[itemID] or GetItemInfo(itemID) then
        return
    end
    local failedAt = itemQueryFailedAt[itemID]
    if failedAt and GetTime() - failedAt < ITEM_QUERY_RETRY_DELAY then
        return
    end

    itemQueryQueued[itemID] = true
    itemQueryQueue[#itemQueryQueue + 1] = itemID
    itemQueryFrame:Show()
end

-- Returns the item name and quality, or nil while the item is being fetched from the server.
function MobLootTracker:GetItemName(itemID)
    local name, _, quality = GetItemInfo(itemID)
    if name then
        return name, quality
    end
    self:RequestItemInfo(itemID)
    return nil
end

function MobLootTracker:GetItemDisplayName(itemID)
    local name, quality = self:GetItemName(itemID)
    if not name then
        return "|cff999999" .. string.format(self.L["Item %d (loading...)"], itemID) .. "|r"
    end
    local color = GetItemQualityColor and select(4, GetItemQualityColor(quality or 1)) or "|cffffffff"
    return (color or "|cffffffff") .. name .. "|r"
end

function MobLootTracker:PrefetchItemInfo()
    for _, npcData in pairs(self:GetDB()) do
        if type(npcData) == "table" then
            for _, bucketName in ipairs({ "items", "skinning", "quest" }) do
                for itemID in pairs(npcData[bucketName] or {}) do
                    self:RequestItemInfo(itemID)
                end
            end
        end
    end
end

-- Rebuild what is on screen once missing item names have arrived.
function MobLootTracker:OnItemInfoReceived()
    if GameTooltip and GameTooltip:IsShown() then
        local _, unit = GameTooltip:GetUnit()
        if unit and UnitExists(unit) then
            GameTooltip:SetUnit(unit)
        end
    end

    if self.RefreshGUIItemNames then
        self:RefreshGUIItemNames()
    end
end

function MobLootTracker:FormatMoney(copper)
    local totalCopper = math.max(0, math.floor(tonumber(copper) or 0))
    local gold = math.floor(totalCopper / 10000)
    local silver = math.floor((totalCopper % 10000) / 100)
    local remainingCopper = totalCopper % 100
    local parts = {}

    if gold > 0 then
        parts[#parts + 1] = gold .. "g"
    end
    if silver > 0 then
        parts[#parts + 1] = silver .. "s"
    end
    if remainingCopper > 0 or #parts == 0 then
        parts[#parts + 1] = remainingCopper .. "c"
    end

    return table.concat(parts, " ")
end

---------------------------------------------------------
-- SAFE SAVEDVARIABLES BOOTSTRAP
---------------------------------------------------------
MobLootTrackerDB = MobLootTrackerDB or {}

---------------------------------------------------------
-- ACEDB DEFAULTS
---------------------------------------------------------
local defaults = {
    profile = {
        debugMode      = false,
        showNPCID      = false,
        showMobName    = false,
        maxItemSources = 8,
        enableSkinning = true,
        enableQuestItems = true,
        language = "en",
    },
    global = {
        MobLootDB = {},
        minimap = { hide = false, minimapPos = 220 },
    },
}

---------------------------------------------------------
-- SAFE DB ACCESS
---------------------------------------------------------
local function SafeDB()
    if MobLootTracker and MobLootTracker.db and MobLootTracker.db.global and MobLootTracker.db.global.MobLootDB then
        return MobLootTracker.db.global.MobLootDB
    end
    if MobLootTrackerDB and MobLootTrackerDB.global and MobLootTrackerDB.global.MobLootDB then
        return MobLootTrackerDB.global.MobLootDB
    end
    return nil
end

function MobLootTracker:GetDB()
    return SafeDB() or {}
end

function MobLootTracker:GetSetting(key)
    if self.db and self.db.profile then
        return self.db.profile[key]
    end
end

function MobLootTracker:SetSetting(key, val)
    if self.db and self.db.profile then
        self.db.profile[key] = val
    end
end

function MobLootTracker:RepairLootCategories()
    local db = SafeDB()
    if not db then
        return 0
    end

    local movedCount = 0
    for _, npcData in pairs(db) do
        if type(npcData) == "table" and npcData.items then
            for itemID, itemData in pairs(npcData.items) do
                local numericItemID = tonumber(itemID)
                if numericItemID and self:IsSkinningItem(numericItemID) then
                    npcData.skinning = npcData.skinning or {}
                    local skinningData = npcData.skinning[numericItemID]
                    if not skinningData then
                        skinningData = { count = 0 }
                        npcData.skinning[numericItemID] = skinningData
                    end
                    skinningData.count = (skinningData.count or 0) + (itemData.count or 0)
                    npcData.items[itemID] = nil
                    movedCount = movedCount + 1
                end
            end
        end
    end

    return movedCount
end

---------------------------------------------------------
-- GUID → NPCID (AzerothCore F1xx format)
---------------------------------------------------------
local function ResolveNPCIDFromGUID(guid)
    if not guid then return nil end

    if type(guid) == "number" then
        return guid > 0 and guid or nil
    end

    if type(guid) ~= "string" then
        return nil
    end

    if guid:match("^%d+$") then
        local id = tonumber(guid)
        return id and id > 0 and id or nil
    end

    local entryHex = guid:match("^0xF130(%x%x%x%x%x%x)")
    if entryHex then
        return tonumber(entryHex, 16)
    end

    return nil
end

local function ExtractMobGUIDFromEvent(info)
    if not info then
        return nil
    end

    for i = 1, #info do
        local value = info[i]
        if type(value) == "number" and value > 0 then
            return value
        end

        if type(value) == "string" then
            if value:match("^0x") or value:match("^%d+$") then
                return value
            end
        end
    end

    return nil
end

---------------------------------------------------------
-- INITIALIZE
---------------------------------------------------------
function MobLootTracker:OnInitialize()
    self.db = AceDB:New("MobLootTrackerDB", defaults, true)

    self.db.global = self.db.global or {}
    self.db.global.MobLootDB = self.db.global.MobLootDB or {}
    self.db.profile = self.db.profile or {}

    self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    self:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    self:RegisterEvent("LOOT_OPENED")
    self:RegisterEvent("LOOT_CLOSED")
    self:RegisterEvent("PLAYER_MONEY")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    self:RegisterChatCommand("mlt", "ShowGUI")
    self:RegisterChatCommand("mltfixloot", "RepairLootCommand")
    self:RegisterChatCommand("mltdelete", "DeleteNPCCommand")

    -- RepairLootCategories is list-based, so it only runs on demand (/mltfixloot):
    -- at login it would move genuine leather drops into skinning every time.
    self:MigrateSkinCounts(SafeDB())
    self:RepairMissingKills()

    self:Print(self.L["MobLootTracker loaded."])
end

function MobLootTracker:OnEnable()
    -- Fetch names of tracked items the client has not cached yet, so tooltips show names.
    self:PrefetchItemInfo()
end

function MobLootTracker:RepairLootCommand()
    local movedCount = self:RepairLootCategories()
    self:Print(string.format(self.L["Loot categories repaired: %d item entries moved to Skinning."], movedCount))
end

function MobLootTracker:DeleteNPCCommand(input)
    local npcIDText, confirmation = tostring(input or ""):match("^%s*(%d+)%s*(%S*)%s*$")
    local npcID = tonumber(npcIDText)
    if not npcID or npcID < 1 then
        self:Print(self.L["Usage: /mltdelete <NPC ID> [confirm]"])
        return
    end

    local db = SafeDB()
    if not db then
        self:Print(self.L["NPC database is unavailable."])
        return
    end

    local npcData = db[npcID] or db[npcIDText]
    if not npcData then
        self:Print(string.format(self.L["No saved data found for NPC ID %d."], npcID))
        return
    end

    local npcName = type(npcData) == "table" and npcData.name or nil
    if confirmation ~= "confirm" then
        self:Print(string.format(self.L["This will delete all saved data for %s (ID %d)."], npcName or "NPC", npcID))
        self:Print(string.format(self.L["Run /mltdelete %d confirm to confirm."], npcID))
        return
    end

    db[npcID] = nil
    db[npcIDText] = nil
    self:Print(string.format(self.L["Deleted saved data for %s (ID %d)."], npcName or "NPC", npcID))
end

---------------------------------------------------------
-- KILL TRACKING
---------------------------------------------------------
local processedDeaths = {}
local lootGenerationByGUID = {}

-- A death older than this belongs to an earlier life of a respawned mob with the same
-- GUID. It matches how long looted items are remembered for duplicate checks.
local CORPSE_LIFETIME = 600

local function IsPlaceholderName(npcData, npcID)
    return not npcData.name or npcData.name == "" or npcData.name == ("NPC " .. npcID)
end

local function RecordKill(npcID, guid, name)
    local now = GetTime()
    processedDeaths[guid] = now
    lootGenerationByGUID[guid] = (lootGenerationByGUID[guid] or 0) + 1

    local db = SafeDB()
    if not db then
        return
    end

    db[npcID] = db[npcID] or {
        kills = 0,
        items = {},
        skinning = {},
        quest = {},
        zones = {},
    }
    local npcData = db[npcID]
    if name and name ~= "" then
        npcData.name = name
    else
        npcData.name = npcData.name or ("NPC " .. npcID)
    end
    npcData.kills = (npcData.kills or 0) + 1
    MobLootTracker:CountEligibleQuestKill(npcData)
end

-- Entries created from loot alone have looted items but no kills. Each item is counted
-- once per corpse, so the highest item count is a safe lower bound for the kills.
function MobLootTracker:RepairMissingKills()
    local repaired = 0
    for _, npcData in pairs(SafeDB() or {}) do
        if type(npcData) == "table" then
            local minimum = 0
            for _, bucketName in ipairs({ "items", "quest" }) do
                for _, itemData in pairs(npcData[bucketName] or {}) do
                    minimum = math.max(minimum, tonumber(itemData.count) or 0)
                end
            end
            if (tonumber(npcData.kills) or 0) < minimum then
                npcData.kills = minimum
                repaired = repaired + 1
            end
        end
    end
    return repaired
end

local function IsPlayerOrGroupMemberGUID(guid)
    if not guid then
        return false
    end

    if guid == UnitGUID("player") or guid == UnitGUID("pet") then
        return true
    end

    local raidMemberCount = GetNumRaidMembers and GetNumRaidMembers() or 0
    for i = 1, raidMemberCount do
        if guid == UnitGUID("raid" .. i) or guid == UnitGUID("raid" .. i .. "pet") then
            return true
        end
    end

    local partyMemberCount = GetNumPartyMembers and GetNumPartyMembers() or 0
    for i = 1, partyMemberCount do
        if guid == UnitGUID("party" .. i) or guid == UnitGUID("party" .. i .. "pet") then
            return true
        end
    end

    return false
end

-- Combat log affiliation bits: the source is the player, a party member or a raid
-- member, or something they own or control (pets, totems, guardians).
local AFFILIATION_GROUP = 0x00000007

-- NPC GUID -> last time the player or their group hit it. UNIT_DIED has no source on
-- 3.3.5a, so a death only counts as a kill for mobs the group was fighting.
local engagedNPCs = {}
local ENGAGE_TIMEOUT = 300
local nextEngagePrune = 0

local function IsGroupSource(srcGUID, srcFlags)
    if srcFlags and bit and bit.band(srcFlags, AFFILIATION_GROUP) ~= 0 then
        return true
    end
    return IsPlayerOrGroupMemberGUID(srcGUID)
end

local function PruneEngagedNPCs(now)
    if now < nextEngagePrune then
        return
    end
    nextEngagePrune = now + 60
    for guid, t in pairs(engagedNPCs) do
        if now - t > ENGAGE_TIMEOUT then
            engagedNPCs[guid] = nil
        end
    end
end

local KILL_EVENTS = {
    PARTY_KILL = true,
    SPELL_INSTAKILL = true,
}

function MobLootTracker:COMBAT_LOG_EVENT_UNFILTERED(_, ...)
    local info
    if _G.CombatLogGetCurrentEventInfo then
        info = { _G.CombatLogGetCurrentEventInfo() }
    else
        info = { ... }
    end

    local subEvent = info[2]
    if not subEvent then
        return
    end

    local srcGUID, srcFlags, dstGUID, dstName
    if _G.CombatLogGetCurrentEventInfo then
        srcGUID, srcFlags, dstGUID, dstName = info[4], info[6], info[8], info[9]
    else
        -- 3.3.5a signature: timestamp, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags
        srcGUID, srcFlags, dstGUID, dstName = info[3], info[5], info[6], info[7]
    end

    if not dstGUID then
        return
    end

    local npcID = ResolveNPCIDFromGUID(dstGUID)
    if not npcID then
        return
    end

    local now = GetTime()
    local fromGroup = IsGroupSource(srcGUID, srcFlags)

    local isKill = false
    if subEvent == "UNIT_DIED" then
        -- No source: count it only when the group was fighting this mob.
        local engagedAt = engagedNPCs[dstGUID]
        isKill = engagedAt ~= nil and (now - engagedAt) <= ENGAGE_TIMEOUT
    elseif KILL_EVENTS[subEvent] then
        isKill = fromGroup
    elseif fromGroup and (subEvent:find("_DAMAGE$") or subEvent:find("_MISSED$")) then
        -- Only attacks mark a mob as engaged; healing or buffing a friendly NPC does not.
        engagedNPCs[dstGUID] = now
        PruneEngagedNPCs(now)
        return
    end

    if not isKill then
        return
    end

    -- PARTY_KILL and UNIT_DIED both arrive for the same death; count it once.
    engagedNPCs[dstGUID] = nil
    if processedDeaths[dstGUID] and (now - processedDeaths[dstGUID]) < 5 then
        return
    end

    -- Name comes from the combat log (the actual victim), never from target/mouseover.
    -- Overwriting also heals names that were saved wrongly by older versions.
    RecordKill(npcID, dstGUID, dstName)
end

---------------------------------------------------------
-- LOOT TRACKING
-- 3.3.5a has no GetLootSourceInfo / GetLootMoney, so the loot source
-- is the dead mob under the mouse cursor. Nodes, chests, fishing and
-- pickpocketing never match that, so they are ignored.
---------------------------------------------------------
local function EnsureLootNPCData(db, npcID)
    db[npcID] = db[npcID] or {
        kills    = 0,
        items    = {},
        skinning = {},
        quest    = {},
        zones    = {},
    }

    local npcData = db[npcID]
    npcData.items = npcData.items or {}
    npcData.skinning = npcData.skinning or {}
    npcData.quest = npcData.quest or {}
    npcData.zones = npcData.zones or {}
    npcData.name = npcData.name or ("NPC " .. npcID)
    npcData.zones[GetZoneText() or "Unknown Zone"] = true
    return npcData
end

local lastHoveredCorpseGUID = nil
local lastHoveredCorpseName = nil
local lastHoveredCorpseTime = 0

function MobLootTracker:UPDATE_MOUSEOVER_UNIT()
    if not UnitExists("mouseover") or not UnitIsDead("mouseover") then
        return
    end

    local guid = UnitGUID("mouseover")
    if ResolveNPCIDFromGUID(guid) then
        lastHoveredCorpseGUID = guid
        lastHoveredCorpseName = UnitName("mouseover")
        lastHoveredCorpseTime = GetTime()
    end
end

local function GetLootCorpse()
    if UnitExists("mouseover") and UnitIsDead("mouseover") then
        local guid = UnitGUID("mouseover")
        local npcID = ResolveNPCIDFromGUID(guid)
        if npcID then
            return npcID, guid, UnitName("mouseover")
        end
    end

    if lastHoveredCorpseGUID and (GetTime() - lastHoveredCorpseTime) <= 5 then
        local npcID = ResolveNPCIDFromGUID(lastHoveredCorpseGUID)
        if npcID then
            return npcID, lastHoveredCorpseGUID, lastHoveredCorpseName
        end
    end

    return nil
end

-- corpseGUID:itemID -> time counted. Prevents double counting when a corpse is reopened.
local countedLoot = {}
local countedLootSize = 0
local nextCountedLootPrune = 0
local pendingMoney = nil
local lastGatherCastTime = nil

function MobLootTracker:UNIT_SPELLCAST_SUCCEEDED(_, unit, spellName)
    if unit == "player" and self:IsGatherSpell(spellName) then
        lastGatherCastTime = GetTime()
    end
end

local function PruneCountedLoot()
    local now = GetTime()
    if countedLootSize < 500 and now < nextCountedLootPrune then
        return
    end
    nextCountedLootPrune = now + 60
    countedLootSize = 0
    for key, t in pairs(countedLoot) do
        if now - t > 600 then
            countedLoot[key] = nil
        else
            countedLootSize = countedLootSize + 1
        end
    end
end

function MobLootTracker:LOOT_OPENED()
    pendingMoney = nil

    local db = SafeDB()
    if not db then
        return
    end

    if IsFishingLoot and IsFishingLoot() then
        return
    end

    local npcID, guid, corpseName = GetLootCorpse()
    if not npcID then
        if self:GetSetting("debugMode") then
            self:Print("Loot ignored: no dead mob under the mouse (node/chest/fishing?).")
        end
        return
    end

    local now = GetTime()
    local fromGathering = lastGatherCastTime ~= nil and (now - lastGatherCastTime) <= 3
    lastGatherCastTime = nil

    -- Looting a corpse means you took part in the kill, even when the combat log did not
    -- report it (killing blow by a pet, totem or guardian). Gathering is excluded, because
    -- you can skin, mine or gather corpses other players killed.
    local deathAt = processedDeaths[guid]
    if not fromGathering and (not deathAt or now - deathAt > CORPSE_LIFETIME) then
        if self:GetSetting("debugMode") then
            self:Print("Kill not seen in the combat log; counted from loot.")
        end
        RecordKill(npcID, guid, corpseName)
    end

    local npcData = EnsureLootNPCData(db, npcID)
    if corpseName and corpseName ~= "" and IsPlaceholderName(npcData, npcID) then
        npcData.name = corpseName
    end
    local seenNow = {}
    local hasCoin = false
    local debugMode = self:GetSetting("debugMode")

    for slot = 1, GetNumLootItems() do
        if LootSlotIsCoin and LootSlotIsCoin(slot) then
            hasCoin = true
            if debugMode then
                self:Print("Loot slot " .. slot .. ": currency")
            end
        else
            local link = GetLootSlotLink(slot)
            local itemID = link and tonumber(link:match("item:(%d+)"))
            if debugMode then
                self:Print("Loot slot " .. slot .. ": " .. (itemID and ("item ID " .. itemID) or "item link unavailable or unparsed"))
            end
            if itemID then
                local generation = lootGenerationByGUID[guid] or 0
                local key = guid .. ":" .. generation .. ":" .. (fromGathering and "gather:" or "") .. itemID
                local duplicate = countedLoot[key] and not seenNow[key]
                local category = self:GetLootCategory(itemID, fromGathering)
                if debugMode then
                    local outcome = (duplicate and "duplicate skipped")
                        or (category and ("recorded as " .. category))
                        or "ignored (skinning tracking disabled)"
                    self:Print("Loot item " .. itemID .. ": " .. outcome)
                end
                if not duplicate and category then
                    seenNow[key] = true

                    local bucket = (category == "skinning" and npcData.skinning)
                        or (category == "quest" and npcData.quest)
                        or npcData.items

                    local isNewEntry = bucket[itemID] == nil
                    bucket[itemID] = bucket[itemID] or { count = 0 }
                    bucket[itemID].count = bucket[itemID].count + 1

                    if category == "quest" then
                        local questData = bucket[itemID]
                        if isNewEntry then
                            -- First drop: the kill came before the item was known for this NPC.
                            questData.eligible = 1
                            questData.eligibleCount = 1
                        elseif questData.eligible ~= nil then
                            questData.eligibleCount = (questData.eligibleCount or 0) + 1
                            if questData.eligibleCount > questData.eligible then
                                questData.eligible = questData.eligibleCount
                            end
                        end
                    end

                    if category == "skinning" then
                        local skinKey = guid .. ":" .. generation .. ":skinned"
                        if not countedLoot[skinKey] then
                            countedLoot[skinKey] = now
                            countedLootSize = countedLootSize + 1
                            npcData.skins = (npcData.skins or 0) + 1
                        end
                    end
                end
            end
        end
    end

    for key in pairs(seenNow) do
        if not countedLoot[key] then
            countedLootSize = countedLootSize + 1
        end
        countedLoot[key] = now
    end
    PruneCountedLoot()

    if hasCoin then
        pendingMoney = { npcID = npcID, before = GetMoney(), open = true }
    end

    if self:GetSetting("debugMode") then
        self:Print("Loot attributed to " .. tostring(npcData.name) .. " (ID " .. npcID .. ").")
    end
end

function MobLootTracker:LOOT_CLOSED()
    if pendingMoney then
        pendingMoney.open = false
        pendingMoney.closedAt = GetTime()
    end
end

-- Money is picked up either while the loot window is open or right after it closes (autoloot).
function MobLootTracker:PLAYER_MONEY()
    local p = pendingMoney
    if not p then
        return
    end

    if not p.open and (GetTime() - (p.closedAt or 0)) > 2 then
        pendingMoney = nil
        return
    end

    local delta = GetMoney() - p.before
    pendingMoney = nil

    if delta > 0 then
        local db = SafeDB()
        if db and db[p.npcID] then
            db[p.npcID].money = (db[p.npcID].money or 0) + delta
        end
    end
end

---------------------------------------------------------
-- SIMPLE GUI
---------------------------------------------------------
function MobLootTracker:ShowGUI()
    local db = SafeDB()
    local count = 0
    for _ in pairs(db) do count = count + 1 end

    self:Print("MobLootTracker: tracked NPCs: " .. count)
    self:Print("Hover NPCs or items to view tracked loot and skinning data.")
end
