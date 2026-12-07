-- WrenchLib.lua  v2
-- Style references: Linoria, GamesNeeze, BitchBot, Jan / Papa's World
-- Upload to GitHub raw, loadstring() it.

local WrenchLib = {}
WrenchLib.__index = WrenchLib

-- ─────────────────────────── Services ───────────────────────────
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local CoreGui          = game:GetService("CoreGui")
local LocalPlayer      = Players.LocalPlayer

-- ─────────────────────────── Theme ──────────────────────────────
local T = {
    Bg           = Color3.fromRGB(13,  13,  18),   -- window background
    BgDark       = Color3.fromRGB(8,   8,   12),   -- menu bar / watermark bar
    Surface      = Color3.fromRGB(20,  20,  28),   -- section bg
    SurfaceHover = Color3.fromRGB(28,  28,  38),
    Border       = Color3.fromRGB(45,  45,  60),
    BorderLight  = Color3.fromRGB(60,  60,  80),
    Accent       = Color3.fromRGB(110, 80,  240),
    AccentDim    = Color3.fromRGB(75,  52,  170),
    AccentDark   = Color3.fromRGB(40,  30,  90),
    Text         = Color3.fromRGB(220, 220, 232),
    TextDim      = Color3.fromRGB(130, 130, 150),
    TextOff      = Color3.fromRGB(70,  70,  90),
    Danger       = Color3.fromRGB(210, 55,  55),
    Success      = Color3.fromRGB(50,  200, 100),
    CheckOn      = Color3.fromRGB(110, 80,  240),
    CheckOff     = Color3.fromRGB(30,  30,  42),
    SliderFill   = Color3.fromRGB(110, 80,  240),
    SliderBack   = Color3.fromRGB(30,  30,  42),
    ScrollBar    = Color3.fromRGB(55,  55,  75),
    WmBar        = Color3.fromRGB(10,  10,  16),
}

local F      = Enum.Font.GothamMedium
local FB     = Enum.Font.GothamBold
local FS     = Enum.Font.GothamSemibold
local TI     = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TI_F   = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- ─────────────────────────── Helpers ────────────────────────────
local function tw(o, p, i)   TweenService:Create(o, i or TI, p):Play() end
local function clamp(v,a,b)  return math.max(a, math.min(b, v)) end
local function round(v, s)   s = s or 1; return math.floor(v/s + 0.5)*s end

local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k,v in pairs(props) do o[k]=v end
    if parent then o.Parent = parent end
    return o
end

local function corner(r, p)
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end

local function stroke(col, thick, trans, p)
    return new("UIStroke", { Color=col or T.Border, Thickness=thick or 1, Transparency=trans or 0 }, p)
end

local function pad(t, r, b, l, p)
    return new("UIPadding", {
        PaddingTop=UDim.new(0,t), PaddingRight=UDim.new(0,r),
        PaddingBottom=UDim.new(0,b), PaddingLeft=UDim.new(0,l)
    }, p)
end

local function listLayout(dir, spacing, halign, p)
    local o = new("UIListLayout", {
        FillDirection       = dir or Enum.FillDirection.Vertical,
        SortOrder           = Enum.SortOrder.LayoutOrder,
        Padding             = UDim.new(0, spacing or 0),
        HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
    }, p)
    return o
end

local function makeDraggable(frame, handle)
    handle = handle or frame
    local drag, dInput, dStart, startPos = false, nil, nil, nil
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            drag=true; dStart=i.Position; startPos=frame.Position
        end
    end)
    handle.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then drag=false end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseMovement then dInput=i end
    end)
    RunService.Heartbeat:Connect(function()
        if drag and dInput and dStart then
            local d = dInput.Position - dStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

-- Forward declaration — body defined after CreateWindow
local attachSectionAPI

-- ─────────────────────── Checkbox widget ────────────────────────
-- Small 12×12 square, border, filled with accent when ON
local function makeCheckbox(parent, value)
    local box = new("Frame", {
        BackgroundColor3 = value and T.CheckOn or T.CheckOff,
        Size             = UDim2.new(0, 13, 0, 13),
        BorderSizePixel  = 0,
    }, parent)
    corner(2, box)
    stroke(value and T.Accent or T.Border, 1, 0, box)
    local tick = new("TextLabel", {
        BackgroundTransparency = 1,
        Size                   = UDim2.new(1, 0, 1, 0),
        Font                   = FB,
        TextSize               = 10,
        TextColor3             = Color3.fromRGB(255,255,255),
        Text                   = value and "✓" or "",
        TextXAlignment         = Enum.TextXAlignment.Center,
    }, box)
    return box, tick
end

-- ════════════════════════════════════════════════════════════════
--  WINDOW
-- ════════════════════════════════════════════════════════════════
function WrenchLib:CreateWindow(opts)
    opts = opts or {}
    local Title       = opts.Title      or "WrenchLib"
    local SubTitle    = opts.SubTitle   or ""
    local Width       = opts.Width      or 500
    local Height      = opts.Height     or 420
    local MenuStyle   = opts.MenuStyle  or "topbar"  -- "topbar" | "sidebar"
    local ToggleKey   = opts.ToggleKey  or Enum.KeyCode.RightShift
    local Watermark   = opts.Watermark  or nil
    local WmEnabled   = opts.WatermarkEnabled ~= false

    -- merge custom theme
    if opts.Theme then for k,v in pairs(opts.Theme) do T[k]=v end end

    -- ── ScreenGui ──
    local sg
    pcall(function()
        if CoreGui:FindFirstChild("WL_"..Title) then CoreGui:FindFirstChild("WL_"..Title):Destroy() end
        sg = new("ScreenGui", { Name="WL_"..Title, ResetOnSpawn=false,
            ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=999,
            IgnoreGuiInset=true }, CoreGui)
    end)
    if not sg then
        sg = new("ScreenGui", { Name="WL_"..Title, ResetOnSpawn=false,
            ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=999,
            IgnoreGuiInset=true }, LocalPlayer.PlayerGui)
    end

    -- ── Watermark bar (top of screen, full width, Linoria style) ──
    local wmBar = new("Frame", {
        Name             = "WmBar",
        BackgroundColor3 = T.WmBar,
        Size             = UDim2.new(0, 0, 0, 22),
        AutomaticSize    = Enum.AutomaticSize.X,
        Position         = UDim2.new(0, 0, 0, 0),
        BorderSizePixel  = 0,
        Visible          = WmEnabled and Watermark ~= nil,
    }, sg)
    stroke(T.Border, 1, 0, wmBar)
    pad(0, 10, 0, 10, wmBar)

    local wmLabel = new("TextLabel", {
        BackgroundTransparency = 1,
        Font                   = FS,
        TextSize               = 11,
        TextColor3             = T.TextDim,
        Text                   = Watermark or "",
        Size                   = UDim2.new(0, 0, 1, 0),
        AutomaticSize          = Enum.AutomaticSize.X,
        TextXAlignment         = Enum.TextXAlignment.Left,
    }, wmBar)

    makeDraggable(wmBar)

    -- ── Main frame ──
    local MENUBAR_H = 24  -- top menu bar height (tab row)
    local main = new("Frame", {
        Name             = "Main",
        BackgroundColor3 = T.Bg,
        Size             = UDim2.new(0, Width, 0, Height),
        Position         = UDim2.new(0.5, -(Width/2), 0.5, -(Height/2)),
        BorderSizePixel  = 0,
        ClipsDescendants = true,
    }, sg)
    corner(4, main)
    stroke(T.Border, 1, 0, main)

    -- ── Title / menu bar across top ──
    local menuBar = new("Frame", {
        Name             = "MenuBar",
        BackgroundColor3 = T.BgDark,
        Size             = UDim2.new(1, 0, 0, MENUBAR_H),
        BorderSizePixel  = 0,
    }, main)
    -- bottom border line
    new("Frame", {
        BackgroundColor3 = T.Border,
        Size             = UDim2.new(1, 0, 0, 1),
        Position         = UDim2.new(0, 0, 1, -1),
        BorderSizePixel  = 0,
    }, menuBar)

    -- title text
    local titleLabel = new("TextLabel", {
        BackgroundTransparency = 1,
        Font                   = FB,
        TextSize               = 12,
        TextColor3             = T.Text,
        Text                   = Title .. (SubTitle ~= "" and ("  |  "..SubTitle) or ""),
        Position               = UDim2.new(0, 10, 0, 0),
        Size                   = UDim2.new(0, 160, 1, 0),
        TextXAlignment         = Enum.TextXAlignment.Left,
    }, menuBar)

    -- accent underline on title
    new("Frame", {
        BackgroundColor3 = T.Accent,
        Size             = UDim2.new(0, 2, 0, 10),
        Position         = UDim2.new(0, 6, 0.5, -5),
        BorderSizePixel  = 0,
    }, menuBar)

    -- tab button container (right of title, horizontal row)
    local tabRow = new("Frame", {
        BackgroundTransparency = 1,
        Position               = UDim2.new(0, 170, 0, 0),
        Size                   = UDim2.new(1, -210, 1, 0),
    }, menuBar)
    listLayout(Enum.FillDirection.Horizontal, 2, Enum.HorizontalAlignment.Left, tabRow)

    -- close button
    local closeBtn = new("TextButton", {
        BackgroundTransparency = 1,
        Size                   = UDim2.new(0, 28, 1, 0),
        Position               = UDim2.new(1, -30, 0, 0),
        Font                   = FB,
        TextSize               = 13,
        TextColor3             = T.TextOff,
        Text                   = "✕",
        BorderSizePixel        = 0,
        AutoButtonColor        = false,
    }, menuBar)
    closeBtn.MouseButton1Click:Connect(function() sg:Destroy() end)
    closeBtn.MouseEnter:Connect(function() tw(closeBtn, { TextColor3=T.Danger }) end)
    closeBtn.MouseLeave:Connect(function() tw(closeBtn, { TextColor3=T.TextOff }) end)

    makeDraggable(main, menuBar)

    -- ── Content area (below menu bar) ──
    local contentArea = new("Frame", {
        BackgroundTransparency = 1,
        Position               = UDim2.new(0, 0, 0, MENUBAR_H),
        Size                   = UDim2.new(1, 0, 1, -MENUBAR_H),
        ClipsDescendants       = true,
    }, main)

    -- toggle visibility
    local visible = true
    UserInputService.InputBegan:Connect(function(i, gpe)
        if gpe then return end
        if i.KeyCode == ToggleKey then
            visible = not visible
            main.Visible = visible
        end
    end)

    -- ── Window object ──
    local win = { _tabs={}, _active=nil, _sg=sg, _wmBar=wmBar, _wmLabel=wmLabel }

    -- ════════════════════════════════════════════════════════════
    --  AddTab
    -- ════════════════════════════════════════════════════════════
    function win:AddTab(label)
        local tab = { _sections={}, _cols=nil }

        -- tab button in menu bar
        local btn = new("TextButton", {
            BackgroundColor3 = T.BgDark,
            Size             = UDim2.new(0, 0, 1, 0),
            AutomaticSize    = Enum.AutomaticSize.X,
            BorderSizePixel  = 0,
            AutoButtonColor  = false,
            Text             = "",
        }, tabRow)
        pad(0, 12, 0, 12, btn)

        local btnLbl = new("TextLabel", {
            BackgroundTransparency = 1,
            Font                   = FS,
            TextSize               = 12,
            TextColor3             = T.TextDim,
            Text                   = label,
            Size                   = UDim2.new(1, 0, 1, 0),
            TextXAlignment         = Enum.TextXAlignment.Center,
        }, btn)

        -- active underline
        local underline = new("Frame", {
            BackgroundColor3 = T.Accent,
            Size             = UDim2.new(1, 0, 0, 2),
            Position         = UDim2.new(0, 0, 1, -2),
            BorderSizePixel  = 0,
            Visible          = false,
        }, btn)

        -- scrolling page
        local page = new("ScrollingFrame", {
            BackgroundTransparency = 1,
            Position               = UDim2.new(0, 0, 0, 0),
            Size                   = UDim2.new(1, 0, 1, 0),
            CanvasSize             = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize    = Enum.AutomaticSize.Y,
            ScrollBarThickness     = 3,
            ScrollBarImageColor3   = T.ScrollBar,
            BorderSizePixel        = 0,
            Visible                = false,
        }, contentArea)
        pad(8, 8, 8, 8, page)
        listLayout(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Left, page)
        tab._page = page

        local function activate()
            for _, t in pairs(win._tabs) do
                tw(t._btn, { BackgroundColor3=T.BgDark })
                t._btnLbl.TextColor3 = T.TextDim
                t._underline.Visible = false
                t._page.Visible      = false
            end
            tw(btn, { BackgroundColor3=T.Surface })
            btnLbl.TextColor3    = T.Text
            underline.Visible    = true
            page.Visible         = true
            win._active          = tab
        end

        tab._btn       = btn
        tab._btnLbl    = btnLbl
        tab._underline = underline

        btn.MouseButton1Click:Connect(activate)
        btn.MouseEnter:Connect(function()
            if win._active ~= tab then tw(btn, { BackgroundColor3=T.Surface }) end
        end)
        btn.MouseLeave:Connect(function()
            if win._active ~= tab then tw(btn, { BackgroundColor3=T.BgDark }) end
        end)

        if #win._tabs == 0 then activate() end
        table.insert(win._tabs, tab)

        -- ════════════════════════════════════════════════════════
        --  AddLeftColumn / AddRightColumn → two-column layout
        --  Returns a column object that has the same AddSection API
        -- ════════════════════════════════════════════════════════
        local function makeColumnHost()
            local colHost = new("Frame", {
                BackgroundTransparency = 1,
                Size                   = UDim2.new(1, 0, 0, 0),
                AutomaticSize          = Enum.AutomaticSize.Y,
                BorderSizePixel        = 0,
            }, page)
            listLayout(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, colHost)

            local cols = {}

            local function addCol()
                local col = {}
                local colFrame = new("Frame", {
                    BackgroundTransparency = 1,
                    Size                   = UDim2.new(0.5, -3, 0, 0),
                    AutomaticSize          = Enum.AutomaticSize.Y,
                    BorderSizePixel        = 0,
                }, colHost)
                listLayout(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Left, colFrame)
                col._frame = colFrame
                attachSectionAPI(col, colFrame, sg)
                table.insert(cols, col)
                return col
            end

            return colHost, addCol
        end

        -- ════════════════════════════════════════════════════════
        --  AddSection
        -- ════════════════════════════════════════════════════════
        function tab:AddSection(label, opts2)
            opts2 = opts2 or {}
            local section = {}

            local sFrame = new("Frame", {
                Name             = "Sec_"..label,
                BackgroundColor3 = T.Surface,
                Size             = UDim2.new(1, 0, 0, 0),
                AutomaticSize    = Enum.AutomaticSize.Y,
                BorderSizePixel  = 0,
            }, page)
            corner(3, sFrame)
            stroke(T.Border, 1, 0, sFrame)

            -- Section header: label centered with lines either side (CheatX style)
            local hdr = new("Frame", {
                BackgroundTransparency = 1,
                Size                   = UDim2.new(1, 0, 0, 20),
                BorderSizePixel        = 0,
            }, sFrame)

            new("Frame", { BackgroundColor3=T.Border, Size=UDim2.new(0.3,-4,0,1),
                Position=UDim2.new(0,4,0.5,0), BorderSizePixel=0 }, hdr)
            new("TextLabel", {
                BackgroundTransparency = 1,
                Font                   = FS,
                TextSize               = 11,
                TextColor3             = T.TextDim,
                Text                   = label,
                Size                   = UDim2.new(0.4, 0, 1, 0),
                Position               = UDim2.new(0.3, 0, 0, 0),
                TextXAlignment         = Enum.TextXAlignment.Center,
            }, hdr)
            new("Frame", { BackgroundColor3=T.Border, Size=UDim2.new(0.3,-4,0,1),
                Position=UDim2.new(0.7,4,0.5,0), BorderSizePixel=0 }, hdr)

            local innerPad = new("Frame", {
                BackgroundTransparency = 1,
                Size                   = UDim2.new(1, 0, 0, 0),
                AutomaticSize          = Enum.AutomaticSize.Y,
                BorderSizePixel        = 0,
            }, sFrame)
            pad(2, 8, 6, 8, innerPad)
            listLayout(Enum.FillDirection.Vertical, 4, Enum.HorizontalAlignment.Left, innerPad)

            section._frame  = sFrame
            section._inner  = innerPad

            attachSectionAPI(section, innerPad, sg)

            table.insert(tab._sections, section)
            return section
        end

        -- Two-column helper exposed on tab
        function tab:AddColumns()
            local colHost = new("Frame", {
                BackgroundTransparency = 1,
                Size                   = UDim2.new(1, 0, 0, 0),
                AutomaticSize          = Enum.AutomaticSize.Y,
                BorderSizePixel        = 0,
            }, page)
            listLayout(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, colHost)

            local function makeCol()
                local col = {}
                local colFrame = new("Frame", {
                    BackgroundTransparency = 1,
                    Size                   = UDim2.new(0.5, -3, 0, 0),
                    AutomaticSize          = Enum.AutomaticSize.Y,
                    BorderSizePixel        = 0,
                }, colHost)
                listLayout(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Left, colFrame)

                function col:AddSection(label)
                    local section = {}
                    local sFrame = new("Frame", {
                        Name             = "Sec_"..label,
                        BackgroundColor3 = T.Surface,
                        Size             = UDim2.new(1, 0, 0, 0),
                        AutomaticSize    = Enum.AutomaticSize.Y,
                        BorderSizePixel  = 0,
                    }, colFrame)
                    corner(3, sFrame)
                    stroke(T.Border, 1, 0, sFrame)

                    local hdr = new("Frame", { BackgroundTransparency=1,
                        Size=UDim2.new(1,0,0,20), BorderSizePixel=0 }, sFrame)
                    new("Frame", { BackgroundColor3=T.Border, Size=UDim2.new(0.3,-4,0,1),
                        Position=UDim2.new(0,4,0.5,0), BorderSizePixel=0 }, hdr)
                    new("TextLabel", {
                        BackgroundTransparency=1, Font=FS, TextSize=11,
                        TextColor3=T.TextDim, Text=label,
                        Size=UDim2.new(0.4,0,1,0), Position=UDim2.new(0.3,0,0,0),
                        TextXAlignment=Enum.TextXAlignment.Center,
                    }, hdr)
                    new("Frame", { BackgroundColor3=T.Border, Size=UDim2.new(0.3,-4,0,1),
                        Position=UDim2.new(0.7,4,0.5,0), BorderSizePixel=0 }, hdr)

                    local innerPad = new("Frame", {
                        BackgroundTransparency=1, Size=UDim2.new(1,0,0,0),
                        AutomaticSize=Enum.AutomaticSize.Y, BorderSizePixel=0,
                    }, sFrame)
                    pad(2,8,6,8,innerPad)
                    listLayout(Enum.FillDirection.Vertical, 4, Enum.HorizontalAlignment.Left, innerPad)

                    section._frame = sFrame
                    section._inner = innerPad
                    attachSectionAPI(section, innerPad, sg)
                    return section
                end
                return col
            end

            return makeCol(), makeCol()
        end

        return tab
    end

    -- ════════════════════════════════════════════════════════════
    --  Watermark API
    -- ════════════════════════════════════════════════════════════
    function win:SetWatermark(text)
        wmLabel.Text    = text or ""
        wmBar.Visible   = text ~= nil and text ~= ""
    end
    function win:SetWatermarkVisible(v) wmBar.Visible = v end

    return win
end

-- ════════════════════════════════════════════════════════════════
--  SECTION WIDGET API  (shared by tab sections AND column sections)
--  Defined after CreateWindow so it's one copy, forward-referenced above.
-- ════════════════════════════════════════════════════════════════
attachSectionAPI = function(section, innerPad, sg)

    -- ── Row helper: label left, value/widget right, same line ──
    local function makeRow(h)
        local row = new("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1,0,0, h or 22),
            BorderSizePixel = 0,
        }, innerPad)
        return row
    end

    local function rowLabel(row, text, dim)
        return new("TextLabel", {
            BackgroundTransparency = 1,
            Font                   = F,
            TextSize               = 12,
            TextColor3             = dim and T.TextDim or T.Text,
            Text                   = text,
            Size                   = UDim2.new(1, -50, 1, 0),
            TextXAlignment         = Enum.TextXAlignment.Left,
        }, row)
    end

    -- ── TOGGLE ──────────────────────────────────────────────────
    function section:AddToggle(id, opts)
        opts = opts or {}
        local lbl      = opts.Text     or id
        local def      = opts.Default  or false
        local tip      = opts.Tooltip  or ""
        local cb       = opts.Callback or function() end
        local value    = def

        local row = makeRow(22)
        rowLabel(row, lbl)

        -- checkbox sits right-aligned
        local cbBox, cbTick = makeCheckbox(row, value)
        cbBox.Position    = UDim2.new(1, -13, 0.5, -6)
        cbBox.AnchorPoint = Vector2.new(0, 0.5)
        cbBox.Position    = UDim2.new(1, -15, 0.5, -7)

        local btn = new("TextButton", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,1,0),
            Text="", BorderSizePixel=0,
        }, row)

        local tog = {}
        local function set(v, silent)
            value = v
            tw(cbBox, { BackgroundColor3 = v and T.CheckOn or T.CheckOff }, TI_F)
            cbTick.Text = v and "✓" or ""
            local s = cbBox:FindFirstChildOfClass("UIStroke")
            if s then s.Color = v and T.Accent or T.Border end
            if not silent then cb(v) end
        end
        btn.MouseButton1Click:Connect(function() set(not value) end)
        btn.MouseEnter:Connect(function() tw(row, { BackgroundColor3=T.SurfaceHover }) end)
        btn.MouseLeave:Connect(function() tw(row, { BackgroundColor3=Color3.fromRGB(0,0,0), }) end)
        -- keep row bg transparent on leave
        btn.MouseLeave:Connect(function() row.BackgroundTransparency=1 end)

        function tog:Set(v,s) set(v,s) end
        function tog:Get() return value end
        return tog
    end

    -- ── SLIDER ──────────────────────────────────────────────────
    -- Label + value on same line above track (Linoria style)
    function section:AddSlider(id, opts)
        opts = opts or {}
        local lbl    = opts.Text     or id
        local mn     = opts.Min      or 0
        local mx     = opts.Max      or 100
        local def    = opts.Default  or mn
        local step   = opts.Step     or 1
        local suf    = opts.Suffix   or ""
        local cb     = opts.Callback or function() end
        local value  = clamp(def, mn, mx)

        -- container: label row + track row
        local cont = new("Frame", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,36),
            BorderSizePixel=0,
        }, innerPad)

        -- top row: label left, value right
        local topRow = new("Frame", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,16),
            BorderSizePixel=0,
        }, cont)
        new("TextLabel", {
            BackgroundTransparency=1, Font=F, TextSize=12,
            TextColor3=T.Text, Text=lbl,
            Size=UDim2.new(0.65,0,1,0),
            TextXAlignment=Enum.TextXAlignment.Left,
        }, topRow)
        local valLbl = new("TextLabel", {
            BackgroundTransparency=1, Font=FS, TextSize=12,
            TextColor3=T.Accent,
            Text=tostring(value)..suf,
            Position=UDim2.new(0.65,0,0,0),
            Size=UDim2.new(0.35,0,1,0),
            TextXAlignment=Enum.TextXAlignment.Right,
        }, topRow)

        -- track
        local track = new("Frame", {
            BackgroundColor3=T.SliderBack,
            Position=UDim2.new(0,0,0,20),
            Size=UDim2.new(1,0,0,6),
            BorderSizePixel=0,
        }, cont)
        corner(50, track)

        local fill = new("Frame", {
            BackgroundColor3=T.SliderFill,
            Size=UDim2.new((value-mn)/(mx-mn),0,1,0),
            BorderSizePixel=0,
        }, track)
        corner(50, fill)

        local sld = {}
        local dragging = false

        local function updateFromX(absX)
            local t = clamp((absX - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            local v = round(mn + t*(mx-mn), step)
            v = clamp(v, mn, mx)
            if v ~= value then
                value = v
                local pct = (value-mn)/(mx-mn)
                tw(fill, { Size=UDim2.new(pct,0,1,0) }, TI_F)
                valLbl.Text = tostring(value)..suf
                cb(value)
            end
        end

        local hitBtn = new("TextButton", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,36),
            Position=UDim2.new(0,0,0,0), Text="", BorderSizePixel=0,
        }, cont)
        hitBtn.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.MouseButton1 then
                dragging=true; updateFromX(i.Position.X)
            end
        end)
        UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
        end)
        UserInputService.InputChanged:Connect(function(i)
            if dragging and i.UserInputType==Enum.UserInputType.MouseMovement then
                updateFromX(i.Position.X)
            end
        end)

        function sld:Set(v, silent)
            value = clamp(round(v,step), mn, mx)
            local pct=(value-mn)/(mx-mn)
            fill.Size=UDim2.new(pct,0,1,0)
            valLbl.Text=tostring(value)..suf
            if not silent then cb(value) end
        end
        function sld:Get() return value end
        return sld
    end

    -- ── DROPDOWN ────────────────────────────────────────────────
    function section:AddDropdown(id, opts)
        opts = opts or {}
        local lbl   = opts.Text     or id
        local items = opts.Values   or {}
        local def   = opts.Default  or (items[1] or "")
        local multi = opts.Multi    or false
        local cb    = opts.Callback or function() end
        local value = multi and {} or def
        if multi and type(def)=="table" then value=def end

        local cont = new("Frame", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,0),
            AutomaticSize=Enum.AutomaticSize.Y, BorderSizePixel=0,
            ClipsDescendants=false,
        }, innerPad)

        -- label row above
        new("TextLabel", {
            BackgroundTransparency=1, Font=F, TextSize=12,
            TextColor3=T.TextDim, Text=lbl,
            Size=UDim2.new(1,0,0,14),
            TextXAlignment=Enum.TextXAlignment.Left,
        }, cont)

        -- button row
        local btnRow = new("Frame", {
            BackgroundColor3=T.BgDark,
            Position=UDim2.new(0,0,0,16),
            Size=UDim2.new(1,0,0,22),
            BorderSizePixel=0,
        }, cont)
        corner(2, btnRow)
        stroke(T.Border, 1, 0, btnRow)

        local function getDisp()
            if multi then
                local t={}; for k in pairs(value) do table.insert(t,k) end
                return #t==0 and "None" or table.concat(t,", ")
            end
            return value~="" and value or "Select..."
        end

        local dispLbl = new("TextLabel", {
            BackgroundTransparency=1, Font=F, TextSize=12,
            TextColor3=T.Text, Text=getDisp(),
            Position=UDim2.new(0,6,0,0),
            Size=UDim2.new(1,-22,1,0),
            TextXAlignment=Enum.TextXAlignment.Left,
            TextTruncate=Enum.TextTruncate.AtEnd,
        }, btnRow)

        local arrow = new("TextLabel", {
            BackgroundTransparency=1, Font=FB, TextSize=12,
            TextColor3=T.TextDim, Text="▾",
            Position=UDim2.new(1,-18,0,0),
            Size=UDim2.new(0,16,1,0),
            TextXAlignment=Enum.TextXAlignment.Center,
        }, btnRow)

        local open=false
        local listFrame = new("Frame", {
            BackgroundColor3=T.BgDark,
            BorderSizePixel=0,
            Position=UDim2.new(0,0,0,40),
            Size=UDim2.new(1,0,0,0),
            AutomaticSize=Enum.AutomaticSize.Y,
            Visible=false,
            ZIndex=20,
        }, cont)
        corner(2, listFrame)
        stroke(T.Accent, 1, 0, listFrame)
        pad(3,4,3,4, listFrame)
        listLayout(Enum.FillDirection.Vertical, 1, Enum.HorizontalAlignment.Left, listFrame)

        local function buildList()
            for _,c in pairs(listFrame:GetChildren()) do
                if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
            end
            for _,item in ipairs(items) do
                local sel = multi and (value[item]==true) or (value==item)
                local r = new("TextButton", {
                    BackgroundColor3=sel and T.AccentDark or T.BgDark,
                    BackgroundTransparency=sel and 0 or 1,
                    Size=UDim2.new(1,0,0,22),
                    Text="", BorderSizePixel=0, AutoButtonColor=false, ZIndex=21,
                }, listFrame)
                corner(2, r)

                new("TextLabel", {
                    BackgroundTransparency=1, Font=sel and FS or F,
                    TextSize=12, TextColor3=sel and T.Text or T.TextDim,
                    Text=(sel and "✓  " or "    ")..item,
                    Position=UDim2.new(0,4,0,0), Size=UDim2.new(1,-8,1,0),
                    TextXAlignment=Enum.TextXAlignment.Left, ZIndex=22,
                }, r)

                r.MouseButton1Click:Connect(function()
                    if multi then value[item] = not value[item] or nil; cb(value)
                    else value=item; listFrame.Visible=false; tw(arrow,{Rotation=0}); open=false; cb(value) end
                    dispLbl.Text=getDisp(); buildList()
                end)
                r.MouseEnter:Connect(function() tw(r,{BackgroundColor3=T.SurfaceHover, BackgroundTransparency=0}) end)
                r.MouseLeave:Connect(function() tw(r,{BackgroundColor3=sel and T.AccentDark or T.BgDark, BackgroundTransparency=sel and 0 or 1}) end)
            end
        end
        buildList()

        local openBtn = new("TextButton", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,22),
            Position=UDim2.new(0,0,0,16), Text="", BorderSizePixel=0,
        }, cont)
        openBtn.MouseButton1Click:Connect(function()
            open=not open; listFrame.Visible=open
            tw(arrow, {Rotation=open and 180 or 0}, TI_F)
        end)

        local dd={}
        function dd:Set(v,silent) value=v; dispLbl.Text=getDisp(); buildList(); if not silent then cb(value) end end
        function dd:Get() return value end
        function dd:Refresh(newItems) items=newItems; buildList() end
        return dd
    end

    -- ── BUTTON ──────────────────────────────────────────────────
    function section:AddButton(id, opts)
        opts = opts or {}
        local lbl   = opts.Text     or id
        local style = opts.Style    or "default"
        local cb    = opts.Callback or function() end
        local accent = style=="danger" and T.Danger or T.Accent
        local accentD= style=="danger" and Color3.fromRGB(160,38,38) or T.AccentDim

        local btn = new("TextButton", {
            BackgroundColor3=T.AccentDark,
            Size=UDim2.new(1,0,0,22),
            Text="", BorderSizePixel=0, AutoButtonColor=false,
        }, innerPad)
        corner(2, btn)
        stroke(accent, 1, 0, btn)

        new("TextLabel", {
            BackgroundTransparency=1, Font=FS, TextSize=12,
            TextColor3=accent, Text=lbl,
            Size=UDim2.new(1,0,1,0),
            TextXAlignment=Enum.TextXAlignment.Center,
        }, btn)

        btn.MouseButton1Click:Connect(function()
            cb()
            tw(btn, {BackgroundColor3=accent}, TI_F)
            task.delay(0.12, function() tw(btn, {BackgroundColor3=T.AccentDark}) end)
        end)
        btn.MouseEnter:Connect(function() tw(btn, {BackgroundColor3=T.AccentDim}) end)
        btn.MouseLeave:Connect(function() tw(btn, {BackgroundColor3=T.AccentDark}) end)

        local b={}
        function b:SetText(t)
            for _,c in pairs(btn:GetChildren()) do
                if c:IsA("TextLabel") then c.Text=t end
            end
        end
        return b
    end

    -- ── TEXTBOX ─────────────────────────────────────────────────
    function section:AddTextbox(id, opts)
        opts = opts or {}
        local lbl   = opts.Text         or id
        local def   = opts.Default      or ""
        local ph    = opts.Placeholder  or ""
        local num   = opts.Numeric      or false
        local cof   = opts.ClearOnFocus ~= false
        local cb    = opts.Callback     or function() end

        local cont = new("Frame", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,38),
            BorderSizePixel=0,
        }, innerPad)

        new("TextLabel", {
            BackgroundTransparency=1, Font=F, TextSize=12,
            TextColor3=T.TextDim, Text=lbl,
            Size=UDim2.new(1,0,0,14),
            TextXAlignment=Enum.TextXAlignment.Left,
        }, cont)

        local bg = new("Frame", {
            BackgroundColor3=T.BgDark,
            Position=UDim2.new(0,0,0,16),
            Size=UDim2.new(1,0,0,22),
            BorderSizePixel=0,
        }, cont)
        corner(2, bg)
        local str = stroke(T.Border, 1, 0, bg)

        local box = new("TextBox", {
            BackgroundTransparency=1, Font=F, TextSize=12,
            TextColor3=T.Text, PlaceholderText=ph,
            PlaceholderColor3=T.TextOff, Text=def,
            Position=UDim2.new(0,6,0,0), Size=UDim2.new(1,-12,1,0),
            TextXAlignment=Enum.TextXAlignment.Left,
            ClearTextOnFocus=cof,
        }, bg)

        box.Focused:Connect(function() str.Color=T.Accent end)
        box.FocusLost:Connect(function(enter)
            str.Color=T.Border
            local v = box.Text
            if num then v=tonumber(v) or 0 end
            cb(v, enter)
        end)

        local tb={}
        function tb:Set(v) box.Text=tostring(v) end
        function tb:Get() return box.Text end
        return tb
    end

    -- ── KEYBIND ─────────────────────────────────────────────────
    function section:AddKeybind(id, opts)
        opts = opts or {}
        local lbl   = opts.Text     or id
        local def   = opts.Default  or Enum.KeyCode.Unknown
        local cb    = opts.Callback or function() end
        local value = def
        local binding = false

        local row = makeRow(22)
        new("TextLabel", {
            BackgroundTransparency=1, Font=F, TextSize=12,
            TextColor3=T.Text, Text=lbl,
            Size=UDim2.new(1,-70,1,0),
            TextXAlignment=Enum.TextXAlignment.Left,
        }, row)

        local kbtn = new("TextButton", {
            BackgroundColor3=T.BgDark,
            Size=UDim2.new(0,62,0,16),
            Position=UDim2.new(1,-64,0.5,-8),
            Font=FS, TextSize=11, TextColor3=T.Accent,
            Text="["..def.Name.."]",
            BorderSizePixel=0, AutoButtonColor=false,
        }, row)
        corner(2, kbtn)
        stroke(T.Border, 1, 0, kbtn)

        kbtn.MouseButton1Click:Connect(function()
            binding=true; kbtn.Text="[...]"; kbtn.TextColor3=T.TextDim
        end)
        UserInputService.InputBegan:Connect(function(i, gpe)
            if binding then
                if i.UserInputType==Enum.UserInputType.Keyboard then
                    binding=false; value=i.KeyCode
                    kbtn.Text="["..i.KeyCode.Name.."]"
                    kbtn.TextColor3=T.Accent
                end
            elseif not gpe and i.KeyCode==value and value~=Enum.KeyCode.Unknown then
                cb(value)
            end
        end)

        local kb={}
        function kb:Set(kc,silent) value=kc; kbtn.Text="["..kc.Name.."]"; if not silent then cb(kc) end end
        function kb:Get() return value end
        return kb
    end

    -- ── COLOR PICKER ────────────────────────────────────────────
    function section:AddColorPicker(id, opts)
        opts = opts or {}
        local lbl = opts.Text     or id
        local def = opts.Default  or Color3.fromRGB(255,255,255)
        local cb  = opts.Callback or function() end
        local value = def
        local h,s,v2 = Color3.toHSV(def)
        local open = false

        local cont = new("Frame", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,22),
            AutomaticSize=Enum.AutomaticSize.Y, BorderSizePixel=0,
        }, innerPad)

        local topRow = makeRow(22)
        topRow.Parent = cont

        new("TextLabel", {
            BackgroundTransparency=1, Font=F, TextSize=12,
            TextColor3=T.Text, Text=lbl,
            Size=UDim2.new(1,-24,1,0),
            TextXAlignment=Enum.TextXAlignment.Left,
        }, topRow)

        local swatch = new("Frame", {
            BackgroundColor3=value,
            Size=UDim2.new(0,20,0,14),
            Position=UDim2.new(1,-22,0.5,-7),
            BorderSizePixel=0,
        }, topRow)
        corner(2, swatch)
        stroke(T.Border, 1, 0, swatch)

        -- picker panel
        local panel = new("Frame", {
            BackgroundColor3=T.BgDark,
            BorderSizePixel=0,
            Position=UDim2.new(0,0,0,24),
            Size=UDim2.new(1,0,0,110),
            Visible=false, ZIndex=15,
        }, cont)
        corner(3, panel)
        stroke(T.Accent, 1, 0, panel)
        pad(6,8,6,8, panel)

        -- SV canvas
        local svCanvas = new("ImageLabel", {
            BackgroundColor3=Color3.fromHSV(h,1,1),
            Image="rbxassetid://6523286724",
            Size=UDim2.new(1,0,0,70),
            BorderSizePixel=0, ZIndex=16,
        }, panel)
        corner(2, svCanvas)
        new("ImageLabel", {
            BackgroundTransparency=1,
            Image="rbxassetid://6523286726",
            ImageColor3=Color3.fromRGB(0,0,0),
            Size=UDim2.new(1,0,1,0), ZIndex=17,
        }, svCanvas)

        local svHandle = new("Frame", {
            BackgroundColor3=Color3.fromRGB(255,255,255),
            Size=UDim2.new(0,8,0,8), AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.new(s,0,1-v2,0),
            BorderSizePixel=0, ZIndex=18,
        }, svCanvas)
        corner(50, svHandle)
        stroke(Color3.fromRGB(0,0,0), 1, 0, svHandle)

        -- hue bar
        local hueBar = new("ImageLabel", {
            Image="rbxassetid://6523286738",
            BackgroundColor3=Color3.fromRGB(255,255,255),
            Position=UDim2.new(0,0,0,78),
            Size=UDim2.new(1,0,0,8),
            BorderSizePixel=0, ZIndex=16,
        }, panel)
        corner(50, hueBar)

        local hueHandle = new("Frame", {
            BackgroundColor3=Color3.fromRGB(255,255,255),
            Size=UDim2.new(0,8,0,12), AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.new(h,0,0.5,0),
            BorderSizePixel=0, ZIndex=17,
        }, hueBar)
        corner(50, hueHandle)
        stroke(Color3.fromRGB(0,0,0),1,0,hueHandle)

        local function applyColor()
            value=Color3.fromHSV(h,s,v2)
            swatch.BackgroundColor3=value
            svCanvas.BackgroundColor3=Color3.fromHSV(h,1,1)
            cb(value)
        end

        local hueDrag,svDrag=false,false
        local hueBtn=new("TextButton",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),Text="",BorderSizePixel=0,ZIndex=18},hueBar)
        local svBtn =new("TextButton",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),Text="",BorderSizePixel=0,ZIndex=19},svCanvas)
        hueBtn.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then hueDrag=true end end)
        svBtn.InputBegan:Connect(function(i)  if i.UserInputType==Enum.UserInputType.MouseButton1 then svDrag=true  end end)
        UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.MouseButton1 then hueDrag=false; svDrag=false end
        end)
        UserInputService.InputChanged:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.MouseMovement then
                if hueDrag then
                    h=clamp((i.Position.X-hueBar.AbsolutePosition.X)/hueBar.AbsoluteSize.X,0,1)
                    hueHandle.Position=UDim2.new(h,0,0.5,0); applyColor()
                elseif svDrag then
                    s =clamp((i.Position.X-svCanvas.AbsolutePosition.X)/svCanvas.AbsoluteSize.X,0,1)
                    v2=1-clamp((i.Position.Y-svCanvas.AbsolutePosition.Y)/svCanvas.AbsoluteSize.Y,0,1)
                    svHandle.Position=UDim2.new(s,0,1-v2,0); applyColor()
                end
            end
        end)

        local swBtn=new("TextButton",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),Text="",BorderSizePixel=0},swatch)
        swBtn.MouseButton1Click:Connect(function()
            open=not open; panel.Visible=open
        end)

        local cp={}
        function cp:Set(c,silent)
            value=c; h,s,v2=Color3.toHSV(c)
            swatch.BackgroundColor3=c
            svCanvas.BackgroundColor3=Color3.fromHSV(h,1,1)
            hueHandle.Position=UDim2.new(h,0,0.5,0)
            svHandle.Position=UDim2.new(s,0,1-v2,0)
            if not silent then cb(c) end
        end
        function cp:Get() return value end
        return cp
    end

    -- ── LABEL ───────────────────────────────────────────────────
    function section:AddLabel(text)
        local lbl = new("TextLabel", {
            BackgroundTransparency=1, Font=F, TextSize=11,
            TextColor3=T.TextDim, Text=text,
            Size=UDim2.new(1,0,0,0),
            AutomaticSize=Enum.AutomaticSize.Y,
            TextXAlignment=Enum.TextXAlignment.Left,
            TextWrapped=true,
        }, innerPad)
        local l={}
        function l:Set(t) lbl.Text=t end
        function l:Get() return lbl.Text end
        return l
    end

    -- ── SEPARATOR ───────────────────────────────────────────────
    function section:AddSeparator()
        new("Frame", {
            BackgroundColor3=T.Border,
            Size=UDim2.new(1,0,0,1),
            BorderSizePixel=0,
        }, innerPad)
    end
end

-- ════════════════════════════════════════════════════════════════
--  Wire attachSectionAPI forward references
--  (Lua closures: tab:AddSection and col:AddSection both call it
--   as an upvalue; it's defined after CreateWindow is defined,
--   so we patch the upvalue chain via a module-level local that
--   both close over at definition time — this works because Lua
--   resolves upvalues at call time, not definition time.)
-- ════════════════════════════════════════════════════════════════
-- The function is already defined above and referenced directly
-- by name inside tab:AddSection and col:AddSection closures.
-- No extra patching needed in Luau.

-- ════════════════════════════════════════════════════════════════
--  NOTIFICATION
-- ════════════════════════════════════════════════════════════════
local nSg, nList
local function ensureNotifSg()
    if nSg and nSg.Parent then return end
    pcall(function()
        nSg = new("ScreenGui", { Name="WL_Notifs", ResetOnSpawn=false,
            DisplayOrder=1000, IgnoreGuiInset=true }, CoreGui)
    end)
    if not nSg then
        nSg = new("ScreenGui", { Name="WL_Notifs", ResetOnSpawn=false,
            DisplayOrder=1000, IgnoreGuiInset=true }, LocalPlayer.PlayerGui)
    end
    nList = new("Frame", {
        BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,1),
        Position=UDim2.new(1,-12,1,-12),
        Size=UDim2.new(0,270,1,-24),
    }, nSg)
    local ll = listLayout(Enum.FillDirection.Vertical, 5, Enum.HorizontalAlignment.Left, nList)
    ll.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

local typeCol = {
    info    = Color3.fromRGB(110,80,240),
    success = Color3.fromRGB(50,200,100),
    warning = Color3.fromRGB(220,160,30),
    error   = Color3.fromRGB(210,55,55),
}

function WrenchLib:Notify(opts)
    opts = opts or {}
    local title = opts.Title    or "Notice"
    local text  = opts.Text     or ""
    local dur   = opts.Duration or 4
    local ntype = opts.Type     or "info"
    local ac    = typeCol[ntype] or typeCol.info
    ensureNotifSg()

    local card = new("Frame", {
        BackgroundColor3=T.Surface,
        Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,
        BorderSizePixel=0,
        BackgroundTransparency=1,
    }, nList)
    corner(3, card)
    stroke(ac, 1, 0.4, card)
    pad(8,10,8,10, card)
    listLayout(Enum.FillDirection.Vertical, 3, Enum.HorizontalAlignment.Left, card)

    -- left accent bar
    new("Frame", {
        BackgroundColor3=ac, Size=UDim2.new(0,2,1,-16),
        Position=UDim2.new(0,0,0,8), BorderSizePixel=0, ZIndex=2,
    }, card)

    new("TextLabel", {
        BackgroundTransparency=1, Font=FB, TextSize=12,
        TextColor3=T.Text, Text=title,
        Size=UDim2.new(1,0,0,14),
        TextXAlignment=Enum.TextXAlignment.Left,
    }, card)
    new("TextLabel", {
        BackgroundTransparency=1, Font=F, TextSize=11,
        TextColor3=T.TextDim, Text=text,
        Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextWrapped=true,
    }, card)

    -- progress bar
    local pbg = new("Frame", {
        BackgroundColor3=T.SliderBack,
        Size=UDim2.new(1,0,0,2), BorderSizePixel=0,
    }, card)
    corner(50,pbg)
    local pf = new("Frame", {
        BackgroundColor3=ac,
        Size=UDim2.new(1,0,1,0), BorderSizePixel=0,
    }, pbg)
    corner(50,pf)

    tw(card, {BackgroundTransparency=0})
    TweenService:Create(pf, TweenInfo.new(dur, Enum.EasingStyle.Linear), {Size=UDim2.new(0,0,1,0)}):Play()
    task.delay(dur, function()
        tw(card, {BackgroundTransparency=1})
        task.wait(0.15); card:Destroy()
    end)
end

return WrenchLib
