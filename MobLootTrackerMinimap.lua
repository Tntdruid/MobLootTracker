-- MobLootTrackerMinimap.lua – stabil minimap-knap med Ace3 + LibDBIcon

local addon = MobLootTracker
local L = addon.L
local icon  = LibStub("LibDBIcon-1.0")
local LDB   = LibStub("LibDataBroker-1.1"):NewDataObject("MobLootTracker", {
    type = "launcher",
    text = "MobLootTracker",
    icon = "Interface\\Icons\\INV_Misc_Pelt_01",

    OnClick = function(_, button)
        if button == "LeftButton" then
            addon:ShowGUI()
        elseif button == "RightButton" then
            addon:OpenMinimapMenu()
        end
    end,

    OnTooltipShow = function(tooltip)
        tooltip:AddLine("MobLootTracker")
        tooltip:AddLine(L["Left-click: Open window"])
        tooltip:AddLine(L["Right-click: Minimap options"])
    end,
})

---------------------------------------------------------
-- MINIMAP MENU
---------------------------------------------------------
local menuFrame = CreateFrame("Frame", "MobLootTrackerMinimapMenu", UIParent, "UIDropDownMenuTemplate")

function addon:OpenMinimapMenu()
    local minimapDB = addon.db.global.minimap
    local menu = {
        {
            text = "MobLootTracker",
            isTitle = true,
            notCheckable = true,
        },
        {
            text = L["Open Window"],
            notCheckable = true,
            func = function() addon:ShowGUI() end,
        },
        {
            text = L["Hide Minimap Icon"],
            notCheckable = true,
            func = function()
                minimapDB.hide = true
                icon:Hide("MobLootTracker")
            end,
        },
        {
            text = L["Reset Position"],
            notCheckable = true,
            func = function()
                minimapDB.minimapPos = 220
                icon:Refresh("MobLootTracker", minimapDB)
            end,
        },
    }

    EasyMenu(menu, menuFrame, "cursor", 0, 0, "MENU", 2)
end

---------------------------------------------------------
-- INITIALIZE MINIMAP ICON
---------------------------------------------------------
function addon:InitMinimap()
    local minimapDB = addon.db.global.minimap

    icon:Register("MobLootTracker", LDB, minimapDB)

    if minimapDB.hide then
        icon:Hide("MobLootTracker")
    else
        icon:Show("MobLootTracker")
    end
end

---------------------------------------------------------
-- HOOK INTO ADDON INITIALIZATION
---------------------------------------------------------
addon:RegisterEvent("PLAYER_LOGIN", function()
    addon:InitMinimap()
end)
