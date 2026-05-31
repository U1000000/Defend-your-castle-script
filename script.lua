local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local Remotes = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Remotes")
local Functions = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Functions")

local BuyPotionEvent = Functions:WaitForChild("BuyPotion")

local TARGET_POTIONS = {
    ["Damage Potion"] = true,
    ["Coins Potion"] = true
}

local UpdateEnchantShopEvent = Remotes:WaitForChild("UpdateCurrentEnchantShop")
local UpdateEnchantShopFunction = Functions:WaitForChild("UpdateCurrentEnchantShop")
local BuyEnchantEvent = Functions:WaitForChild("BuyEnchant")

local TARGET_ENCHANTS = {
    ["Diamonds"] = true,
    ["Quickfire"] = true,
    ["Reinforced"] = true,
    ["Longshot"] = true,
    ["Flame"] = true,
    ["Frost"] = true,
    ["Regeneration"] = true
}
local REQUIRED_TIER = 5 
local LatestEnchantData = {}

UpdateEnchantShopEvent.OnClientEvent:Connect(function(shopData)
    if shopData and shopData.Stock then
        LatestEnchantData = shopData.Stock
    end
end)

local function getSecondsUntilNextHour()
    local currentTime = os.time()
    local secondsPassedInHour = currentTime % 3600
    return 3600 - secondsPassedInHour
end

local function checkAndBuyPotions()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if not playerGui then return end

    local framework = playerGui:FindFirstChild("Framework")
    if not framework then return end

    local frames = framework:FindFirstChild("Frames")
    if not frames then return end

    local potionsShop = frames:FindFirstChild("PotionsShop")
    if not potionsShop then return end

    local mainFrame = potionsShop:FindFirstChild("Frame")
    if not mainFrame then return end

    local content = mainFrame:FindFirstChild("Content")
    if not content then return end

    local slotsContainer = content:FindFirstChild("Frame")
    if not slotsContainer then return end

    for slot = 1, 4 do
        local slotFrame = slotsContainer:FindFirstChild(tostring(slot))
        
        if slotFrame then
            local foundPotionName = nil

            for targetName, _ in pairs(TARGET_POTIONS) do
                if slotFrame:FindFirstChild(targetName, true) then
                    foundPotionName = targetName
                    break
                end
            end

            if foundPotionName then
                task.spawn(function()
                    local success, result = pcall(function()
                        return BuyPotionEvent:InvokeServer(slot)
                    end)
                    if success then
                        print("[POTION] Satın alındı: Slot " .. slot .. " - " .. foundPotionName)
                    end
                end)
            end
        end
    end
end

local function checkAndBuyEnchants()
    if #LatestEnchantData == 0 then 
        return 
    end

    for slot = 1, 4 do
        local enchantData = LatestEnchantData[slot]
        
        if enchantData then
            local itemName = enchantData.ItemName
            local tier = enchantData.Tier or 1
            local currentStock = enchantData.Stock or 0

            if TARGET_ENCHANTS[itemName] and tier == REQUIRED_TIER and currentStock > 0 then
                task.spawn(function()
                    local success, result = pcall(function()
                        return BuyEnchantEvent:InvokeServer(slot)
                    end)
                    if success then
                        print("[ENCHANT] Satın alındı: Slot " .. slot .. " - " .. itemName .. " (Tier " .. tier .. ")")
                    end
                end)
            end
        end
    end
end

task.spawn(function()
    print("Sistem başlatılıyor... Mevcut veriler çekiliyor.")
    
    local success, currentShopData = pcall(function()
        return UpdateEnchantShopFunction:InvokeServer() 
    end)
    
    if success and currentShopData and currentShopData.Stock then
        LatestEnchantData = currentShopData.Stock
        print("[ENCHANT] Güncel dükkan verisi anında çekildi!")
    else
        warn("[ENCHANT] İlk veri çekilemedi, bir sonraki yenileme beklenecek.")
    end
    
    task.spawn(checkAndBuyPotions)
    task.spawn(checkAndBuyEnchants)
    
    while true do
        local waitTime = getSecondsUntilNextHour()
        print("Bir sonraki mağaza yenilenmesine kalan süre: " .. waitTime .. " saniye.")
        
        task.wait(waitTime)
        task.wait(2) 
        
        print("Tam saat geldi! Potion ve Enchant dükkanları taranıyor...")
        
        task.spawn(checkAndBuyPotions)
        task.spawn(checkAndBuyEnchants)
        
        task.wait(5)
    end
end)