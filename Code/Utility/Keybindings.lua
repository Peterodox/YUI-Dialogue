local _, addon = ...
local L = addon.L;
local API = addon.API;
local CallbackRegistry = addon.CallbackRegistry;
local pairs = pairs;
local DB_Bindings;

---@class DUIBindingUtil
local BindingUtil = {};
addon.BindingUtil = BindingUtil;

local DefaultKeybindings = {    --KB&M only
    Confirm = "SPACE",
    Settings = "F1",
    TTS = "R",
    Option1 = "1",
    Option2 = "2",
    Option3 = "3",
    Option4 = "4",
    Option5 = "5",
    Option6 = "6",
    Option7 = "7",
    Option8 = "8",
    Option9 = "9",
};

local SetBindingResult = {
    Unchanged = 0,
    Success = 1,
    Conflict = 2,
    Invalid = 3,
};

local InvalidKeys = {
    ESCAPE = true,
    UNKNOWN = true,
    PRINTSCREEN = true,
    LALT = true,
    RALT = true,
    LSHIFT = true,
    RSHIFT = true,
    LCTRL = true,
    RCTRL = true,
    TAB = true,
    CAPSLOCK = true,
};

BindingUtil.KeyToAction = {};
BindingUtil.ActionToKey = {};

function BindingUtil:IsKeyInvalid(key)
    return InvalidKeys[key]
end

function BindingUtil:GetBindingKey(action)
    return self.ActionToKey[action]
end

function BindingUtil:SetKeyAction(key, action)
    if key then
        self.KeyToAction[key] = action;
    end
end

function BindingUtil:SetActionKey(action, key)
    self.ActionToKey[action] = key;
end

function BindingUtil:SetBindingKey(action, key)
    for a, k in pairs(DB_Bindings) do
        if k == key then
            DB_Bindings[a] = nil;
        end
    end
    DB_Bindings[action] = key;
    self:SetKeyAction(key, action);
    self:SetActionKey(action, key);
end

function BindingUtil:GetKeyAction(key)
    return self.KeyToAction[key]
end

function BindingUtil:CheckAndSetBindingKey(action, newKey, override)
    local result;

    if newKey and self:IsKeyInvalid(newKey) then
        result = SetBindingResult.Invalid;
    else
        if self:GetBindingKey(action) == newKey then
            result = SetBindingResult.Unchanged;
        else
            local oldAction = self:GetKeyAction(newKey);
            if oldAction then
                if override then
                    self:SetBindingKey(action, newKey);
                    result = SetBindingResult.Success;
                else
                    result = SetBindingResult.Conflict;
                end
            else
                self:SetBindingKey(action, newKey);
                result = SetBindingResult.Success;
            end
        end
    end

    if result == SetBindingResult.Success then
        local userInput = true; -- This function is always called manually
        self:LoadBindings(userInput);
    end

    return result
end

function BindingUtil:ClearCustomKeybindings()
    for action, defaultKey in pairs(DefaultKeybindings) do
        DB_Bindings[action] = nil;
    end
end

function BindingUtil:RemapActions()
    self.ActionToKey = {};
    for key, action in pairs(self.KeyToAction) do
        self.ActionToKey[action] = key;
    end
end

function BindingUtil:LoadBindings(userInput)
    self.KeyToAction = {};
    self.ActionToKey = {};

    if not DB_Bindings then return end;

    local type = type;
    local key;

    for action, defaultKey in pairs(DefaultKeybindings) do
        key = DB_Bindings[action];
        if key == DefaultKeybindings[action] then
            key = nil;
            DB_Bindings[action] = nil;
        end
        if key ~= nil then
            if type(key) == "string" and not self.KeyToAction[key] then
                self.KeyToAction[key] = action;
                self.ActionToKey[action] = key;
            else
                DB_Bindings[action] = nil;
            end
        end
    end

    for action, defaultKey in pairs(DefaultKeybindings) do
        if not self.ActionToKey[action] then
            if not self.KeyToAction[defaultKey] then
                self.ActionToKey[action] = defaultKey;
                self.KeyToAction[defaultKey] = action;
            end
        end
    end

    BindingUtil:RemapActions();
    self:UpdateSettings(userInput);
end

do --Bind a mouse button
    local MOUSE_ICON = "|TInterface/AddOns/DialogueUI/Art/Keys/Mouse.png:0:0.75:0:0:32:32:6:26:2:30:%s:%s:%s|t";

    function BindingUtil:RemapMouseButton(mouseButton)
        if mouseButton == "MiddleButton" then
            return "Button3";
        end
        return mouseButton;
    end

    ---Convert the button name like Button4 into Mouse Icon + number 4
    ---@return string? mouseButtonText Mouse Icon + Number
    function BindingUtil:GetMouseButtonText(mouseButton)
        if mouseButton then
            mouseButton = string.upper(mouseButton);
            if mouseButton == "MIDDLEBUTTON" then
                return "3"; -- This will not be used. We use a texture instead of escape sequnce.
            else
                local index = string.match(mouseButton, "BUTTON(%d+)");
                if index then
                    local icon = MOUSE_ICON:format(179, 179, 179);
                    return icon.." "..index;
                end
            end
        end
    end

    function BindingUtil:IsMouseButtonValidForBinding(mouseButton)
        return mouseButton and mouseButton ~= "LeftButton" and mouseButton ~= "RightButton" and self:GetMouseButtonText(mouseButton);
    end

    ---Convert "ButtonX" into localized "Mouse Button X". 
    ---@param action string Such as "Confirm", "Settings", "TTS"
    ---@return string? keyName
    function BindingUtil:GetLocalizedBindingKeyName(action)
        local key = self.ActionToKey[action];
        if key then
            if string.match(key, "Button") then
                if key == "MiddleButton" then
                    key = "Button3";
                end
                local upperKey = string.upper(key);
                if _G["KEY_"..upperKey] then
                    return _G["KEY_"..upperKey];
                end
            end
            return key;
        end
    end

    ---We can't consume a mouse click like OnKeyDown (unless the user clicks on our UI),
    ---so clicking a mouse button might trigger the action already bound in WoW.
    ---While we don't prohibit the user from setting a used mouse button as a DUI custom binding,
    ---we need to alert them in the settings.
    function BindingUtil:GetExistingActionForMouseButton(mouseButton)
        if mouseButton and string.find(mouseButton, "Button") then
            mouseButton = self:RemapMouseButton(mouseButton);
            local action = C_KeyBindings.GetBindingByKey(mouseButton);
            if action then
                if _G["BINDING_NAME_"..action] then
                    return _G["BINDING_NAME_"..action];
                else
                    return action;
                end
            end
        end
    end
end

do  --Control Used in KeyboardControl.lua
    local ActiveKeyActions = {};
    local ActiveActionKeys = {};

    function BindingUtil:UpdateSettings(userInput)
        ActiveKeyActions = {};
        ActiveActionKeys = {};

        if addon.GetDBBool("UseCustomBindings") then
            ActiveKeyActions = self.KeyToAction;
            ActiveActionKeys = self.ActionToKey;
        else
            local newConfirmKey;
            local dbValue = addon.GetDBValue("PrimaryControlKey");

            if dbValue == 1 then
                newConfirmKey = DefaultKeybindings.Confirm;
            elseif dbValue == 2 then
                newConfirmKey = API.GetBestInteractKey() or DefaultKeybindings.Confirm;
            elseif dbValue == 0 then
                newConfirmKey = "DISABLED";
            end

            for action, key in pairs(DefaultKeybindings) do
                if action == "Confirm" then
                    key = newConfirmKey;
                end
                ActiveKeyActions[key] = action;
                ActiveActionKeys[action] = key;
            end
        end

        CallbackRegistry:Trigger("CustomBindingChanged", 1, userInput); -- second param is irrelevant
    end

    function BindingUtil:GetActiveKeyAction(key)
        return ActiveKeyActions[key]
    end

    function BindingUtil:GetActiveActionKey(action)
        if ActiveActionKeys[action] and ActiveActionKeys[action] ~= "DISABLED" then
            return ActiveActionKeys[action]
        end
    end

    function BindingUtil:GetActionTooltip(action)
        local rawKey = self:GetBindingKey(action);
        if rawKey then
            local keyName = self:GetLocalizedBindingKeyName(action);
            local tooltip = L["Bound To"]..keyName;
            local conflictAction = self:GetExistingActionForMouseButton(rawKey);
            if conflictAction then
                local warningLine = addon.ThemeUtil:PrependWarningIcon( string.format(L["Mouse Button Already Bound Warning Format"], conflictAction) );
                tooltip = tooltip.."\n\n"..warningLine;
            end
            return tooltip;
        else
            return L["Not Bound"];
        end
    end

    function BindingUtil:GetActiveConfirmKey()
        return self:GetActiveActionKey("Confirm");
    end
end

local function DialogueUI_Loaded(savedVariable)
    if not (savedVariable.CustomBindings and type(savedVariable.CustomBindings) == "table") then
        savedVariable.CustomBindings = {};
    end
    DB_Bindings = savedVariable.CustomBindings;
    BindingUtil:LoadBindings();
end
CallbackRegistry:Register("ADDON_LOADED", DialogueUI_Loaded);


local function Settings_UseCustomBindings(dbValue, userInput)
    BindingUtil:LoadBindings(userInput);
end
CallbackRegistry:Register("SettingChanged.UseCustomBindings", Settings_UseCustomBindings);
CallbackRegistry:Register("SettingChanged.PrimaryControlKey", Settings_UseCustomBindings);
