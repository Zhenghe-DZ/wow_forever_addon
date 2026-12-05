local _, addon = ...
local filter = addon.AuctionPriceFilter
if not (filter and addon.RegisterSettingsPage) then return end

local translations = {
    enUS = {
        title = "Auction House", enabled = "Filter isolated low prices in Auctionator",
        scan = "Run a Full Scan on the Auctionator tab to update reference prices. Live listings are still shown in searches.",
        history = "Items with insufficient data keep their previous price. Existing price history is kept.",
        unavailable = "This filter requires Auctionator 358 on WoW Forever.",
        waiting = "No filtered scan completed this session.",
        result = "Last scan: %d prices recorded, %d adjusted, %d skipped.",
    },
    deDE = {
        title = "Auktionshaus", enabled = "Einzelne Niedrigpreise in Auctionator filtern",
        scan = "Starte im Auctionator-Reiter einen vollständigen Scan, um die Richtpreise zu aktualisieren. Die Suche zeigt weiterhin alle Angebote.",
        history = "Bei zu wenigen Daten bleibt der alte Preis stehen. Der bisherige Preisverlauf bleibt erhalten.",
        unavailable = "Der Filter benötigt Auctionator 358 auf WoW Forever.",
        waiting = "In dieser Sitzung wurde noch kein gefilterter Scan abgeschlossen.",
        result = "Letzter Scan: %d Preise gespeichert, %d angepasst, %d übersprungen.",
    },
    zhCN = {
        title = "拍卖行", enabled = "过滤 Auctionator 的孤立低价",
        scan = "在 Auctionator 标签页运行完整扫描来更新参考价。搜索仍会显示实际挂单。",
        history = "数据不足时保留上次价格。已有的价格历史也会保留。",
        unavailable = "此过滤功能需要 WoW Forever 上的 Auctionator 358。",
        waiting = "本次登录还没有完成过滤扫描。",
        result = "上次扫描写入 %d 个价格，调整 %d 个，跳过 %d 个。",
    },
}
local L = translations[GetLocale()] or translations.enUS
local page = CreateFrame("Frame")

local function Label(font, y, text)
    local label = page:CreateFontString(nil, "ARTWORK", font)
    label:SetPoint("TOPLEFT", 24, y)
    label:SetPoint("TOPRIGHT", -24, y)
    label:SetJustifyH("LEFT")
    label:SetText(text)
    return label
end

Label("GameFontNormalLarge", -24, L.title)
local enabled = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
enabled:SetPoint("TOPLEFT", 22, -54)
enabled.Text:SetText(L.enabled)
Label("GameFontHighlight", -101, L.scan)
Label("GameFontHighlight", -155, L.history)
local status = Label("GameFontNormal", -210)

local function Refresh()
    if not addon.db then return end
    enabled:SetEnabled(not not filter.available)
    enabled:SetChecked(filter.available and addon.FeatureEnabled("auctionPriceFilter"))
    local scan = filter.lastScan
    if not filter.available then
        status:SetText(L.unavailable)
    elseif scan then
        status:SetText(L.result:format(scan.written, scan.filtered, scan.skipped))
    else
        status:SetText(L.waiting)
    end
end

enabled:SetScript("OnClick", function(self)
    addon.db.features.auctionPriceFilter = not not self:GetChecked()
    Refresh()
end)
page:SetScript("OnShow", Refresh)
filter.OnScanComplete = function()
    if page:IsVisible() then Refresh() end
end
addon.RegisterSettingsPage(L.title, page)
