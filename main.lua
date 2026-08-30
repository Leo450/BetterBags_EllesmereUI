local EUI = _G.EllesmereUI
if not EUI then return end

---@class BetterBags: AceAddon
local BetterBags = LibStub('AceAddon-3.0'):GetAddon("BetterBags")

---@class Themes: AceModule
local themes = BetterBags:GetModule('Themes')

---@class SearchBox: AceModule
local search = BetterBags:GetModule('SearchBox')

-- ── Colors ────────────────────────────────────────────────────────────────────
-- EllesmereUI's own dark-panel palette (WindowEngine.lua defaults)
local PANEL_R, PANEL_G, PANEL_B, PANEL_A = 0.06, 0.08, 0.10, 0.92
local TOPBAR_H = 28   -- px: top bar height

local WHITE      = 'Interface\\Buttons\\WHITE8X8'
local CLOSE_ICON = (EUI.MEDIA_PATH or "Interface\\AddOns\\EllesmereUI\\media\\") .. "icons\\eui-close.png"

-- Live accent table — mutated in-place by EUI when the user changes theme/accent
local ACCENT = EUI.ELLESMERE_GREEN or { r = 0.047, g = 0.824, b = 0.616 }

-- ── Font helpers ──────────────────────────────────────────────────────────────
local function FontPath()
    return EUI.EXPRESSWAY or "Fonts\\FRIZQT__.TTF"
end

-- ── Pixel density ─────────────────────────────────────────────────────────────
local function Px()
    return (EUI.PP and EUI.PP.mult) or 1
end

-- EUI-styled close button: reskin UIPanelCloseButtonNoScripts (keeps its click/frame
-- infrastructure) by stripping all default textures and replacing with eui-close.png.
local function MakeCloseButton(parent, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelCloseButtonNoScripts")
    btn:SetSize(16, 16)
    btn:SetScript("OnClick", onClick)

    -- Strip Blizzard default textures
    local nt = btn:GetNormalTexture()
    if nt then nt:SetTexture(nil); nt:SetAlpha(0) end
    local ht = btn:GetHighlightTexture()
    if ht then ht:SetTexture(nil); ht:SetAlpha(0) end
    local pt = btn:GetPushedTexture()
    if pt then pt:SetTexture(nil); pt:SetAlpha(0) end

    -- EUI close icon: dimmed white at rest, accent on hover
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(CLOSE_ICON)
    icon:SetAllPoints()
    icon:SetVertexColor(1, 1, 1, 0.5)
    btn:SetScript("OnEnter", function() icon:SetVertexColor(ACCENT.r, ACCENT.g, ACCENT.b, 1) end)
    btn:SetScript("OnLeave", function() icon:SetVertexColor(1, 1, 1, 0.5) end)

    return btn
end

-- EUI-styled search box reskin.
-- sf.frame sits at level 2000 (BetterBags hardcodes this), so we create the
-- border overlay as a child of sf.frame at level 2001 to guarantee it's on top.
-- The background is applied directly to the EditBox at BACKGROUND -8 so it
-- underlies every template layer; template border textures are suppressed first.
local function ReskinSearchBox(sb)
    local frame = sb.frame
    local tb    = sb.textBox

    -- Clear the template's backdrop if it uses BackdropTemplate mixin
    if tb.SetBackdrop then pcall(function() tb:SetBackdrop(nil) end) end

    -- Suppress old-style InputBoxTemplate border textures (Left/Middle/Right)
    if tb.Left   then tb.Left:SetTexture(nil)   end
    if tb.Middle then tb.Middle:SetTexture(nil)  end
    if tb.Right  then tb.Right:SetTexture(nil)   end

    -- Dark background directly on the EditBox at the lowest sublevel
    local bg = tb:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetAllPoints()
    bg:SetColorTexture(0.02, 0.02, 0.02, 1)

    -- Border overlay frame above the search frame (2000 + 1 beats everything inside)
    local bFrame = CreateFrame("Frame", nil, frame)
    bFrame:SetAllPoints(tb)
    bFrame:SetFrameLevel(frame:GetFrameLevel() + 1)
    local bpx = Px()

    local bT = bFrame:CreateTexture(nil, "OVERLAY", nil, 7)
    bT:SetTexture(WHITE); bT:SetVertexColor(0.25, 0.25, 0.25, 1)
    bT:SetPoint("TOPLEFT",  bFrame, "TOPLEFT",  0, 0)
    bT:SetPoint("TOPRIGHT", bFrame, "TOPRIGHT", 0, 0)
    bT:SetHeight(bpx)

    local bB = bFrame:CreateTexture(nil, "OVERLAY", nil, 7)
    bB:SetTexture(WHITE); bB:SetVertexColor(0.25, 0.25, 0.25, 1)
    bB:SetPoint("BOTTOMLEFT",  bFrame, "BOTTOMLEFT",  0, 0)
    bB:SetPoint("BOTTOMRIGHT", bFrame, "BOTTOMRIGHT", 0, 0)
    bB:SetHeight(bpx)

    local bL = bFrame:CreateTexture(nil, "OVERLAY", nil, 7)
    bL:SetTexture(WHITE); bL:SetVertexColor(0.25, 0.25, 0.25, 1)
    bL:SetPoint("TOPLEFT",    bFrame, "TOPLEFT",    0, 0)
    bL:SetPoint("BOTTOMLEFT", bFrame, "BOTTOMLEFT", 0, 0)
    bL:SetWidth(bpx)

    local bR = bFrame:CreateTexture(nil, "OVERLAY", nil, 7)
    bR:SetTexture(WHITE); bR:SetVertexColor(0.25, 0.25, 0.25, 1)
    bR:SetPoint("TOPRIGHT",    bFrame, "TOPRIGHT",    0, 0)
    bR:SetPoint("BOTTOMRIGHT", bFrame, "BOTTOMRIGHT", 0, 0)
    bR:SetWidth(bpx)

    -- Text colors: white input, dimmed placeholder (EUI search box style)
    tb:SetTextColor(1, 1, 1, 0.9)
    if tb.Instructions then tb.Instructions:SetTextColor(0.4, 0.4, 0.4, 1) end

    -- Text colors: white input, dimmed placeholder (EUI search box style)
    tb:SetTextColor(1, 1, 1, 0.9)
    if tb.Instructions then tb.Instructions:SetTextColor(0.4, 0.4, 0.4, 1) end

    -- Reposition the search icon frame to sit flush left with a small margin,
    -- then push the text inset right to clear it.
    if tb.searchIcon then
        tb.searchIcon:ClearAllPoints()
        tb.searchIcon:SetPoint("LEFT", tb, "LEFT", 4, 0)
        tb:SetTextInsets(22, 4, 0, 0)
    else
        tb:SetTextInsets(6, 4, 0, 0)
    end
end

-- ── State ─────────────────────────────────────────────────────────────────────
local decoratorFrames = {}
local itemButtonCache  = {}
local tabCache         = {}

-- ── Shared helpers ────────────────────────────────────────────────────────────

-- 4-strip WHITE8X8 border on any frame (no BackdropTemplate, no rounding)
local function AddBorder(frame, r, g, b, a)
    local bpx = Px()
    local t = frame:CreateTexture(nil, "BORDER", nil, 7)
    t:SetTexture(WHITE); t:SetVertexColor(r, g, b, a)
    t:SetPoint("TOPLEFT",  frame, "TOPLEFT",  0, 0)
    t:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    t:SetHeight(bpx)

    local b_ = frame:CreateTexture(nil, "BORDER", nil, 7)
    b_:SetTexture(WHITE); b_:SetVertexColor(r, g, b, a)
    b_:SetPoint("BOTTOMLEFT",  frame, "BOTTOMLEFT",  0, 0)
    b_:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    b_:SetHeight(bpx)

    local l = frame:CreateTexture(nil, "BORDER", nil, 7)
    l:SetTexture(WHITE); l:SetVertexColor(r, g, b, a)
    l:SetPoint("TOPLEFT",    frame, "TOPLEFT",    0, 0)
    l:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    l:SetWidth(bpx)

    local r_ = frame:CreateTexture(nil, "BORDER", nil, 7)
    r_:SetTexture(WHITE); r_:SetVertexColor(r, g, b, a)
    r_:SetPoint("TOPRIGHT",    frame, "TOPRIGHT",    0, 0)
    r_:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    r_:SetWidth(bpx)
end

-- Window decoration base: dark panel + optional top bar + white border + title
local function MakeDecoration(frame, id, withTopBar)
    local d = CreateFrame("Frame", id .. "BBEUITHEME", frame)
    d:SetAllPoints()
    d:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))

    -- EllesmereUI background image + dark overlay (mirrors EllesmereUIBags)
    local bg = d:CreateTexture(nil, "BACKGROUND", nil, 0)
    bg:SetAllPoints()
    bg:SetTexture((EUI.MEDIA_PATH or "Interface\\AddOns\\EllesmereUI\\media\\") .. "modern_blizz.png")
    bg:SetTexCoord(0, 1, 0, 1)

    -- Top bar black overlay (same pattern as EllesmereUI shell)
    if withTopBar then
        local bar = d:CreateTexture(nil, "BACKGROUND", nil, 2)
        bar:SetHeight(TOPBAR_H)
        bar:SetPoint("TOPLEFT",  d, "TOPLEFT",  0, 0)
        bar:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, 0)
        bar:SetColorTexture(0, 0, 0, 0.5)

        local headerSep = d:CreateTexture(nil, "OVERLAY", nil, 7)
        headerSep:SetColorTexture(1, 1, 1, 0.08)
        headerSep:SetPoint("TOPLEFT",  d, "TOPLEFT",  0, -TOPBAR_H)
        headerSep:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, -TOPBAR_H)
        headerSep:SetHeight(Px())
    end

    -- 1px border: white at 15% alpha — EllesmereUI's own window border style
    AddBorder(d, 1, 1, 1, 0.08)

    -- Accent-colored top edge highlight (1px, same alpha as accent glow)
    -- Sits above the white border strip on the top edge
    local accent = d:CreateTexture(nil, "OVERLAY", nil, 7)
    accent:SetTexture(WHITE)
    accent:SetVertexColor(ACCENT.r, ACCENT.g, ACCENT.b, 0.7)
    accent:SetPoint("TOPLEFT",  d, "TOPLEFT",  0, 0)
    accent:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, 0)
    accent:SetHeight(Px())
    d.accentEdge = accent

    -- Title font string
    local title = d:CreateFontString(nil, "OVERLAY")
    title:SetFont(FontPath(), 12, "OUTLINE")
    title:SetTextColor(1, 1, 1, 0.9)
    if withTopBar then
        title:SetPoint("LEFT", d, "TOPLEFT", 8, -(TOPBAR_H * 0.5))
    else
        title:SetPoint("TOP", d, "TOP", 0, -8)
    end
    d.title = title

    if themes.titles and themes.titles[frame:GetName()] then
        title:SetText(themes.titles[frame:GetName()])
    end

    return d
end

-- ── Theme table ───────────────────────────────────────────────────────────────

local euiTheme = {
    Name        = "EllesmereUI",
    Description = "Dark flat panels and quality-colored item borders matching the EllesmereUI aesthetic.",
    Available   = true,
    DisableMasque = true,

    -- ── Window callbacks ──────────────────────────────────────────────────────

    Portrait = function(frame)
        local key = frame:GetName()
        local d = decoratorFrames[key]
        if d then d:Show(); return end

        d = MakeDecoration(frame, key, true)

        -- Close button centered vertically in top bar
        local close = MakeCloseButton(d, function() frame.Owner:Hide() end)
        close:SetPoint("RIGHT", d, "TOPRIGHT", -6, -(TOPBAR_H * 0.5))

        -- Search box to the left of the close button
        local sb = search:CreateBox(frame.Owner.kind, d --[[@as Frame]])
        sb.frame:SetPoint("RIGHT", close, "LEFT", -4, 0)
        sb.frame:SetSize(150, 18)
        ReskinSearchBox(sb)
        d.search = sb

        -- Bag icon button: reskinned with EllesmereUI's bag image, placed inside
        -- the topbar. The button/portrait default to 40x48 — we shrink and
        -- re-anchor everything to 18x18 to fit cleanly in the 28px topbar.
        local BAG_ICON = (EUI.MEDIA_PATH or "Interface\\AddOns\\EllesmereUI\\media\\") .. "micromenu\\menu-bags.png"
        local bagBtn = themes.SetupBagButton(frame.Owner, d --[[@as Frame]])
        bagBtn:ClearAllPoints()
        bagBtn:SetSize(18, 18)
        bagBtn:SetPoint("LEFT", d, "TOPLEFT", 8, -(TOPBAR_H * 0.5))
        bagBtn.portrait:SetTexture(BAG_ICON)
        bagBtn.portrait:SetTexCoord(0, 1, 0, 1)
        bagBtn.portrait:SetSize(18, 18)
        bagBtn.portrait:SetPoint("CENTER", bagBtn, "CENTER", 0, 0)
        bagBtn.portrait:SetVertexColor(1, 1, 1, 0.65)
        -- highlightTex fades in on hover via BetterBags's own Alpha animation;
        -- we just swap the texture and tint it to the EUI accent colour.
        bagBtn.highlightTex:SetTexture(BAG_ICON)
        bagBtn.highlightTex:SetTexCoord(0, 1, 0, 1)
        bagBtn.highlightTex:SetSize(18, 18)
        bagBtn.highlightTex:ClearAllPoints()
        bagBtn.highlightTex:SetPoint("CENTER", bagBtn, "CENTER", 0, 0)
        bagBtn.highlightTex:SetVertexColor(ACCENT.r, ACCENT.g, ACCENT.b, 1)
        -- Stop BetterBags' first-time tutorial bounce so the initial state is
        -- white-at-rest, not accent. The hover fade-in animation still works.
        local tutorialAnim = _G["BetterBagsBagButtonTextureHighlightAnim"]
        if tutorialAnim then tutorialAnim:Stop() end
        bagBtn.highlightTex:SetAlpha(0)

        -- Shift title right: 8px left pad + 18px icon + 6px gap = 32
        d.title:ClearAllPoints()
        d.title:SetPoint("LEFT", d, "TOPLEFT", 32, -(TOPBAR_H * 0.5))

        -- Footer strip flush with the bag edges (matches EllesmereUIBags footer).
        -- BetterBags' bottomBar has 6px insets on all sides and is 20px tall,
        -- so the footer covers 6+20=26px from the bag bottom at full width on d.
        local footerBg = d:CreateTexture(nil, "BACKGROUND", nil, 1)
        footerBg:SetColorTexture(0, 0, 0, 0.35)
        footerBg:SetPoint("BOTTOMLEFT",  d, "BOTTOMLEFT",  0, 0)
        footerBg:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 0, 0)
        footerBg:SetHeight(26)

        local footerSep = d:CreateTexture(nil, "OVERLAY", nil, 7)
        footerSep:SetColorTexture(1, 1, 1, 0.08)
        footerSep:SetPoint("BOTTOMLEFT",  d, "BOTTOMLEFT",  0, 26)
        footerSep:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 0, 26)
        footerSep:SetHeight(Px())

        -- Currency icon crop: remove the 1-2px border baked into WoW icon BLPs.
        -- grid.Update calls SetTexture on each icon on every refresh, which resets
        -- TexCoord to (0,1,0,1), so we hook Update to reapply the crop each time.
        local grid = frame.Owner and frame.Owner.currencyIconGrid
        if grid then
            local function cropCurrencyIcons()
                for _, item in pairs(grid.iconIndex) do
                    if item.icon then
                        item.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                    end
                end
            end
            local origUpdate = grid.Update
            grid.Update = function(self, ...)
                origUpdate(self, ...)
                cropCurrencyIcons()
            end
            cropCurrencyIcons()
        end

        decoratorFrames[key] = d
    end,

    Simple = function(frame)
        local key = frame:GetName()
        local d = decoratorFrames[key]
        if d then d:Show(); return end

        d = MakeDecoration(frame, key, true)

        local close = MakeCloseButton(d, function() frame:Hide() end)
        close:SetPoint("RIGHT", d, "TOPRIGHT", -6, -(TOPBAR_H * 0.5))

        decoratorFrames[key] = d
    end,

    Flat = function(frame)
        local key = frame:GetName()
        local d = decoratorFrames[key]
        if d then d:Show(); return end

        d = MakeDecoration(frame, key, false)
        decoratorFrames[key] = d
    end,

    Opacity = function(frame, alpha)
        local d = decoratorFrames[frame:GetName()]
        if d then d:SetAlpha(alpha / 100) end
    end,

    -- Category section headers: Expressway, slightly dimmed (EllesmereUI TEXT_DIM style)
    SectionFont = function(font)
        font:SetFont(FontPath(), 11, "OUTLINE")
        font:SetTextColor(1, 1, 1, 0.55)
    end,

    SetTitle = function(frame, title)
        local d = decoratorFrames[frame:GetName()]
        if d and d.title then d.title:SetText(title) end
    end,

    ToggleSearch = function(frame, shown)
        local d = decoratorFrames[frame:GetName()]
        if d and d.search then d.search:SetShown(shown) end
    end,

    Tab = function(tab)
        local key = tab:GetName()
        local d = tabCache[key]
        if d then d:Show(); return d end

        d = themes.CreateDefaultTabDecoration(tab)

        -- Suppress every atlas-based texture the template created.
        -- Named-field suppression misses extras added by InsecureActionButtonTemplate;
        -- looping all regions catches everything. Lock SetAlpha so Blizzard's
        -- OnEnter hover script (PanelTemplates_HighlightTab) can't restore them.
        for i = 1, select("#", d:GetRegions()) do
            local r = select(i, d:GetRegions())
            if r.GetAtlas then
                local a = r:GetAtlas()
                if a and a ~= "" then
                    r:SetTexture(nil)
                    r:SetAlpha(0)
                    r.SetAlpha = function() end
                end
            end
        end

        -- Flat dark background matching the window panel
        local bg = d:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(PANEL_R, PANEL_G, PANEL_B, 1)

        -- Accent underline at bottom edge, 1px, hidden until selected
        local uLine = d:CreateTexture(nil, "OVERLAY", nil, 6)
        uLine:SetTexture(WHITE)
        uLine:SetVertexColor(ACCENT.r, ACCENT.g, ACCENT.b, 1)
        uLine:SetPoint("BOTTOMLEFT",  d, "BOTTOMLEFT",  0, 0)
        uLine:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 0, 0)
        uLine:SetHeight(Px())
        uLine:Hide()

        -- Restyle d.Text in place — BetterBags calls SetText/SetAlpha on it in
        -- ResizeTabByIndex which runs AFTER our callback returns, so we cannot
        -- replace the FontString. Instead hook SetText to reapply our colour.
        local isSelected = false
        if d.Text then
            d.Text:SetFont(FontPath(), 10, "")
            d.Text:SetShadowColor(0, 0, 0, 0)
            d.Text:SetTextColor(1, 1, 1, 0.5)
            local origSetText = d.Text.SetText
            d.Text.SetText = function(self, text)
                origSetText(self, text)
                self:SetTextColor(1, 1, 1, isSelected and 1 or 0.5)
            end
        end

        -- ResizeTabByIndex creates decoration.tabIcon for icon-only tabs AFTER
        -- our callback returns. Defer one frame to catch and replace it.
        local OPEN_ICON = (EUI.MEDIA_PATH or "Interface\\AddOns\\EllesmereUI\\media\\") .. "icons\\eui-open.png"
        C_Timer.After(0, function()
            if d.tabIcon then
                d.tabIcon:Hide()
                d.tabIcon:SetTexture(nil)
                -- Lock: prevent BetterBags re-showing the atlas on subsequent resizes
                d.tabIcon.Show     = function() end
                d.tabIcon.SetAtlas = function() end
                if not d.euiIcon then
                    local icon = d:CreateTexture(nil, "OVERLAY", nil, 7)
                    icon:SetTexture(OPEN_ICON)
                    icon:SetSize(14, 14)
                    icon:SetPoint("CENTER", d, "CENTER", 0, 0)
                    icon:SetVertexColor(1, 1, 1, 0.5)
                    d.euiIcon = icon
                end
                d.euiIcon:Show()
            end
        end)

        -- LeftActive Show/Hide drives underline + text/icon colour
        if d.LeftActive then
            local origShow = d.LeftActive.Show
            local origHide = d.LeftActive.Hide
            d.LeftActive.Show = function(self)
                origShow(self); isSelected = true
                uLine:Show()
                if d.Text then d.Text:SetTextColor(1, 1, 1, 1) end
                if d.euiIcon then d.euiIcon:SetVertexColor(ACCENT.r, ACCENT.g, ACCENT.b, 1) end
            end
            d.LeftActive.Hide = function(self)
                origHide(self); isSelected = false
                uLine:Hide()
                if d.Text then d.Text:SetTextColor(1, 1, 1, 0.5) end
                if d.euiIcon then d.euiIcon:SetVertexColor(1, 1, 1, 0.5) end
            end
        end

        tabCache[key] = d
        return d
    end,

    Reset = function()
        for _, d in pairs(decoratorFrames) do d:Hide() end
        for _, b in pairs(itemButtonCache) do b:Hide() end
        for _, t in pairs(tabCache) do t:Hide() end
    end,

    -- ── Item button ───────────────────────────────────────────────────────────

    ItemButton = function(item)
        local buttonName = item.button:GetName()
        local cached = itemButtonCache[buttonName]
        if cached then cached:Show(); return cached end

        local button = themes.CreateBlankItemButtonDecoration(item.frame, "EllesmereUI", buttonName)
        local bpx = Px()

        -- ── Suppress quality border ────────────────────────────────────────
        -- SetAlpha(0) is immune to C-level Show() that SetItemButtonQuality fires.
        -- Locking SetAlpha prevents BetterBags from restoring visibility.
        button.IconBorder:SetAlpha(0)
        button.IconBorder.SetAlpha = function() end

        -- ── Suppress slot background ───────────────────────────────────────
        local nt = button:GetNormalTexture()
        if nt then nt:SetAlpha(0); nt.SetAlpha = function() end end

        -- ── Suppress new-item effects ──────────────────────────────────────
        -- Hide + alpha 0 + lock Show/SetAlpha so BetterBags can't re-enable them.
        if button.NewItemTexture then
            button.NewItemTexture:Hide()
            button.NewItemTexture:SetAlpha(0)
            button.NewItemTexture.SetAlpha = function() end
            button.NewItemTexture.Show     = function() end
        end
        if button.BattlepayItemTexture then
            button.BattlepayItemTexture:Hide()
            button.BattlepayItemTexture:SetAlpha(0)
            button.BattlepayItemTexture.SetAlpha = function() end
            button.BattlepayItemTexture.Show     = function() end
        end
        if button.flash then
            button.flash:Hide()
            button.flash:SetAlpha(0)
            button.flash.SetAlpha = function() end
            button.flash.Show     = function() end
        end
        if button.newitemglowAnim then button.newitemglowAnim:Stop() end

        -- ── Highlight / pushed textures ────────────────────────────────────
        -- Anchor HighlightTexture to full button (prevents bleeding past icon).
        local ht = button:GetHighlightTexture()
        if ht then ht:ClearAllPoints(); ht:SetAllPoints(button) end

        -- PushedTexture: flat white at 15% — EllesmereUI's own press-state style.
        local pt = button:GetPushedTexture()
        if pt then
            pt:SetAtlas(nil)
            pt:SetTexture(WHITE)
            pt:SetVertexColor(1, 1, 1, 0.08)
            pt:SetTexCoord(0, 1, 0, 1)
            pt:ClearAllPoints(); pt:SetAllPoints(button)
        end

        -- ── IconMask removal ───────────────────────────────────────────────
        -- ContainerFrameItemButtonTemplate clips the icon into a rounded square
        -- via IconMask. RemoveMaskTexture + shrink eliminates the clip permanently.
        local iconTex = button.icon or button.IconTexture
        if iconTex and button.IconMask then
            iconTex:RemoveMaskTexture(button.IconMask)
            button.IconMask:Hide()
            button.IconMask:SetTexture(nil)
            button.IconMask:ClearAllPoints()
            button.IconMask:SetSize(0.001, 0.001)
        end

        -- ── Icon ───────────────────────────────────────────────────────────
        -- Anchor to full button, then crop the 1-2px border baked into WoW BLPs.
        -- Hook SetTexture so the crop survives every icon update.
        if iconTex then
            iconTex:ClearAllPoints()
            iconTex:SetAllPoints(button)
            local origSet = iconTex.SetTexture
            iconTex.SetTexture = function(self, ...)
                origSet(self, ...)
                self:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end

        -- ── Quality-colored inset border ───────────────────────────────────
        -- 4 WHITE8X8 strips at OVERLAY sublevel 7 (max). Default grey; color
        -- is driven by intercepting the SetVertexColor/Hide calls that
        -- SetItemButtonQuality directs at IconBorder after ItemButton() returns.
        local top = button:CreateTexture(nil, "OVERLAY", nil, 7)
        top:SetTexture(WHITE); top:SetVertexColor(0.25, 0.25, 0.25, 1)
        top:SetPoint("TOPLEFT",  button, "TOPLEFT",  0,    0)
        top:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0,    0)
        top:SetHeight(bpx)

        local bot = button:CreateTexture(nil, "OVERLAY", nil, 7)
        bot:SetTexture(WHITE); bot:SetVertexColor(0.25, 0.25, 0.25, 1)
        bot:SetPoint("BOTTOMLEFT",  button, "BOTTOMLEFT",  0, 0)
        bot:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
        bot:SetHeight(bpx)

        local lft = button:CreateTexture(nil, "OVERLAY", nil, 7)
        lft:SetTexture(WHITE); lft:SetVertexColor(0.25, 0.25, 0.25, 1)
        lft:SetPoint("TOPLEFT",    button, "TOPLEFT",    0, -bpx)
        lft:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0,  bpx)
        lft:SetWidth(bpx)

        local rgt = button:CreateTexture(nil, "OVERLAY", nil, 7)
        rgt:SetTexture(WHITE); rgt:SetVertexColor(0.25, 0.25, 0.25, 1)
        rgt:SetPoint("TOPRIGHT",    button, "TOPRIGHT",    0, -bpx)
        rgt:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0,  bpx)
        rgt:SetWidth(bpx)

        local lines = {top, bot, lft, rgt}

        -- SetItemButtonQuality calls IconBorder:SetVertexColor(r,g,b) for uncommon+
        -- and IconBorder:Hide() for common/poor. Intercept both to drive our border.
        button.IconBorder.SetVertexColor = function(_, r, g, b)
            for i = 1, 4 do lines[i]:SetVertexColor(r, g, b, 1) end
        end
        button.IconBorder.Hide = function()
            for i = 1, 4 do lines[i]:SetVertexColor(0.25, 0.25, 0.25, 1) end
        end

        itemButtonCache[buttonName] = button
        return button
    end,
}

themes:RegisterTheme("EllesmereUI", euiTheme)
