-- MobLootTrackerOptions.lua – AceConfig + AceGUI options panel

local MobLootTracker = LibStub("AceAddon-3.0"):GetAddon("MobLootTracker")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local L = MobLootTracker.L

-- AceConfig reads names through functions, so a language switch shows up at once.
local function T(key)
    return function() return L[key] end
end

---------------------------------------------------------
-- Options table (AceConfig)
---------------------------------------------------------
local options = {
    type = "group",
    name = "MobLootTracker",
    args = {

        general = {
            type = "group",
            name = T("General"),
            order = 1,
            args = {

                language = {
                    type = "select",
                    name = T("Language"),
                    desc = T("Language of the addon's texts"),
                    order = 0,
                    values = function() return MobLootTracker.LANGUAGE_NAMES end,
                    get = function() return MobLootTracker:GetSetting("language") or "en" end,
                    set = function(_, val) MobLootTracker:SetLanguage(val) end,
                },

                showNPCID = {
                    type = "toggle",
                    name = T("Show Mob ID in Tooltip"),
                    desc = T("Show the NPC ID when you hover an NPC"),
                    get = function() return MobLootTracker:GetSetting("showNPCID") end,
                    set = function(_, val) MobLootTracker:SetSetting("showNPCID", val) end,
                },

                showMobName = {
                    type = "toggle",
                    name = T("Show MobLootTracker mob name in Tooltip"),
                    desc = T("Show the MobLootTracker name above the loot information"),
                    get = function() return MobLootTracker:GetSetting("showMobName") ~= false end,
                    set = function(_, val) MobLootTracker:SetSetting("showMobName", val) end,
                },

                showItemColors = {
                    type = "toggle",
                    name = T("Item colors"),
                    desc = T("Show item quality colors in tooltips"),
                    get = function() return MobLootTracker:GetSetting("showItemColors") end,
                    set = function(_, val) MobLootTracker:SetSetting("showItemColors", val) end,
                },

                showDropRates = {
                    type = "toggle",
                    name = T("Drop rates"),
                    desc = T("Show drop rates in tooltips"),
                    get = function() return MobLootTracker:GetSetting("showDropRates") end,
                    set = function(_, val) MobLootTracker:SetSetting("showDropRates", val) end,
                },

                maxItemSources = {
                    type = "range",
                    name = T("Sources in item tooltip"),
                    desc = T("How many of the best sources are shown per category. Hold Shift to show all."),
                    min = 1,
                    max = 40,
                    step = 1,
                    get = function() return MobLootTracker:GetSetting("maxItemSources") end,
                    set = function(_, val) MobLootTracker:SetSetting("maxItemSources", val) end,
                },

                debugMode = {
                    type = "toggle",
                    name = T("Debug mode"),
                    desc = T("Show debug messages in chat"),
                    get = function() return MobLootTracker:GetSetting("debugMode") end,
                    set = function(_, val) MobLootTracker:SetSetting("debugMode", val) end,
                },
            },
        },

        skinning = {
            type = "group",
            name = T("Skinning"),
            order = 2,
            args = {

                enableSkinning = {
                    type = "toggle",
                    name = T("Enable Skinning Tracking"),
                    desc = T("Track skinning loot separately from regular loot"),
                    get = function() return MobLootTracker:GetSetting("enableSkinning") end,
                    set = function(_, val) MobLootTracker:SetSetting("enableSkinning", val) end,
                },

                skinningInfo = {
                    type = "description",
                    name = T("The skinning drop rate is based on how many times an NPC was skinned, not on kills."),
                },
            },
        },

        quest = {
            type = "group",
            name = T("Quest items"),
            order = 3,
            args = {
                enableQuestItems = {
                    type = "toggle",
                    name = T("Enable quest item tracking"),
                    desc = T("Track quest items separately from regular loot"),
                    get = function() return MobLootTracker:GetSetting("enableQuestItems") end,
                    set = function(_, val) MobLootTracker:SetSetting("enableQuestItems", val) end,
                },
            },
        },

        minimap = {
            type = "group",
            name = "Minimap",
            order = 4,
            args = {

                enableMinimap = {
                    type = "toggle",
                    name = T("Minimap button"),
                    desc = T("Show the MobLootTracker button on the minimap"),
                    get = function() return MobLootTracker:GetSetting("enableMinimap") end,
                    set = function(_, val) MobLootTracker:SetSetting("enableMinimap", val) end,
                },
            },
        },

        database = {
            type = "group",
            name = "Database",
            order = 5,
            args = {

                clearDB = {
                    type = "execute",
                    name = T("Clear database"),
                    desc = T("Delete all loot and skinning data"),
                    func = function()
                        MobLootTracker.db.global.MobLootDB = {}
                        MobLootTracker:Print(L["All loot data has been reset."])
                    end,
                },

                statsHeader = {
                    type = "header",
                    name = T("Database statistics"),
                },

                stats = {
                    type = "description",
                    name = function()
                        local db = MobLootTracker:GetDB()
                        local mobs = 0
                        local items = 0
                        local skins = 0
                        local quests = 0

                        for npcID, data in pairs(db) do
                            mobs = mobs + 1
                            for _, d in pairs(data.items) do items = items + d.count end
                            for _, d in pairs(data.skinning) do skins = skins + d.count end
                            for _, d in pairs(data.quest or {}) do quests = quests + d.count end
                        end

                        return string.format(
                            L["Mobs: %d\nLoot items: %d\nSkinning items: %d\nQuest items: %d"],
                            mobs, items, skins, quests
                        )
                    end,
                },
            },
        },
    },
}

---------------------------------------------------------
-- Register options panel
---------------------------------------------------------
AceConfig:RegisterOptionsTable("MobLootTracker", options)
AceConfigDialog:AddToBlizOptions("MobLootTracker", "MobLootTracker")
