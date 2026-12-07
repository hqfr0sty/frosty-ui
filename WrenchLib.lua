-- WrenchLib.lua
-- A Roblox UI library in the style of Linoria / GamesNeeze / BitchBot / Jan
-- Upload this file to your GitHub raw and loadstring it.
-- Compatible with Synapse X, KRNL, Fluxus, ScriptWare, and similar executors.

local WrenchLib = {}
WrenchLib.__index = WrenchLib

-- ─────────────────────────── Services ───────────────────────────
local Players        = game:GetService("Players")
local RunService     = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService   = game:GetService("TweenService")
local HttpService    = game:GetService("HttpService")
local CoreGui        = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- ─────────────────────────── Defaults ───────────────────────────
local THEME = {
    Background      = Color3.fromRGB(18,  18,  22),
    Surface         = Color3.fromRGB(26,  26,  32),
    SurfaceHover    = Color3.fromRGB(34,  34,  42),
    Border          = Color3.fromRGB(50,  50,  62),
    Accent          = Color3.fromRGB(120, 87, 255),  -- purple
    AccentDim       = Color3.fromRGB(80,  57, 180),
    Text            = Color3.fromRGB(230, 230, 240),
    TextDim         = Color3.fromRGB(140, 140, 160),
    TextDisabled    = Color3.fromRGB(80,  80,  100),
    Toggle_ON       = Color3.fromRGB(120, 87, 255),
    Toggle_OFF      = Color3.fromRGB(50,  50,  62),
    Slider_Fill     = Color3.fromRGB(120, 87, 255),
    Slider_Back     = Color3.fromRGB(40,  40,  52),
    Danger          = Color3.fromRGB(220, 60,  60),
    TitleBar        = Color3.fromRGB(20,  20,  26),
    TabSelected     = Color3.fromRGB(120, 87, 255),
    TabIdle         = Color3.fromRGB(30,  30,  38),
    ScrollBar       = Color3.fromRGB(60,  60,  80),
}

local FONT           = Enum.Font.GothamMedium
local FONT_BOLD      = Enum.Font.GothamBold
local FONT_SEMI      = Enum.Font.GothamSemibold
local TWEEN_INFO     = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_FAST     = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- ─────────────────────────── Utility ────────────────────────────
local function tween(obj, props, info)
    TweenService:Create(obj, info or TWEEN_INFO, props):Play()
end

local function new(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do
        obj[k] = v
    end
    if parent then obj.Parent = parent end
    return obj
end

local function lerp(a, b, t) return a + (b - a) * t end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local function round(v, dec)
    local m = 10^(dec or 0)
    return math.floor(v * m + 0.5) / m
end

local function makeCorner(radius, parent)
    return new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function makePadding(t, r, b, l, parent)
    return new("UIPadding", {
        PaddingTop    = UDim.new(0, t),
        PaddingRight  = UDim.new(0, r),
        PaddingBottom = UDim.new(0, b),
        PaddingLeft   = UDim.new(0, l),
    }, parent)
end

local function makeStroke(color, thickness, transparency, parent)
    return new("UIStroke", {
        Color        = color or THEME.Border,
        Thickness    = thickness or 1,
        Transparency = transparency or 0,
    }, parent)
end

local function makeListLayout(dir, padding, fillDir, parent)
    return new("UIListLayout", {
        FillDirection     = dir or Enum.FillDirection.Vertical,
        SortOrder         = Enum.SortOrder.LayoutOrder,
        Padding           = UDim.new(0, padding or 0),
        HorizontalAlignment = fillDir and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left,
    }, parent)
end

-- ─────────────────────────── Dragging ───────────────────────────
local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos  = frame.Position
        end
    end)
    handle.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)
    RunService.Heartbeat:Connect(function()
        if dragging and dragInput and dragStart then
            local delta = dragInput.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- ─────────────────────────── Tooltip ────────────────────────────
local tooltipFrame, tooltipLabel
local function ensureTooltip(screenGui)
    if tooltipFrame then return end
    tooltipFrame = new("Frame", {
        Name = "WrenchTooltip",
        BackgroundColor3 = Color3.fromRGB(28, 28, 36),
        BorderSizePixel  = 0,
        Size             = UDim2.new(0, 180, 0, 28),
        Visible          = false,
        ZIndex           = 50,
    }, screenGui)
    makeCorner(5, tooltipFrame)
    makeStroke(THEME.Border, 1, 0, tooltipFrame)
    tooltipLabel = new("TextLabel", {
        BackgroundTransparency = 1,
        Size                   = UDim2.new(1, -10, 1, 0),
        Position               = UDim2.new(0, 6, 0, 0),
        Font                   = FONT,
        TextSize               = 11,
        TextColor3             = THEME.TextDim,
        TextXAlignment         = Enum.TextXAlignment.Left,
        ZIndex                 = 51,
    }, tooltipFrame)
end

local function attachTooltip(obj, text, screenGui)
    if not text or text == "" then return end
    ensureTooltip(screenGui)
    obj.MouseEnter:Connect(function()
        tooltipLabel.Text     = text
        tooltipFrame.Visible  = true
        local ms = UserInputService:GetMouseLocation()
        tooltipFrame.Position = UDim2.new(0, ms.X + 12, 0, ms.Y - 34)
    end)
    obj.MouseLeave:Connect(function()
        tooltipFrame.Visible = false
    end)
    RunService.Heartbeat:Connect(function()
        if tooltipFrame.Visible then
            local ms = UserInputService:GetMouseLocation()
            tooltipFrame.Position = UDim2.new(0, ms.X + 12, 0, ms.Y - 34)
        end
    end)
end

-- ════════════════════════════════════════════════════════════════
--  WINDOW
-- ════════════════════════════════════════════════════════════════
function WrenchLib:CreateWindow(options)
    options = options or {}
    local Title       = options.Title       or "WrenchLib"
    local SubTitle    = options.SubTitle    or ""
    local TabWidth    = options.TabWidth    or 140
    local Width       = options.Width       or 560
    local Height      = options.Height      or 440
    local ToggleKey   = options.ToggleKey   or Enum.KeyCode.RightShift
    local Theme       = options.Theme       or {}
    -- merge custom theme
    for k, v in pairs(Theme) do THEME[k] = v end

    -- ── ScreenGui ──
    local screenGui
    local ok, err = pcall(function()
        -- remove old if re-executing
        if CoreGui:FindFirstChild("WrenchLib_"..Title) then
            CoreGui:FindFirstChild("WrenchLib_"..Title):Destroy()
        end
        screenGui = new("ScreenGui", {
            Name                  = "WrenchLib_"..Title,
            ResetOnSpawn          = false,
            ZIndexBehavior        = Enum.ZIndexBehavior.Sibling,
            DisplayOrder          = 999,
            IgnoreGuiInset        = true,
        }, CoreGui)
    end)
    if not ok then
        screenGui = new("ScreenGui", {
            Name                  = "WrenchLib_"..Title,
            ResetOnSpawn          = false,
            ZIndexBehavior        = Enum.ZIndexBehavior.Sibling,
            DisplayOrder          = 999,
            IgnoreGuiInset        = true,
        }, LocalPlayer.PlayerGui)
    end

    -- ── Main frame ──
    local mainFrame = new("Frame", {
        Name              = "Main",
        BackgroundColor3  = THEME.Background,
        Size              = UDim2.new(0, Width, 0, Height),
        Position          = UDim2.new(0.5, -(Width/2), 0.5, -(Height/2)),
        ClipsDescendants  = true,
    }, screenGui)
    makeCorner(8, mainFrame)
    makeStroke(THEME.Border, 1, 0, mainFrame)

    -- ── Title bar ──
    local titleBar = new("Frame", {
        Name             = "TitleBar",
        BackgroundColor3 = THEME.TitleBar,
        Size             = UDim2.new(1, 0, 0, 40),
        BorderSizePixel  = 0,
    }, mainFrame)
    makeCorner(8, titleBar)
    -- bottom corners square (overlay)
    new("Frame", {
        BackgroundColor3 = THEME.TitleBar,
        Position         = UDim2.new(0, 0, 0.5, 0),
        Size             = UDim2.new(1, 0, 0.5, 0),
        BorderSizePixel  = 0,
    }, titleBar)

    -- accent bar left
    local accentBar = new("Frame", {
        BackgroundColor3 = THEME.Accent,
        Size             = UDim2.new(0, 3, 1, -16),
        Position         = UDim2.new(0, 10, 0, 8),
        BorderSizePixel  = 0,
    }, titleBar)
    makeCorner(2, accentBar)

    new("TextLabel", {
        BackgroundTransparency = 1,
        Font                   = FONT_BOLD,
        TextSize               = 14,
        TextColor3             = THEME.Text,
        Text                   = Title,
        Position               = UDim2.new(0, 20, 0, 0),
        Size                   = UDim2.new(0.5, -20, 1, 0),
        TextXAlignment         = Enum.TextXAlignment.Left,
    }, titleBar)

    if SubTitle ~= "" then
        new("TextLabel", {
            BackgroundTransparency = 1,
            Font                   = FONT,
            TextSize               = 11,
            TextColor3             = THEME.TextDim,
            Text                   = SubTitle,
            Position               = UDim2.new(0.5, 0, 0, 0),
            Size                   = UDim2.new(0.5, -12, 1, 0),
            TextXAlignment         = Enum.TextXAlignment.Right,
        }, titleBar)
    end

    -- close button
    local closeBtn = new("TextButton", {
        BackgroundColor3       = Color3.fromRGB(200, 55, 55),
        Size                   = UDim2.new(0, 14, 0, 14),
        Position               = UDim2.new(1, -26, 0.5, -7),
        Text                   = "",
        BorderSizePixel        = 0,
        AutoButtonColor        = false,
    }, titleBar)
    makeCorner(50, closeBtn)
    closeBtn.MouseButton1Click:Connect(function()
        screenGui:Destroy()
    end)
    closeBtn.MouseEnter:Connect(function()
        tween(closeBtn, { BackgroundColor3 = Color3.fromRGB(240, 70, 70) })
    end)
    closeBtn.MouseLeave:Connect(function()
        tween(closeBtn, { BackgroundColor3 = Color3.fromRGB(200, 55, 55) })
    end)

    makeDraggable(mainFrame, titleBar)

    -- ── Body (left tab rail + right content) ──
    local body = new("Frame", {
        Name             = "Body",
        BackgroundTransparency = 1,
        Position         = UDim2.new(0, 0, 0, 40),
        Size             = UDim2.new(1, 0, 1, -40),
    }, mainFrame)

    -- Tab rail
    local tabRail = new("ScrollingFrame", {
        Name                   = "TabRail",
        BackgroundColor3       = THEME.Surface,
        BorderSizePixel        = 0,
        Position               = UDim2.new(0, 0, 0, 0),
        Size                   = UDim2.new(0, TabWidth, 1, 0),
        ScrollBarThickness     = 2,
        ScrollBarImageColor3   = THEME.ScrollBar,
        CanvasSize             = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize    = Enum.AutomaticSize.Y,
        ClipsDescendants       = true,
    }, body)
    makePadding(8, 6, 8, 6, tabRail)
    makeListLayout(Enum.FillDirection.Vertical, 4, false, tabRail)

    -- Content area
    local contentArea = new("Frame", {
        Name             = "ContentArea",
        BackgroundTransparency = 1,
        Position         = UDim2.new(0, TabWidth, 0, 0),
        Size             = UDim2.new(1, -TabWidth, 1, 0),
        ClipsDescendants = true,
    }, body)

    -- divider
    new("Frame", {
        BackgroundColor3 = THEME.Border,
        Position         = UDim2.new(0, TabWidth, 0, 0),
        Size             = UDim2.new(0, 1, 1, 0),
        BorderSizePixel  = 0,
    }, body)

    -- ── Toggle visibility ──
    local visible = true
    UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == ToggleKey then
            visible = not visible
            mainFrame.Visible = visible
        end
    end)

    -- ── Watermark ──
    -- Sits bottom-left of the screen, outside mainFrame so it persists when
    -- the menu is hidden. Draggable. Hidden by default until SetWatermark is called.
    local Watermark        = options.Watermark        or nil   -- string or nil
    local WatermarkEnabled = options.WatermarkEnabled ~= false -- default true if Watermark provided

    local wmFrame = new("Frame", {
        Name             = "WrenchWatermark",
        BackgroundColor3 = THEME.TitleBar,
        Size             = UDim2.new(0, 0, 0, 26),    -- width auto-grows with text
        AutomaticSize    = Enum.AutomaticSize.X,
        Position         = UDim2.new(0, 10, 1, -36),
        BorderSizePixel  = 0,
        Visible          = WatermarkEnabled and Watermark ~= nil,
    }, screenGui)
    makeCorner(5, wmFrame)
    makeStroke(THEME.Border, 1, 0, wmFrame)
    makePadding(0, 10, 0, 10, wmFrame)

    -- accent pip
    local wmPip = new("Frame", {
        BackgroundColor3 = THEME.Accent,
        Size             = UDim2.new(0, 2, 0, 12),
        Position         = UDim2.new(0, 6, 0.5, -6),
        BorderSizePixel  = 0,
    }, wmFrame)
    makeCorner(2, wmPip)

    local wmLabel = new("TextLabel", {
        BackgroundTransparency = 1,
        Font                   = FONT_SEMI,
        TextSize               = 12,
        TextColor3             = THEME.TextDim,
        Text                   = Watermark or "",
        Size                   = UDim2.new(0, 0, 1, 0),
        AutomaticSize          = Enum.AutomaticSize.X,
        TextXAlignment         = Enum.TextXAlignment.Left,
        Position               = UDim2.new(0, 14, 0, 0),
    }, wmFrame)

    makeDraggable(wmFrame)

    -- ── Window object ──
    local window = { _tabs = {}, _activeTab = nil, _screenGui = screenGui, _wmFrame = wmFrame, _wmLabel = wmLabel }

    -- ── AddTab ──
    function window:AddTab(label, icon)
        local tab = {}
        tab._sections = {}
        tab._label    = label

        -- button in rail
        local btn = new("TextButton", {
            Name                   = "Tab_"..label,
            BackgroundColor3       = THEME.TabIdle,
            Size                   = UDim2.new(1, 0, 0, 30),
            Text                   = "",
            BorderSizePixel        = 0,
            AutoButtonColor        = false,
        }, tabRail)
        makeCorner(5, btn)

        local btnIcon = new("TextLabel", {
            BackgroundTransparency = 1,
            Font                   = FONT,
            TextSize               = 13,
            TextColor3             = THEME.TextDim,
            Text                   = (icon and (icon .. "  ") or "") .. label,
            Size                   = UDim2.new(1, 0, 1, 0),
            TextXAlignment         = Enum.TextXAlignment.Center,
        }, btn)

        -- content page
        local page = new("ScrollingFrame", {
            Name                   = "Page_"..label,
            BackgroundTransparency = 1,
            Position               = UDim2.new(0, 0, 0, 0),
            Size                   = UDim2.new(1, 0, 1, 0),
            ScrollBarThickness     = 3,
            ScrollBarImageColor3   = THEME.ScrollBar,
            CanvasSize             = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize    = Enum.AutomaticSize.Y,
            Visible                = false,
            ClipsDescendants       = true,
        }, contentArea)
        makePadding(10, 10, 10, 10, page)
        makeListLayout(Enum.FillDirection.Vertical, 8, false, page)
        tab._page = page

        local function activate()
            -- deactivate all
            for _, t in pairs(window._tabs) do
                tween(t._btn, { BackgroundColor3 = THEME.TabIdle })
                t._btnIcon.TextColor3 = THEME.TextDim
                t._page.Visible       = false
            end
            tween(btn, { BackgroundColor3 = THEME.TabSelected })
            btnIcon.TextColor3 = THEME.Text
            page.Visible       = true
            window._activeTab  = tab
        end

        tab._btn     = btn
        tab._btnIcon = btnIcon

        btn.MouseButton1Click:Connect(activate)
        btn.MouseEnter:Connect(function()
            if window._activeTab ~= tab then
                tween(btn, { BackgroundColor3 = THEME.SurfaceHover })
            end
        end)
        btn.MouseLeave:Connect(function()
            if window._activeTab ~= tab then
                tween(btn, { BackgroundColor3 = THEME.TabIdle })
            end
        end)

        if #window._tabs == 0 then
            activate()
        end
        table.insert(window._tabs, tab)

        -- ── AddSection ──
        function tab:AddSection(sectionLabel)
            local section = {}

            local sectionFrame = new("Frame", {
                Name             = "Section_"..sectionLabel,
                BackgroundColor3 = THEME.Surface,
                Size             = UDim2.new(1, 0, 0, 0),
                AutomaticSize    = Enum.AutomaticSize.Y,
                BorderSizePixel  = 0,
            }, page)
            makeCorner(6, sectionFrame)
            makeStroke(THEME.Border, 1, 0, sectionFrame)
            makePadding(8, 10, 8, 10, sectionFrame)

            local sectionList = makeListLayout(Enum.FillDirection.Vertical, 6, false, sectionFrame)
            sectionList.Padding = UDim.new(0, 6)

            -- Section label
            local sectionHeader = new("TextLabel", {
                Name                   = "Header",
                BackgroundTransparency = 1,
                Font                   = FONT_SEMI,
                TextSize               = 11,
                TextColor3             = THEME.Accent,
                Text                   = sectionLabel:upper(),
                Size                   = UDim2.new(1, 0, 0, 16),
                TextXAlignment         = Enum.TextXAlignment.Left,
                LayoutOrder            = -999,
            }, sectionFrame)

            section._frame = sectionFrame
            section._page  = page

            -- ════════════════════ TOGGLE ════════════════════
            function section:AddToggle(id, options)
                options = options or {}
                local lbl     = options.Text    or id
                local def     = options.Default or false
                local tooltip = options.Tooltip or ""
                local callback= options.Callback or function() end

                local value = def

                local row = new("Frame", {
                    Name             = "Toggle_"..id,
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 28),
                    BorderSizePixel  = 0,
                }, sectionFrame)

                new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 13,
                    TextColor3             = THEME.Text,
                    Text                   = lbl,
                    Size                   = UDim2.new(1, -50, 1, 0),
                    TextXAlignment         = Enum.TextXAlignment.Left,
                }, row)

                local track = new("Frame", {
                    BackgroundColor3 = value and THEME.Toggle_ON or THEME.Toggle_OFF,
                    Size             = UDim2.new(0, 36, 0, 18),
                    Position         = UDim2.new(1, -38, 0.5, -9),
                    BorderSizePixel  = 0,
                }, row)
                makeCorner(50, track)

                local knob = new("Frame", {
                    BackgroundColor3 = THEME.Text,
                    Size             = UDim2.new(0, 12, 0, 12),
                    Position         = value and UDim2.new(0, 21, 0.5, -6) or UDim2.new(0, 3, 0.5, -6),
                    BorderSizePixel  = 0,
                }, track)
                makeCorner(50, knob)

                local btn = new("TextButton", {
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 1, 0),
                    Text             = "",
                    BorderSizePixel  = 0,
                }, row)

                local toggle = {}

                local function set(v, silent)
                    value = v
                    tween(track, { BackgroundColor3 = v and THEME.Toggle_ON or THEME.Toggle_OFF })
                    tween(knob,  { Position = v and UDim2.new(0, 21, 0.5, -6) or UDim2.new(0, 3, 0.5, -6) }, TWEEN_FAST)
                    if not silent then callback(v) end
                end

                btn.MouseButton1Click:Connect(function()
                    set(not value)
                end)

                attachTooltip(row, tooltip, screenGui)

                function toggle:Set(v, silent) set(v, silent) end
                function toggle:Get() return value end

                return toggle
            end

            -- ════════════════════ SLIDER ════════════════════
            function section:AddSlider(id, options)
                options = options or {}
                local lbl      = options.Text     or id
                local min      = options.Min      or 0
                local max      = options.Max      or 100
                local def      = options.Default  or min
                local step     = options.Step     or 1
                local suffix   = options.Suffix   or ""
                local tooltip  = options.Tooltip  or ""
                local callback = options.Callback or function() end

                local value = clamp(def, min, max)

                local container = new("Frame", {
                    Name             = "Slider_"..id,
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 44),
                    BorderSizePixel  = 0,
                }, sectionFrame)

                local topRow = new("Frame", {
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 16),
                    BorderSizePixel  = 0,
                }, container)

                local lblLabel = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 13,
                    TextColor3             = THEME.Text,
                    Text                   = lbl,
                    Size                   = UDim2.new(0.7, 0, 1, 0),
                    TextXAlignment         = Enum.TextXAlignment.Left,
                }, topRow)

                local valLabel = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT_SEMI,
                    TextSize               = 12,
                    TextColor3             = THEME.Accent,
                    Text                   = tostring(value)..suffix,
                    Size                   = UDim2.new(0.3, 0, 1, 0),
                    Position               = UDim2.new(0.7, 0, 0, 0),
                    TextXAlignment         = Enum.TextXAlignment.Right,
                }, topRow)

                local track = new("Frame", {
                    BackgroundColor3 = THEME.Slider_Back,
                    Position         = UDim2.new(0, 0, 0, 24),
                    Size             = UDim2.new(1, 0, 0, 8),
                    BorderSizePixel  = 0,
                }, container)
                makeCorner(50, track)

                local fill = new("Frame", {
                    BackgroundColor3 = THEME.Slider_Fill,
                    Size             = UDim2.new((value - min)/(max - min), 0, 1, 0),
                    BorderSizePixel  = 0,
                }, track)
                makeCorner(50, fill)

                local handle = new("Frame", {
                    BackgroundColor3 = THEME.Text,
                    Size             = UDim2.new(0, 14, 0, 14),
                    AnchorPoint      = Vector2.new(0.5, 0.5),
                    Position         = UDim2.new((value-min)/(max-min), 0, 0.5, 0),
                    BorderSizePixel  = 0,
                }, track)
                makeCorner(50, handle)
                makeStroke(THEME.Accent, 1.5, 0, handle)

                local btnOverlay = new("TextButton", {
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 44),
                    Position         = UDim2.new(0, 0, 0, 0),
                    Text             = "",
                    BorderSizePixel  = 0,
                }, container)

                local slider = {}
                local draggingSlider = false

                local function snapVal(raw)
                    local snapped = round((raw - min) / step) * step + min
                    return clamp(snapped, min, max)
                end

                local function updateFromAbsX(absX)
                    local abs = track.AbsolutePosition.X
                    local sz  = track.AbsoluteSize.X
                    local t   = clamp((absX - abs) / sz, 0, 1)
                    local raw = min + t * (max - min)
                    local v   = snapVal(raw)
                    if v ~= value then
                        value = v
                        local pct = (value - min) / (max - min)
                        fill.Size     = UDim2.new(pct, 0, 1, 0)
                        handle.Position = UDim2.new(pct, 0, 0.5, 0)
                        valLabel.Text = tostring(value)..suffix
                        callback(value)
                    end
                end

                btnOverlay.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        draggingSlider = true
                        updateFromAbsX(input.Position.X)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        draggingSlider = false
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if draggingSlider and input.UserInputType == Enum.UserInputType.MouseMovement then
                        updateFromAbsX(input.Position.X)
                    end
                end)

                attachTooltip(container, tooltip, screenGui)

                function slider:Set(v, silent)
                    value = clamp(snapVal(v), min, max)
                    local pct = (value - min) / (max - min)
                    fill.Size       = UDim2.new(pct, 0, 1, 0)
                    handle.Position = UDim2.new(pct, 0, 0.5, 0)
                    valLabel.Text   = tostring(value)..suffix
                    if not silent then callback(value) end
                end
                function slider:Get() return value end

                return slider
            end

            -- ════════════════════ DROPDOWN ════════════════════
            function section:AddDropdown(id, options)
                options = options or {}
                local lbl      = options.Text     or id
                local items    = options.Values   or {}
                local def      = options.Default  or (items[1] or "")
                local multi    = options.Multi    or false
                local tooltip  = options.Tooltip  or ""
                local callback = options.Callback or function() end

                local value = multi and {} or def
                if multi and def and typeof(def) == "table" then value = def end

                local container = new("Frame", {
                    Name             = "Dropdown_"..id,
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 0),
                    AutomaticSize    = Enum.AutomaticSize.Y,
                    BorderSizePixel  = 0,
                    ClipsDescendants = false,
                }, sectionFrame)

                local topRow = new("Frame", {
                    BackgroundColor3 = THEME.SurfaceHover,
                    Size             = UDim2.new(1, 0, 0, 30),
                    BorderSizePixel  = 0,
                }, container)
                makeCorner(5, topRow)
                makeStroke(THEME.Border, 1, 0, topRow)

                local lblLabel = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 13,
                    TextColor3             = THEME.Text,
                    Text                   = lbl,
                    Position               = UDim2.new(0, 10, 0, 0),
                    Size                   = UDim2.new(0.6, -10, 1, 0),
                    TextXAlignment         = Enum.TextXAlignment.Left,
                }, topRow)

                local function getDisplayText()
                    if multi then
                        local t = {}
                        for _, v in pairs(value) do table.insert(t, v) end
                        return #t == 0 and "None" or table.concat(t, ", ")
                    end
                    return value ~= "" and value or "Select..."
                end

                local valLabel = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 12,
                    TextColor3             = THEME.TextDim,
                    Text                   = getDisplayText(),
                    Position               = UDim2.new(0.6, 0, 0, 0),
                    Size                   = UDim2.new(0.4, -30, 1, 0),
                    TextXAlignment         = Enum.TextXAlignment.Right,
                    TextTruncate           = Enum.TextTruncate.AtEnd,
                }, topRow)

                local arrow = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT_BOLD,
                    TextSize               = 14,
                    TextColor3             = THEME.TextDim,
                    Text                   = "▾",
                    Position               = UDim2.new(1, -26, 0.5, -8),
                    Size                   = UDim2.new(0, 20, 0, 16),
                    TextXAlignment         = Enum.TextXAlignment.Center,
                }, topRow)

                -- dropdown list (shown below)
                local open = false
                local listFrame = new("Frame", {
                    BackgroundColor3 = THEME.Surface,
                    BorderSizePixel  = 0,
                    Position         = UDim2.new(0, 0, 0, 34),
                    Size             = UDim2.new(1, 0, 0, 0),
                    AutomaticSize    = Enum.AutomaticSize.Y,
                    Visible          = false,
                    ZIndex           = 10,
                    ClipsDescendants = true,
                }, container)
                makeCorner(5, listFrame)
                makeStroke(THEME.Accent, 1, 0, listFrame)
                makePadding(4, 4, 4, 4, listFrame)
                makeListLayout(Enum.FillDirection.Vertical, 2, false, listFrame)

                local function buildList()
                    for _, c in pairs(listFrame:GetChildren()) do
                        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
                    end
                    for _, item in ipairs(items) do
                        local isSelected = multi and (value[item] == true) or (value == item)
                        local row = new("TextButton", {
                            BackgroundColor3 = isSelected and THEME.AccentDim or Color3.fromRGB(0,0,0,0),
                            BackgroundTransparency = isSelected and 0 or 1,
                            Size             = UDim2.new(1, 0, 0, 26),
                            Text             = "",
                            BorderSizePixel  = 0,
                            AutoButtonColor  = false,
                            ZIndex           = 11,
                        }, listFrame)
                        makeCorner(4, row)

                        local checkMark = new("TextLabel", {
                            BackgroundTransparency = 1,
                            Font                   = FONT_BOLD,
                            TextSize               = 13,
                            TextColor3             = THEME.Accent,
                            Text                   = isSelected and "✓" or " ",
                            Position               = UDim2.new(0, 6, 0, 0),
                            Size                   = UDim2.new(0, 18, 1, 0),
                            TextXAlignment         = Enum.TextXAlignment.Center,
                            ZIndex                 = 12,
                        }, row)

                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Font                   = FONT,
                            TextSize               = 12,
                            TextColor3             = THEME.Text,
                            Text                   = item,
                            Position               = UDim2.new(0, 24, 0, 0),
                            Size                   = UDim2.new(1, -28, 1, 0),
                            TextXAlignment         = Enum.TextXAlignment.Left,
                            ZIndex                 = 12,
                        }, row)

                        row.MouseButton1Click:Connect(function()
                            if multi then
                                value[item] = not value[item] or nil
                                callback(value)
                            else
                                value = item
                                listFrame.Visible = false
                                tween(arrow, { Rotation = 0 })
                                open = false
                                callback(value)
                            end
                            valLabel.Text = getDisplayText()
                            buildList()
                        end)
                        row.MouseEnter:Connect(function()
                            tween(row, { BackgroundTransparency = isSelected and 0 or 0, BackgroundColor3 = THEME.SurfaceHover })
                        end)
                        row.MouseLeave:Connect(function()
                            tween(row, { BackgroundColor3 = isSelected and THEME.AccentDim or THEME.Surface, BackgroundTransparency = isSelected and 0 or 1 })
                        end)
                    end
                end
                buildList()

                local openBtn = new("TextButton", {
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 30),
                    Text             = "",
                    BorderSizePixel  = 0,
                }, topRow)
                openBtn.MouseButton1Click:Connect(function()
                    open = not open
                    listFrame.Visible = open
                    tween(arrow, { Rotation = open and 180 or 0 }, TWEEN_FAST)
                end)

                attachTooltip(container, tooltip, screenGui)

                local dropdown = {}
                function dropdown:Set(v, silent)
                    if multi then value = v else value = v end
                    valLabel.Text = getDisplayText()
                    buildList()
                    if not silent then callback(value) end
                end
                function dropdown:Get() return value end
                function dropdown:Refresh(newItems)
                    items = newItems
                    buildList()
                end

                return dropdown
            end

            -- ════════════════════ BUTTON ════════════════════
            function section:AddButton(id, options)
                options = options or {}
                local lbl      = options.Text     or id
                local tooltip  = options.Tooltip  or ""
                local callback = options.Callback or function() end
                local style    = options.Style    or "default" -- "default" | "danger"

                local accent = style == "danger" and THEME.Danger or THEME.Accent
                local accentDim = style == "danger" and Color3.fromRGB(160, 40, 40) or THEME.AccentDim

                local btn = new("TextButton", {
                    Name             = "Button_"..id,
                    BackgroundColor3 = accent,
                    Size             = UDim2.new(1, 0, 0, 28),
                    Text             = "",
                    BorderSizePixel  = 0,
                    AutoButtonColor  = false,
                }, sectionFrame)
                makeCorner(5, btn)

                new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT_SEMI,
                    TextSize               = 13,
                    TextColor3             = Color3.fromRGB(255, 255, 255),
                    Text                   = lbl,
                    Size                   = UDim2.new(1, 0, 1, 0),
                    TextXAlignment         = Enum.TextXAlignment.Center,
                }, btn)

                btn.MouseButton1Click:Connect(function()
                    callback()
                    tween(btn, { BackgroundColor3 = accentDim }, TWEEN_FAST)
                    task.delay(0.15, function()
                        tween(btn, { BackgroundColor3 = accent })
                    end)
                end)
                btn.MouseEnter:Connect(function()
                    tween(btn, { BackgroundColor3 = accentDim })
                end)
                btn.MouseLeave:Connect(function()
                    tween(btn, { BackgroundColor3 = accent })
                end)

                attachTooltip(btn, tooltip, screenGui)

                local button = {}
                function button:SetText(t) btn.Text = t end
                return button
            end

            -- ════════════════════ TEXTBOX ════════════════════
            function section:AddTextbox(id, options)
                options = options or {}
                local lbl         = options.Text         or id
                local def         = options.Default      or ""
                local placeholder = options.Placeholder  or ""
                local numeric     = options.Numeric      or false
                local clearOnFocus= options.ClearOnFocus ~= false
                local tooltip     = options.Tooltip      or ""
                local callback    = options.Callback     or function() end

                local container = new("Frame", {
                    Name             = "Textbox_"..id,
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 44),
                    BorderSizePixel  = 0,
                }, sectionFrame)

                new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 12,
                    TextColor3             = THEME.TextDim,
                    Text                   = lbl,
                    Size                   = UDim2.new(1, 0, 0, 16),
                    TextXAlignment         = Enum.TextXAlignment.Left,
                }, container)

                local boxBg = new("Frame", {
                    BackgroundColor3 = THEME.SurfaceHover,
                    Position         = UDim2.new(0, 0, 0, 20),
                    Size             = UDim2.new(1, 0, 0, 24),
                    BorderSizePixel  = 0,
                }, container)
                makeCorner(4, boxBg)
                makeStroke(THEME.Border, 1, 0, boxBg)

                local box = new("TextBox", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 12,
                    TextColor3             = THEME.Text,
                    PlaceholderText        = placeholder,
                    PlaceholderColor3      = THEME.TextDisabled,
                    Text                   = def,
                    Size                   = UDim2.new(1, -10, 1, 0),
                    Position               = UDim2.new(0, 6, 0, 0),
                    TextXAlignment         = Enum.TextXAlignment.Left,
                    ClearTextOnFocus       = clearOnFocus,
                }, boxBg)

                box.Focused:Connect(function()
                    tween(boxBg, { BackgroundColor3 = THEME.Surface })
                    makeStroke(THEME.Accent, 1, 0, boxBg)
                end)
                box.FocusLost:Connect(function(enterPressed)
                    tween(boxBg, { BackgroundColor3 = THEME.SurfaceHover })
                    makeStroke(THEME.Border, 1, 0, boxBg)
                    local v = box.Text
                    if numeric then v = tonumber(v) or 0 end
                    callback(v, enterPressed)
                end)

                attachTooltip(container, tooltip, screenGui)

                local textbox = {}
                function textbox:Set(v) box.Text = tostring(v) end
                function textbox:Get() return box.Text end
                return textbox
            end

            -- ════════════════════ KEYBIND ════════════════════
            function section:AddKeybind(id, options)
                options = options or {}
                local lbl      = options.Text     or id
                local def      = options.Default  or Enum.KeyCode.Unknown
                local tooltip  = options.Tooltip  or ""
                local callback = options.Callback or function() end

                local value   = def
                local binding = false

                local row = new("Frame", {
                    Name             = "Keybind_"..id,
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 28),
                    BorderSizePixel  = 0,
                }, sectionFrame)

                new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 13,
                    TextColor3             = THEME.Text,
                    Text                   = lbl,
                    Size                   = UDim2.new(0.65, 0, 1, 0),
                    TextXAlignment         = Enum.TextXAlignment.Left,
                }, row)

                local keyBtn = new("TextButton", {
                    BackgroundColor3 = THEME.SurfaceHover,
                    Size             = UDim2.new(0, 80, 0, 22),
                    Position         = UDim2.new(1, -82, 0.5, -11),
                    Text             = def.Name,
                    Font             = FONT_SEMI,
                    TextSize         = 11,
                    TextColor3       = THEME.Accent,
                    BorderSizePixel  = 0,
                    AutoButtonColor  = false,
                }, row)
                makeCorner(4, keyBtn)
                makeStroke(THEME.Border, 1, 0, keyBtn)

                keyBtn.MouseButton1Click:Connect(function()
                    binding = true
                    keyBtn.Text = "..."
                    keyBtn.TextColor3 = THEME.TextDim
                end)

                UserInputService.InputBegan:Connect(function(input, gpe)
                    if binding then
                        if input.UserInputType == Enum.UserInputType.Keyboard then
                            binding = false
                            value   = input.KeyCode
                            keyBtn.Text       = input.KeyCode.Name
                            keyBtn.TextColor3 = THEME.Accent
                        end
                    elseif not gpe and input.KeyCode == value and value ~= Enum.KeyCode.Unknown then
                        callback(value)
                    end
                end)

                attachTooltip(row, tooltip, screenGui)

                local keybind = {}
                function keybind:Set(kc, silent)
                    value = kc
                    keyBtn.Text       = kc.Name
                    keyBtn.TextColor3 = THEME.Accent
                    if not silent then callback(kc) end
                end
                function keybind:Get() return value end
                return keybind
            end

            -- ════════════════════ COLOR PICKER ════════════════
            function section:AddColorPicker(id, options)
                options = options or {}
                local lbl      = options.Text     or id
                local def      = options.Default  or Color3.fromRGB(255,255,255)
                local tooltip  = options.Tooltip  or ""
                local callback = options.Callback or function() end

                local value = def
                local h, s, v2 = Color3.toHSV(def)
                local open = false

                local container = new("Frame", {
                    Name             = "ColorPicker_"..id,
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 28),
                    AutomaticSize    = Enum.AutomaticSize.Y,
                    BorderSizePixel  = 0,
                }, sectionFrame)

                local topRow = new("Frame", {
                    BackgroundTransparency = 1,
                    Size             = UDim2.new(1, 0, 0, 28),
                    BorderSizePixel  = 0,
                }, container)

                new("TextLabel", {
                    BackgroundTransparency = 1,
                    Font                   = FONT,
                    TextSize               = 13,
                    TextColor3             = THEME.Text,
                    Text                   = lbl,
                    Size                   = UDim2.new(1, -44, 1, 0),
                    TextXAlignment         = Enum.TextXAlignment.Left,
                }, topRow)

                local preview = new("Frame", {
                    BackgroundColor3 = value,
                    Size             = UDim2.new(0, 32, 0, 18),
                    Position         = UDim2.new(1, -34, 0.5, -9),
                    BorderSizePixel  = 0,
                }, topRow)
                makeCorner(4, preview)
                makeStroke(THEME.Border, 1, 0, preview)

                -- picker panel
                local pickerPanel = new("Frame", {
                    BackgroundColor3 = THEME.Surface,
                    BorderSizePixel  = 0,
                    Position         = UDim2.new(0, 0, 0, 32),
                    Size             = UDim2.new(1, 0, 0, 120),
                    Visible          = false,
                    ZIndex           = 5,
                }, container)
                makeCorner(5, pickerPanel)
                makeStroke(THEME.Border, 1, 0, pickerPanel)
                makePadding(6, 8, 6, 8, pickerPanel)

                -- SV square
                local svCanvas = new("ImageLabel", {
                    BackgroundColor3 = Color3.fromHSV(h, 1, 1),
                    Image            = "rbxassetid://6523286724", -- white→transparent gradient
                    ImageColor3      = Color3.fromRGB(255,255,255),
                    Size             = UDim2.new(1, 0, 0, 72),
                    BorderSizePixel  = 0,
                    ZIndex           = 6,
                }, pickerPanel)
                makeCorner(4, svCanvas)

                -- dark overlay for value
                local darkOverlay = new("ImageLabel", {
                    BackgroundTransparency = 1,
                    Image            = "rbxassetid://6523286726",
                    ImageColor3      = Color3.fromRGB(0, 0, 0),
                    Size             = UDim2.new(1, 0, 1, 0),
                    ZIndex           = 7,
                }, svCanvas)

                local svHandle = new("Frame", {
                    BackgroundColor3 = Color3.fromRGB(255,255,255),
                    Size             = UDim2.new(0, 10, 0, 10),
                    AnchorPoint      = Vector2.new(0.5, 0.5),
                    Position         = UDim2.new(s, 0, 1 - v2, 0),
                    BorderSizePixel  = 0,
                    ZIndex           = 8,
                }, svCanvas)
                makeCorner(50, svHandle)
                makeStroke(Color3.fromRGB(0,0,0), 1.5, 0, svHandle)

                -- hue slider
                local hueBar = new("ImageLabel", {
                    Image            = "rbxassetid://6523286738",
                    BackgroundColor3 = Color3.fromRGB(255,255,255),
                    Position         = UDim2.new(0, 0, 0, 80),
                    Size             = UDim2.new(1, 0, 0, 10),
                    BorderSizePixel  = 0,
                    ZIndex           = 6,
                }, pickerPanel)
                makeCorner(50, hueBar)

                local hueHandle = new("Frame", {
                    BackgroundColor3 = Color3.fromRGB(255,255,255),
                    Size             = UDim2.new(0, 10, 0, 14),
                    AnchorPoint      = Vector2.new(0.5, 0.5),
                    Position         = UDim2.new(h, 0, 0.5, 0),
                    BorderSizePixel  = 0,
                    ZIndex           = 7,
                }, hueBar)
                makeCorner(50, hueHandle)
                makeStroke(Color3.fromRGB(0,0,0), 1, 0, hueHandle)

                local function applyColor()
                    value = Color3.fromHSV(h, s, v2)
                    preview.BackgroundColor3 = value
                    svCanvas.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                    callback(value)
                end

                -- hue drag
                local hueDragging = false
                local svDragging  = false

                local hueBtn = new("TextButton", { BackgroundTransparency=1, Size=UDim2.new(1,0,1,0), Text="", BorderSizePixel=0, ZIndex=8 }, hueBar)
                hueBtn.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then hueDragging = true end
                end)
                UserInputService.InputEnded:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        hueDragging = false; svDragging = false
                    end
                end)
                UserInputService.InputChanged:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseMovement then
                        if hueDragging then
                            local abs = hueBar.AbsolutePosition.X
                            local sz  = hueBar.AbsoluteSize.X
                            h = clamp((inp.Position.X - abs) / sz, 0, 1)
                            hueHandle.Position = UDim2.new(h, 0, 0.5, 0)
                            applyColor()
                        elseif svDragging then
                            local abs = svCanvas.AbsolutePosition
                            local sz  = svCanvas.AbsoluteSize
                            s  = clamp((inp.Position.X - abs.X) / sz.X, 0, 1)
                            v2 = 1 - clamp((inp.Position.Y - abs.Y) / sz.Y, 0, 1)
                            svHandle.Position = UDim2.new(s, 0, 1 - v2, 0)
                            applyColor()
                        end
                    end
                end)
                local svBtn = new("TextButton", { BackgroundTransparency=1, Size=UDim2.new(1,0,1,0), Text="", BorderSizePixel=0, ZIndex=9 }, svCanvas)
                svBtn.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then svDragging = true end
                end)

                local previewBtn = new("TextButton", { BackgroundTransparency=1, Size=UDim2.new(1,0,1,0), Text="", BorderSizePixel=0 }, preview)
                previewBtn.MouseButton1Click:Connect(function()
                    open = not open
                    pickerPanel.Visible = open
                end)

                attachTooltip(container, tooltip, screenGui)

                local picker = {}
                function picker:Set(c, silent)
                    value = c
                    h, s, v2 = Color3.toHSV(c)
                    preview.BackgroundColor3 = c
                    svCanvas.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                    hueHandle.Position  = UDim2.new(h, 0, 0.5, 0)
                    svHandle.Position   = UDim2.new(s, 0, 1 - v2, 0)
                    if not silent then callback(c) end
                end
                function picker:Get() return value end
                return picker
            end

            -- ════════════════════ LABEL ════════════════════
            function section:AddLabel(text)
                local lbl = new("TextLabel", {
                    Name             = "Label",
                    BackgroundTransparency = 1,
                    Font             = FONT,
                    TextSize         = 12,
                    TextColor3       = THEME.TextDim,
                    Text             = text,
                    Size             = UDim2.new(1, 0, 0, 20),
                    TextXAlignment   = Enum.TextXAlignment.Left,
                    TextWrapped      = true,
                    AutomaticSize    = Enum.AutomaticSize.Y,
                }, sectionFrame)

                local label = {}
                function label:Set(t) lbl.Text = t end
                function label:Get() return lbl.Text end
                return label
            end

            -- ════════════════════ SEPARATOR ════════════════════
            function section:AddSeparator()
                new("Frame", {
                    BackgroundColor3 = THEME.Border,
                    Size             = UDim2.new(1, 0, 0, 1),
                    BorderSizePixel  = 0,
                }, sectionFrame)
            end

            table.insert(tab._sections, section)
            return section
        end

        return tab
    end

    -- ── AddWatermark / watermark control ──
    --
    -- window:SetWatermark(text)   – update text at any time (e.g. append fps/ping)
    -- window:SetWatermarkVisible(bool) – show/hide without destroying
    --
    function window:SetWatermark(text)
        wmLabel.Text    = text or ""
        wmFrame.Visible = text ~= nil and text ~= ""
    end

    function window:SetWatermarkVisible(v)
        wmFrame.Visible = v
    end

    return window
end

-- ════════════════════════════════════════════════════════════════
--  NOTIFICATION
-- ════════════════════════════════════════════════════════════════
local notifGui
local notifList
local notifQueue = {}

local function ensureNotifGui()
    if notifGui and notifGui.Parent then return end
    local sg
    pcall(function()
        sg = Instance.new("ScreenGui")
        sg.Name            = "WrenchLib_Notifs"
        sg.ResetOnSpawn    = false
        sg.DisplayOrder    = 1000
        sg.IgnoreGuiInset  = true
        sg.Parent          = CoreGui
    end)
    if not sg then
        sg = Instance.new("ScreenGui")
        sg.Name           = "WrenchLib_Notifs"
        sg.ResetOnSpawn   = false
        sg.DisplayOrder   = 1000
        sg.IgnoreGuiInset = true
        sg.Parent         = LocalPlayer.PlayerGui
    end
    notifGui = sg

    notifList = new("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint            = Vector2.new(1, 1),
        Position               = UDim2.new(1, -14, 1, -14),
        Size                   = UDim2.new(0, 280, 1, -28),
    }, notifGui)
    local ll = makeListLayout(Enum.FillDirection.Vertical, 6, false, notifList)
    ll.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

function WrenchLib:Notify(options)
    options = options or {}
    local title    = options.Title    or "Notification"
    local text     = options.Text     or ""
    local duration = options.Duration or 4
    local ntype    = options.Type     or "info" -- "info" | "success" | "warning" | "error"

    local typeColors = {
        info    = THEME.Accent,
        success = Color3.fromRGB(50, 200, 100),
        warning = Color3.fromRGB(230, 170, 30),
        error   = Color3.fromRGB(220, 60, 60),
    }
    local accent = typeColors[ntype] or THEME.Accent

    ensureNotifGui()

    local notif = new("Frame", {
        BackgroundColor3 = THEME.Surface,
        Size             = UDim2.new(1, 0, 0, 0),
        AutomaticSize    = Enum.AutomaticSize.Y,
        BorderSizePixel  = 0,
        BackgroundTransparency = 1,
    }, notifList)
    makeCorner(6, notif)
    makeStroke(accent, 1, 0.3, notif)
    makePadding(10, 12, 10, 12, notif)

    local vl = makeListLayout(Enum.FillDirection.Vertical, 4, false, notif)

    -- accent bar
    new("Frame", {
        BackgroundColor3 = accent,
        Size             = UDim2.new(0, 3, 1, -20),
        Position         = UDim2.new(0, 0, 0, 10),
        BorderSizePixel  = 0,
        ZIndex           = 2,
    }, notif)

    new("TextLabel", {
        BackgroundTransparency = 1,
        Font                   = FONT_BOLD,
        TextSize               = 13,
        TextColor3             = THEME.Text,
        Text                   = title,
        Size                   = UDim2.new(1, 0, 0, 16),
        TextXAlignment         = Enum.TextXAlignment.Left,
    }, notif)

    new("TextLabel", {
        BackgroundTransparency = 1,
        Font                   = FONT,
        TextSize               = 12,
        TextColor3             = THEME.TextDim,
        Text                   = text,
        Size                   = UDim2.new(1, 0, 0, 0),
        AutomaticSize          = Enum.AutomaticSize.Y,
        TextXAlignment         = Enum.TextXAlignment.Left,
        TextWrapped            = true,
    }, notif)

    -- progress bar
    local progressBg = new("Frame", {
        BackgroundColor3 = THEME.Slider_Back,
        Size             = UDim2.new(1, 0, 0, 2),
        BorderSizePixel  = 0,
    }, notif)
    makeCorner(50, progressBg)
    local progressFill = new("Frame", {
        BackgroundColor3 = accent,
        Size             = UDim2.new(1, 0, 1, 0),
        BorderSizePixel  = 0,
    }, progressBg)
    makeCorner(50, progressFill)

    -- fade in
    tween(notif, { BackgroundTransparency = 0 })

    -- progress shrink
    TweenService:Create(progressFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
        Size = UDim2.new(0, 0, 1, 0)
    }):Play()

    task.delay(duration, function()
        tween(notif, { BackgroundTransparency = 1 })
        task.wait(0.2)
        notif:Destroy()
    end)
end

return WrenchLib
