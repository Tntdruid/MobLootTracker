-- MobLootTrackerLocale.lua – English and Danish texts
--
-- Texts are looked up by their English wording: L["Known Drops:"].
-- English is the default and the fallback; a missing Danish text shows the English one.
-- The WoW client has no Danish locale, so the language is a setting, not the client locale.

local DANISH = {
    -- Chat
    ["MobLootTracker loaded."] = "MobLootTracker indlæst.",
    ["Loot categories repaired: %d item entries moved to Skinning."] = "Loot-kategorier repareret: %d items flyttet til Skinning.",
    ["Usage: /mltdelete <NPC ID> [confirm]"] = "Brug: /mltdelete <NPC-ID> [confirm]",
    ["NPC database is unavailable."] = "NPC-databasen er ikke tilgængelig.",
    ["No saved data found for NPC ID %d."] = "Ingen gemte data for NPC-ID %d.",
    ["This will delete all saved data for %s (ID %d)."] = "Dette sletter alle gemte data for %s (ID %d).",
    ["Run /mltdelete %d confirm to confirm."] = "Skriv /mltdelete %d confirm for at bekræfte.",
    ["Deleted saved data for %s (ID %d)."] = "Gemte data for %s (ID %d) er slettet.",
    ["Enter a valid item ID and count."] = "Indtast et gyldigt item-ID og antal.",
    ["Minimap icon position reset."] = "Minimap-ikonets position er nulstillet.",
    ["All loot data has been reset."] = "Alle loot-data er nulstillet.",
    ["Item %d (loading...)"] = "Item %d (henter...)",

    -- Tooltips
    ["Mob ID: %d"] = "Mob-ID: %d",
    ["Zone: %s"] = "Zone: %s",
    ["Kills: %d"] = "Kills: %d",
    ["Money looted: %s"] = "Penge lootet: %s",
    ["Known Drops:"] = "Kendte drops:",
    ["Skinning: %d skins"] = "Skinning: %d skins",
    ["Quest items:"] = "Quest-items:",
    ["MobLootTracker sources"] = "MobLootTracker-kilder",
    ["Drops from:"] = "Dropper fra:",
    ["Skinning sources:"] = "Skinning-kilder:",
    ["Quest item sources:"] = "Quest-item-kilder:",
    ["  +%d more (hold Shift to show all)"] = "  +%d mere (hold Shift for at se alle)",

    -- Minimap
    ["Left-click: Open window"] = "Venstreklik: Åbn vindue",
    ["Right-click: Minimap options"] = "Højreklik: Minimap-indstillinger",
    ["Open Window"] = "Åbn vindue",
    ["Hide Minimap Icon"] = "Skjul minimap-ikon",
    ["Reset Position"] = "Nulstil position",

    -- GUI: window and tabs
    ["Loot, Skinning, NPCs, Stats, Settings"] = "Loot, Skinning, NPC'er, Statistik, Indstillinger",
    ["Loot"] = "Loot",
    ["Skinning"] = "Skinning",
    ["Quest"] = "Quest",
    ["NPCs"] = "NPC'er",
    ["Stats"] = "Statistik",
    ["Settings"] = "Indstillinger",

    -- GUI: Loot, Skinning and Quest tabs
    ["%s (ID %d) - Loot"] = "%s (ID %d) - Loot",
    ["%s (ID %d) - Skinning loot"] = "%s (ID %d) - Skinning-loot",
    ["%s (ID %d) - Quest items"] = "%s (ID %d) - Quest-items",
    ["• %s x%d (%.1f%% of %d skins)"] = "• %s x%d (%.1f%% af %d skins)",
    ["- %s x%d (%.1f%%, %d/%d kills with quest)"] = "- %s x%d (%.1f%%, %d/%d kills med quest)",
    ["- %s x%d (%.1f%%, %d/%d kills)"] = "- %s x%d (%.1f%%, %d/%d kills)",

    -- GUI: NPC browser
    ["NPC overview"] = "NPC-oversigt",
    ["Search name or ID"] = "Søg navn eller ID",
    ["Sort by"] = "Sortér efter",
    ["Drop rate"] = "Droprate",
    ["Kills"] = "Kills",
    ["Name"] = "Navn",
    ["NPC ID"] = "NPC-ID",
    ["Without drops"] = "Uden drops",
    ["< Previous"] = "< Forrige",
    ["Next >"] = "Næste >",
    ["Page %d/%d  -  %d of %d NPCs"] = "Side %d/%d  -  %d af %d NPC'er",
    ["No NPCs match your filters."] = "Ingen NPC'er matcher dine filtre.",
    ["Edit"] = "Rediger",
    ["|cffffd200%s|r (ID %d)  |  Kills: %d  |  Rate: %.1f%%\nLoot: %d (%.1f%%)  |  Skin: %d (%d skins)  |  Quest: %d (%.1f%%)\nMoney: %s  |  Top: %s x%d (%.1f%%)\nZone: %s"] =
        "|cffffd200%s|r (ID %d)  |  Kills: %d  |  Rate: %.1f%%\nLoot: %d (%.1f%%)  |  Skin: %d (%d skins)  |  Quest: %d (%.1f%%)\nPenge: %s  |  Top: %s x%d (%.1f%%)\nZone: %s",
    ["None"] = "Ingen",
    ["Unknown"] = "Ukendt",

    -- GUI: NPC editor
    ["Back to NPCs"] = "Tilbage til NPC'er",
    ["Delete NPC"] = "Slet NPC",
    ["Click again to delete"] = "Klik igen for at slette",
    ["Edit: %s (ID %d)"] = "Rediger: %s (ID %d)",
    ["Kills: %d  |  Loot: %d  |  Skinning: %d  |  Quest: %d\nChange counts, remove wrong drops or add an item by ID."] =
        "Kills: %d  |  Loot: %d  |  Skinning: %d  |  Quest: %d\nRet antal, fjern forkerte drops eller tilføj et item med ID.",
    ["Count"] = "Antal",
    ["Remove"] = "Fjern",
    ["Add drop"] = "Tilføj drop",
    ["Item ID"] = "Item-ID",
    ["Category"] = "Kategori",
    ["Add"] = "Tilføj",

    -- GUI: Stats tab
    ["Summary"] = "Oversigt",
    ["Kills: %d\nLoot: %d\nSkinning: %d\nQuest: %d\nMoney looted: %s"] = "Kills: %d\nLoot: %d\nSkinning: %d\nQuest: %d\nPenge lootet: %s",
    ["Top 10 NPCs"] = "Top 10 NPC'er",
    ["%d. %s\n   Kills: %d | Rate: %.1f%% | Top: %s x%d (%.1f%%)"] = "%d. %s\n   Kills: %d | Rate: %.1f%% | Top: %s x%d (%.1f%%)",

    -- GUI: Settings tab and options panel
    ["Language"] = "Sprog",
    ["Language of the addon's texts"] = "Sprog for addonens tekster",
    ["Show Minimap Icon"] = "Vis minimap-ikon",
    ["Reset Minimap Position"] = "Nulstil minimap-position",
    ["Enable Debug Mode"] = "Aktivér debug mode",
    ["Enable Skinning Tracking"] = "Aktivér skinning-tracking",
    ["Show Mob ID in Tooltip"] = "Vis mob-ID i tooltip",
    ["Show MobLootTracker mob name in Tooltip"] = "Vis MobLootTracker-mobnavn i tooltip",
    ["Reset All Loot Data"] = "Nulstil alle loot-data",
    ["General"] = "Generelt",
    ["Show the NPC ID when you hover an NPC"] = "Vis NPC-ID, når du holder musen over en NPC",
    ["Show the MobLootTracker name above the loot information"] = "Vis MobLootTracker-navnet over loot-oplysningerne",
    ["Item colors"] = "Item-farver",
    ["Show item quality colors in tooltips"] = "Vis item quality-farver i tooltips",
    ["Drop rates"] = "Droprates",
    ["Show drop rates in tooltips"] = "Vis droprates i tooltips",
    ["Sources in item tooltip"] = "Antal kilder i item-tooltip",
    ["How many of the best sources are shown per category. Hold Shift to show all."] = "Hvor mange af de bedste kilder der vises pr. kategori. Hold Shift for at se alle.",
    ["Debug mode"] = "Debug mode",
    ["Show debug messages in chat"] = "Vis debug-beskeder i chat",
    ["Track skinning loot separately from regular loot"] = "Track skinning-loot separat fra almindeligt loot",
    ["The skinning drop rate is based on how many times an NPC was skinned, not on kills."] = "Skinning-droprate er baseret på antal gange, mob'en er blevet flået (skins), ikke på kills.",
    ["Quest items"] = "Quest-items",
    ["Enable quest item tracking"] = "Aktivér quest-item-tracking",
    ["Track quest items separately from regular loot"] = "Track quest-items separat fra almindeligt loot",
    ["Minimap button"] = "Minimap-knap",
    ["Show the MobLootTracker button on the minimap"] = "Vis MobLootTracker-knap på minimap",
    ["Clear database"] = "Ryd database",
    ["Delete all loot and skinning data"] = "Slet alle loot- og skinning-data",
    ["Database statistics"] = "Database-statistik",
    ["Mobs: %d\nLoot items: %d\nSkinning items: %d\nQuest items: %d"] = "Mobs: %d\nLoot-items: %d\nSkinning-items: %d\nQuest-items: %d",
}

local LANGUAGES = {
    en = {},
    da = DANISH,
}

MobLootTracker.LANGUAGE_NAMES = { en = "English", da = "Dansk" }

MobLootTracker.L = setmetatable({}, {
    __index = function(_, key)
        local language = MobLootTracker.GetSetting and MobLootTracker:GetSetting("language") or "en"
        local texts = LANGUAGES[language]
        return (texts and texts[key]) or key
    end,
})

-- Both spellings of a text, used to recognise lines the addon already added to a tooltip.
function MobLootTracker:GetAllTranslations(key)
    local result = { key }
    for _, texts in pairs(LANGUAGES) do
        if texts[key] and texts[key] ~= key then
            result[#result + 1] = texts[key]
        end
    end
    return result
end

function MobLootTracker:SetLanguage(language)
    if not LANGUAGES[language] then
        return
    end
    self:SetSetting("language", language)

    local registry = LibStub("AceConfigRegistry-3.0", true)
    if registry then
        registry:NotifyChange("MobLootTracker")
    end
    if self.GUI and self.GUI.tabGroup and self.RebuildGUI then
        self:RebuildGUI()
    end
end
