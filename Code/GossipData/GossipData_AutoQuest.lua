-- Auto Complete Quest (Weekly, Hallow's End: Candy Bucket)
-- Auto Accept certain quest if it's the only option


local _, addon = ...
local L = addon.L;
local GossipDataProvider = addon.GossipDataProvider; ---@class DUIGoosipDataProvider
local CallbackRegistry = addon.CallbackRegistry;
local GetQuestName = addon.API.GetQuestName;

local AutoCompleteQuestName = {};

local AutoCompleteQuestID = {
    --Winter Veil
    ----You're a Mean One...
    [6983] = true,
    [7043] = true,
    ----Reward Enchanted Snowflake
    [99631] = true,
    [93452] = true,
    [99644] = true,
    [99601] = true,
    [99681] = true,


    --Midnight Meta
    [93909] = true,
    [93910] = true,
    [93911] = true,
    [93912] = true,
    [93913] = true,
    [93766] = true,
    [93767] = true,
    [93769] = true,
    [93889] = true,
    [93890] = true,
    [93891] = true,
    [93892] = true,
    [94457] = true,
    [98172] = true,     --Trailing Xal'atath


    --Fortify the Runestones
    [90573] = true,
    [90574] = true,
    [90575] = true,
    [90576] = true,


    [89354] = true,     --Preparing for Battle
    [89507] = true,     --Abundant Offerings
    [93784] = true,     --A Gnawing Void of Curiosity


    --Harandar WANTED
    [91982] = true,
    [91970] = true,
    [91980] = true,
    [91998] = true,
    [92010] = true,
    [92012] = true,
    [92013] = true,


    --Darkmoon Faire
    [29506] = true,     --Alchemy
    [29508] = true,     --Blacksmithing
    [29509] = true,     --Cooking
    [29510] = true,     --Enchanting
    [29511] = true,     --Engineering
    [29513] = true,     --Fishing
    [29514] = true,     --Herbalism
    [29515] = true,     --Inscription
    [29516] = true,     --Jewelcrafting
    [29517] = true,     --Leatherworking
    [29518] = true,     --Mining
    [29519] = true,     --Skinning


    [43323] = true,     --A Time to Reflect
    [43461] = true,     --A Time to Reflect
    [82783] = true,     --Chromie's Codex
    [82817] = true,     --Disturbance Detected: Blackrock Depths

    [83240] = true,     --Theater Troupe
    [83333] = true,     --Gearing Up For Trouble
    [80670] = true,     --Eye of the Weaver
    [80671] = true,     --Blade of the General
    [80672] = true,     --Hand of the Vizier
    [82946] = true,     --Rollin' Down in the Deeps
    [82679] = true,     --Archives: Seeking History
    [82452] = true,     --Worldsoul: World Quest
    [82482] = true,     --Worldsoul: Snuffling
    [82483] = true,     --Worldsoul: Spreading the Light
    [82485] = true,
    [82516] = true,     --Worldsoul: Forging a Pact
    [82453] = true,     --Worldsoul: Encore!
    [82489] = true,
    [82659] = true,
    [82678] = true,
    [82490] = true,
    [82491] = true,
    [82492] = true,
    [82493] = true,
    [82494] = true,
    [82495] = true,
    [82496] = true,
    [82497] = true,
    [82498] = true,
    [82499] = true,
    [82500] = true,
    [82501] = true,
    [82502] = true,
    [82503] = true,
    [82504] = true,
    [82505] = true,
    [82506] = true,
    [82507] = true,
    [82508] = true,
    [82509] = true,
    [82510] = true,
    [82511] = true,
    [82512] = true,     --Worldsoul: World Boss
    [82706] = true,
    [82707] = true,
    [82708] = true,
    [82709] = true,
    [82710] = true,
    [82711] = true,
    [82712] = true,
    [82746] = true,

    [84222] = true,     --Secure the Perimeter
    [84432] = true,     --Longship Landing
    [84680] = true,     --Rock 'n Stone Revival
    [84225] = true,     --Eggstinction
    [84241] = true,     --Shoreline Stand
    [84370] = true,     --The Key to Success (Delves Weekly)
    [85113] = true,     --Special Assignment: Storm's a Brewin
    [87419] = true,     --Worldsoul: Delves
    [91093] = true,     --More Than Just a Phase
};

local AutoAcceptQuest = {
    [82449] = true,     --The Call of the Worldsoul (select an activity)
};


local ExampleQuest = {
    --{questID, fallbackName}
    --Use the questID to get the quest name
    {28981, L["AutoCompleteQuest HallowsEnd"]},     --Candy Bucket
    {29031, L["AutoCompleteQuest Midsummer"]},      --Honor the Flame
    {11580, L["AutoCompleteQuest Midsummer2"]},     --Desecrate this Fire!
};

function GossipDataProvider:ShouldAutoCompleteQuest(questID, questName)
    if AutoCompleteQuestID[questID] or (questName and AutoCompleteQuestName[questName]) then
        return true
    end
    return false
end

function GossipDataProvider:ShouldAutoAcceptQuest(questID)
    return questID and AutoAcceptQuest[questID]
end

local function RequestQuestNames()
    local questID, fallbackName;
    for _, v in ipairs(ExampleQuest) do
        questID = v[1];
        fallbackName = v[2];
        AutoCompleteQuestID[questID] = true;
        local function callback(id)
            local name = GetQuestName(questID);
            if not (name and name ~= "") then
                name = fallbackName;
            end
            AutoCompleteQuestName[name] = true;
            --print(id, name);
        end

        CallbackRegistry:LoadQuest(questID, callback)
    end
end
addon.CallbackRegistry:Register("PLAYER_ENTERING_WORLD", RequestQuestNames);


do  --Add AdventureMap quests such as Prey to AutoAcceptQuest
    --Because people already see the quest details when clicking the quest offer pin.

    local EL = CreateFrame("Frame");
    EL:RegisterEvent("ADVENTURE_MAP_QUEST_UPDATE");
    EL:RegisterEvent("ADVENTURE_MAP_UPDATE_POIS");

    EL:SetScript("OnEvent", function(self, event, ...)
        self.t = 0;
        self:SetScript("OnUpdate", self.OnUpdate);
    end);

    function EL:OnUpdate(elapsed)
        self.t = self.t + elapsed;
        if self.t > 0.5 then
            self.t = 0;
            self:SetScript("OnUpdate", nil);
            local total = C_AdventureMap.GetNumQuestOffers();
            if not total then return; end
            for offerIndex = 1, total do
                local questID = C_AdventureMap.GetQuestOfferInfo(offerIndex);
                if questID then
                    AutoAcceptQuest[questID] = true;
                end
            end
        end
    end
end
