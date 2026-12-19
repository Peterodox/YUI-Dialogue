local _, addon = ...
local GossipDataProvider = addon.GossipDataProvider; ---@class DUIGoosipDataProvider


local GossipOverrideOrder = {
    --Change the order of certain gossipOptions so player can proceed by pressing Space.
    --Smaller number means front
    --[gossipOptionID] = number,

    --Delve-O-Bot 7001
    [140192] = 8,   --Take me to a Midnight delve please.
    [140193] = 9,   --Take me to a Khaz Algar delve please.
};

---[questID] = priority (number bigger = higher)
local QuestSortPriority = {
    -- Winter Veil: Sort "You're a Mean One..." above the Greatfather quest
    [6983] = 1223,
    [7043] = 1223,
};


function GossipDataProvider:GetGossipOverrideOrder(gossipOptionID)
    return gossipOptionID and GossipOverrideOrder[gossipOptionID];
end

---Return the sort priority for a quest. The bigger one will be sorted to the top.
function GossipDataProvider:GetQuestSortPriority(questID)
    return questID and QuestSortPriority[questID] or 0;
end
