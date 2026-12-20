--[[
    Neokeep | Stretch Resolution | New Year Edition ❄
    Тип: LocalScript (StarterPlayer > StarterPlayerScripts)

    Меню:  RightShift (меняется в Settings)
    Растяг: K (меняется в Stretch)
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UIS              = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Stats            = game:GetService("Stats")

local LP  = Players.LocalPlayer
local RNG = Random.new()

-- убрать предыдущую копию, если скрипт запущен повторно
if _G.NeokeepUnload then pcall(_G.NeokeepUnload) end

----------------------------------------------------------------------
-- СОСТОЯНИЕ
----------------------------------------------------------------------
local S = {
    stretchOn = false,
    preset    = "4:3",
    custom    = 0.75,
    intensity = 100,
    smooth    = true,

    fovOn = false,
    fov   = 70,
    hud   = true,

    snowMenu   = true,
    snowScreen = false,
    density    = 70,
    snowSpeed  = 1,
    wind       = 0,
    garland    = true,
    garlandPal = "Multi",

    menuScale = 100,
}

local Keys = {
    Menu    = Enum.KeyCode.RightShift,
    Stretch = Enum.KeyCode.K,
}

local PRESETS = {
    ["4:3"]   = 4 / 3,
    ["5:4"]   = 5 / 4,
    ["16:10"] = 16 / 10,
    ["3:2"]   = 3 / 2,
    ["1:1"]   = 1,
}

local C = {
    bg       = Color3.fromRGB(19, 20, 26),
    side     = Color3.fromRGB(15, 16, 21),
    row      = Color3.fromRGB(26, 27, 35),
    rowHover = Color3.fromRGB(32, 33, 43),
    off      = Color3.fromRGB(44, 46, 58),
    chip     = Color3.fromRGB(34, 35, 45),
    stroke   = Color3.fromRGB(38, 40, 52),
    text     = Color3.fromRGB(236, 237, 243),
    sub      = Color3.fromRGB(120, 123, 138),
    accent   = Color3.fromRGB(236, 56, 92),
    accentDim= Color3.fromRGB(66, 27, 40),
    selTab   = Color3.fromRGB(28, 29, 38),
}

local conns = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

----------------------------------------------------------------------
-- ХЕЛПЕРЫ
----------------------------------------------------------------------
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function tween(o, t, props)
    TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function lbl(parent, props)
    local d = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }
    for k, v in pairs(props) do d[k] = v end
    return new("TextLabel", d, parent)
end

-- нижний регистр с поддержкой кириллицы (для поиска)
local function lower(s)
    local out = {}
    for _, cp in utf8.codes(s) do
        if cp >= 0x410 and cp <= 0x42F then cp += 32
        elseif cp == 0x401 then cp = 0x451
        elseif cp >= 65 and cp <= 90 then cp += 32 end
        out[#out + 1] = utf8.char(cp)
    end
    return table.concat(out)
end

----------------------------------------------------------------------
-- ROOT GUI
----------------------------------------------------------------------
local PlayerGui = LP:WaitForChild("PlayerGui")
local old = PlayerGui:FindFirstChild("NeokeepStretchGUI")
if old then old:Destroy() end

local Root = new("ScreenGui", {
    Name = "NeokeepStretchGUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 100,
}, PlayerGui)

-- снег на весь экран
local ScreenSnowFrame = new("Frame", {
    Name = "ScreenSnow", Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1, ZIndex = 1, Visible = false,
}, Root)

----------------------------------------------------------------------
-- СНЕГ
----------------------------------------------------------------------
local function Snow(container, maxCount, smin, smax, zindex)
    local self = { Max = maxCount, Density = 0.7, Speed = 1, Wind = 0, Flakes = {} }
    for i = 1, maxCount do
        local depth = RNG:NextNumber()
        local size = smin + (smax - smin) * depth
        local f = new("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.15 + (1 - depth) * 0.5,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(size, size),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ZIndex = zindex,
        }, container)
        corner(f, 99)
        self.Flakes[i] = {
            obj = f, depth = depth,
            x = RNG:NextNumber(), y = RNG:NextNumber(),
            speed = 0.07 + 0.13 * depth,
            amp = RNG:NextNumber(0.004, 0.02),
            freq = RNG:NextNumber(0.6, 1.8),
            phase = RNG:NextNumber(0, math.pi * 2),
        }
    end
    function self.Step(dt, t)
        local active = math.floor(self.Max * self.Density)
        for i, f in ipairs(self.Flakes) do
            if i > active then
                if f.obj.Visible then f.obj.Visible = false end
            else
                if not f.obj.Visible then f.obj.Visible = true end
                f.y += f.speed * self.Speed * dt
                f.x = (f.x + self.Wind * 0.15 * dt * (0.4 + f.depth)) % 1
                if f.y > 1.04 then
                    f.y = -0.04
                    f.x = RNG:NextNumber()
                end
                local sx = f.x + math.sin(t * f.freq + f.phase) * f.amp
                f.obj.Position = UDim2.fromScale(sx, f.y)
            end
        end
    end
    return self
end

local SnowScreen = Snow(ScreenSnowFrame, 140, 2, 6, 1)

----------------------------------------------------------------------
-- АНИМИРОВАННЫЙ ЛОГОТИП (внешнее кольцо + два вращающихся 3D-кольца)
----------------------------------------------------------------------
local function CreateLogo(parent, size, segs, thick)
    local WHITE = Color3.new(1, 1, 1)
    local holder = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
    }, parent)

    -- внешнее кольцо (UIStroke рисуется снаружи рамки)
    local outer = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, -thick * 2, 1, -thick * 2),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, holder)
    corner(outer, 999)
    local outerStroke = new("UIStroke", {
        Color = WHITE, Thickness = thick, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, outer)

    -- внутренние кольца собираются из сегментов
    local defs = {
        { tilt = -0.72, speed = 1.35, phase = 0.0 },
        { tilt = 0.85, speed = -0.9, phase = 2.1 },
    }
    local rings = {}
    for r, d in ipairs(defs) do
        local list = {}
        for i = 1, segs do
            list[i] = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE,
                BorderSizePixel = 0, Size = UDim2.fromOffset(2, thick * 0.9),
            }, holder)
        end
        rings[r] = { list = list, def = d }
    end

    local R = size * 0.5 - thick * 1.6
    local px, py, pz = {}, {}, {}
    local api = { Holder = holder }

    function api.Update(t, alpha)
        outerStroke.Transparency = 1 - alpha
        for _, ring in ipairs(rings) do
            local d = ring.def
            local phi = t * d.speed + d.phase
            local cphi, sphi = math.cos(phi), math.sin(phi)
            local tilt = d.tilt + math.sin(t * 0.5 + d.phase) * 0.18
            local ct, st = math.cos(tilt), math.sin(tilt)
            for i = 0, segs do
                local th = (i / segs) * math.pi * 2
                local lx = R * math.cos(th)
                local ly = R * math.sin(th) * cphi
                px[i] = lx * ct - ly * st
                py[i] = lx * st + ly * ct
                pz[i] = math.sin(th) * sphi
            end
            for i = 1, segs do
                local dx, dy = px[i] - px[i - 1], py[i] - py[i - 1]
                local seg = ring.list[i]
                seg.Position = UDim2.new(0.5, (px[i] + px[i - 1]) * 0.5, 0.5, (py[i] + py[i - 1]) * 0.5)
                seg.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, thick * 0.9)
                seg.Rotation = math.deg(math.atan2(dy, dx))
                -- задняя часть кольца растворяется в темноту
                local z = (pz[i] + pz[i - 1]) * 0.5
                local tr = math.clamp(0.35 - z * 0.65, 0, 0.93)
                seg.BackgroundTransparency = 1 - (1 - tr) * alpha
            end
        end
    end
    api.Update(0, 1)
    return api
end

local LoaderState = { active = false, step = nil }
local sessionStart = os.clock()

local function getPing()
    local ok, v = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return (ok and v) and math.floor(v + 0.5) or 0
end

----------------------------------------------------------------------
-- HUD (ватермарка как в левом верхнем углу на скрине)
----------------------------------------------------------------------
local HUD = new("TextLabel", {
    Name = "HUD",
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 10),
    Size = UDim2.fromOffset(0, 28),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = C.bg,
    BackgroundTransparency = 0.12,
    BorderSizePixel = 0,
    RichText = true,
    Font = Enum.Font.GothamMedium,
    TextSize = 12,
    TextColor3 = C.text,
    Text = "Neokeep",
    ZIndex = 5,
}, Root)
corner(HUD, 7)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, HUD)
new("UIStroke", { Color = C.stroke, Thickness = 1 }, HUD)

----------------------------------------------------------------------
-- ОКНО
----------------------------------------------------------------------
local Window = new("Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(700, 420),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ZIndex = 10,
}, Root)
corner(Window, 12)
new("UIStroke", { Color = C.stroke, Thickness = 1 }, Window)
local WinScale = new("UIScale", { Scale = 1 }, Window)

-- сайдбар
local Sidebar = new("Frame", {
    Size = UDim2.new(0, 160, 1, 0),
    BackgroundColor3 = C.side, BorderSizePixel = 0,
}, Window)
corner(Sidebar, 12)
new("Frame", {  -- прямой правый край сайдбара
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
    Size = UDim2.new(0, 14, 1, 0),
    BackgroundColor3 = C.side, BorderSizePixel = 0,
}, Sidebar)

local MiniHolder = new("Frame", {
    Position = UDim2.fromOffset(16, 17), Size = UDim2.fromOffset(28, 28),
    BackgroundTransparency = 1,
}, Sidebar)
local MiniLogo = CreateLogo(MiniHolder, 28, 32, 2.4)
lbl(Sidebar, { Text = "Neokeep", Font = Enum.Font.GothamBold, TextSize = 16,
    Position = UDim2.fromOffset(50, 18), Size = UDim2.fromOffset(100, 26) })

lbl(Sidebar, {
    Text = "❄ С Новым 2027 годом! ❄",
    TextSize = 11, TextColor3 = Color3.fromRGB(190, 215, 255),
    TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true,
    Position = UDim2.new(0, 8, 1, -46), Size = UDim2.new(1, -16, 0, 34),
})

-- контент
local Content = new("Frame", {
    Position = UDim2.new(0, 172, 0, 0), Size = UDim2.new(1, -184, 1, 0),
    BackgroundTransparency = 1,
}, Window)

local SearchHolder = new("Frame", {
    Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 30),
    BackgroundColor3 = Color3.fromRGB(24, 25, 32), BorderSizePixel = 0,
}, Content)
corner(SearchHolder, 8)
lbl(SearchHolder, { Text = "⌕", TextSize = 16, TextColor3 = C.sub,
    Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(18, 30),
    TextXAlignment = Enum.TextXAlignment.Center })
local Search = new("TextBox", {
    Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -44, 1, 0),
    BackgroundTransparency = 1, Text = "", PlaceholderText = "Search...",
    PlaceholderColor3 = C.sub, TextColor3 = C.text, Font = Enum.Font.GothamMedium,
    TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
}, SearchHolder)

local PageHolder = new("Frame", {
    Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -70),
    BackgroundTransparency = 1,
}, Content)

-- снег внутри окна (клип по скруглению)
local WinSnowClip = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    ClipsDescendants = true, ZIndex = 40,
}, Window)
corner(WinSnowClip, 12)
local SnowWin = Snow(WinSnowClip, 80, 2, 5, 41)

-- гирлянда
local Garland = new("Frame", {
    Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 24),
    BackgroundTransparency = 1, ZIndex = 60,
}, Window)
local PALETTES = {
    Multi = { Color3.fromRGB(255, 70, 90), Color3.fromRGB(70, 220, 120), Color3.fromRGB(255, 205, 80), Color3.fromRGB(90, 160, 255) },
    Warm  = { Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 215, 120), Color3.fromRGB(255, 130, 60) },
    Ice   = { Color3.fromRGB(150, 205, 255), Color3.fromRGB(220, 240, 255), Color3.fromRGB(110, 170, 255) },
}
local bulbs = {}
local BULB_N = 36
for i = 0, BULB_N do
    local a = i / BULB_N
    local sag = math.abs(math.sin(a * math.pi * 6)) * 7 + 3
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(a, 0, 0, 0),
        Size = UDim2.fromOffset(1, sag), BackgroundColor3 = Color3.fromRGB(60, 62, 74),
        BorderSizePixel = 0, ZIndex = 60,
    }, Garland)
    local b = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(a, 0, 0, sag),
        Size = UDim2.fromOffset(6, 9), BorderSizePixel = 0, ZIndex = 61,
    }, Garland)
    corner(b, 4)
    local st = new("UIStroke", { Thickness = 2, Transparency = 0.6 }, b)
    bulbs[#bulbs + 1] = { obj = b, stroke = st, i = i }
end
local function recolorGarland()
    local pal = PALETTES[S.garlandPal]
    for _, b in ipairs(bulbs) do
        local col = pal[(b.i % #pal) + 1]
        b.obj.BackgroundColor3 = col
        b.stroke.Color = col
    end
end
recolorGarland()

----------------------------------------------------------------------
-- ВКЛАДКИ / РЕЕСТР
----------------------------------------------------------------------
local Registry, Pages, Tabs = {}, {}, {}
local CurrentTab
local TabDefs = { { "Stretch", "▣" }, { "Camera", "◉" }, { "Winter", "❄" }, { "Settings", "⚙" } }

local function SelectTab(name)
    CurrentTab = name
    for n, t in pairs(Tabs) do
        local on = (n == name)
        Pages[n].Visible = on
        tween(t.btn, 0.15, { BackgroundTransparency = on and 0 or 1 })
        tween(t.bar, 0.15, { BackgroundTransparency = on and 0 or 1 })
        tween(t.tx, 0.15, { TextColor3 = on and C.text or C.sub })
        tween(t.ic, 0.15, { TextColor3 = on and C.accent or C.sub })
    end
end

for i, def in ipairs(TabDefs) do
    local name, icon = def[1], def[2]
    local btn = new("TextButton", {
        Position = UDim2.new(0, 10, 0, 66 + (i - 1) * 38), Size = UDim2.new(1, -20, 0, 32),
        BackgroundColor3 = C.selTab, BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
    }, Sidebar)
    corner(btn, 7)
    local bar = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(3, 16), BackgroundColor3 = C.accent,
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, btn)
    corner(bar, 2)
    local ic = lbl(btn, { Text = icon, TextSize = 15, TextColor3 = C.sub,
        Position = UDim2.fromOffset(12, 0), Size = UDim2.fromOffset(22, 32),
        TextXAlignment = Enum.TextXAlignment.Center })
    local tx = lbl(btn, { Text = name, TextSize = 13, TextColor3 = C.sub,
        Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -44, 1, 0) })
    Tabs[name] = { btn = btn, bar = bar, ic = ic, tx = tx }

    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, PageHolder)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 1) }, page)
    Pages[name] = page

    btn.MouseButton1Click:Connect(function() SelectTab(name) end)
end

----------------------------------------------------------------------
-- КОМПОНЕНТЫ
----------------------------------------------------------------------
local function baseRow(tab, name, desc, height, iconChar)
    local row = new("Frame", {
        Name = name, Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = C.row, BorderSizePixel = 0,
        LayoutOrder = #Registry + 1,
    }, Pages[tab])
    corner(row, 7)
    local bar = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0, 23),
        Size = UDim2.fromOffset(3, 24), BackgroundColor3 = C.accent,
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, row)
    corner(bar, 2)
    local icon = lbl(row, {
        Text = iconChar or "✦", TextSize = 16, TextColor3 = C.sub, Font = Enum.Font.GothamBold,
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0, 23),
        Size = UDim2.fromOffset(22, 22), TextXAlignment = Enum.TextXAlignment.Center,
    })
    local title = lbl(row, {
        Text = name, TextSize = 13, Position = UDim2.fromOffset(44, 8),
        Size = UDim2.new(1, -130, 0, 16),
    })
    local d = lbl(row, {
        Text = desc, TextSize = 11, TextColor3 = C.sub,
        Position = UDim2.fromOffset(44, 25), Size = UDim2.new(1, -60, 0, 14),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    table.insert(Registry, { frame = row, tab = tab, key = lower(name .. " " .. desc) })
    return { row = row, bar = bar, icon = icon, title = title, desc = d }
end

local function hoverable(btn, row)
    btn.MouseEnter:Connect(function() tween(row, 0.12, { BackgroundColor3 = C.rowHover }) end)
    btn.MouseLeave:Connect(function() tween(row, 0.12, { BackgroundColor3 = C.row }) end)
end

local function Toggle(tab, name, desc, default, cb)
    local r = baseRow(tab, name, desc, 46)
    local btn = new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, ZIndex = 2,
    }, r.row)
    hoverable(btn, r.row)

    local pill = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(32, 16), BackgroundColor3 = C.off, BorderSizePixel = 0,
    }, r.row)
    corner(pill, 8)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, pill)
    corner(knob, 6)

    local api = { State = default }
    function api.Set(v, fire)
        api.State = v
        tween(r.bar, 0.15, { BackgroundTransparency = v and 0 or 1 })
        tween(r.icon, 0.15, { TextColor3 = v and C.accent or C.sub })
        tween(r.title, 0.15, { TextColor3 = v and C.accent or C.text })
        tween(pill, 0.15, { BackgroundColor3 = v and C.accent or C.off })
        tween(knob, 0.15, { Position = v and UDim2.new(0, 18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) })
        if fire then cb(v) end
    end
    btn.MouseButton1Click:Connect(function() api.Set(not api.State, true) end)
    api.Set(default, false)
    return api
end

local function Slider(tab, name, desc, min, max, default, step, suffix, cb)
    local r = baseRow(tab, name, desc, 60)
    local decimals = step >= 1 and 0 or (step >= 0.1 and 1 or 2)
    local valLbl = lbl(r.row, {
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.accent,
        Position = UDim2.new(1, -90, 0, 8), Size = UDim2.fromOffset(76, 16),
        TextXAlignment = Enum.TextXAlignment.Right,
    })
    local track = new("Frame", {
        Position = UDim2.new(0, 44, 0, 46), Size = UDim2.new(1, -62, 0, 4),
        BackgroundColor3 = C.off, BorderSizePixel = 0,
    }, r.row)
    corner(track, 2)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BorderSizePixel = 0 }, track)
    corner(fill, 2)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0, ZIndex = 3,
    }, track)
    corner(knob, 6)
    local hit = new("TextButton", {
        Position = UDim2.new(0, 44, 0, 38), Size = UDim2.new(1, -62, 0, 20),
        BackgroundTransparency = 1, Text = "", ZIndex = 4,
    }, r.row)

    local function set(v, fire)
        v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        local a = (v - min) / (max - min)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        valLbl.Text = string.format("%." .. decimals .. "f", v) .. suffix
        if fire then cb(v) end
    end
    local dragging = false
    local function fromX(x)
        local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        set(min + a * (max - min), true)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            fromX(i.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            fromX(i.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    set(default, false)
end

local function Chips(tab, name, desc, options, default, cb)
    local r = baseRow(tab, name, desc, 78)
    local holder = new("Frame", {
        Position = UDim2.fromOffset(44, 46), Size = UDim2.new(1, -58, 0, 24),
        BackgroundTransparency = 1,
    }, r.row)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, holder)
    local chips = {}
    local function pick(opt, fire)
        for o, b in pairs(chips) do
            local on = (o == opt)
            tween(b, 0.15, { BackgroundColor3 = on and C.accentDim or C.chip, TextColor3 = on and C.accent or C.sub })
        end
        if fire then cb(opt) end
    end
    for i, opt in ipairs(options) do
        local b = new("TextButton", {
            LayoutOrder = i, Size = UDim2.new(0, 62, 1, 0), Text = opt,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.sub,
            BackgroundColor3 = C.chip, AutoButtonColor = false, BorderSizePixel = 0,
        }, holder)
        corner(b, 6)
        chips[opt] = b
        b.MouseButton1Click:Connect(function() pick(opt, true) end)
    end
    pick(default, false)
end

local listening -- { finish = fn }
local function Keybind(tab, name, desc, keyId)
    local r = baseRow(tab, name, desc, 46, "⌨")
    local btn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(96, 24), BackgroundColor3 = C.chip,
        Text = Keys[keyId].Name, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = C.accent, AutoButtonColor = false, BorderSizePixel = 0,
    }, r.row)
    corner(btn, 6)
    btn.MouseButton1Click:Connect(function()
        btn.Text = "..."
        listening = {
            finish = function(kc)
                if kc and kc ~= Enum.KeyCode.Escape then Keys[keyId] = kc end
                btn.Text = Keys[keyId].Name
                listening = nil
            end,
        }
    end)
end

local function Button(tab, name, desc, icon, cb)
    local r = baseRow(tab, name, desc, 46, icon)
    local btn = new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, ZIndex = 2,
    }, r.row)
    hoverable(btn, r.row)
    btn.MouseButton1Click:Connect(cb)
end

----------------------------------------------------------------------
-- ЛОГИКА РАСТЯГА
----------------------------------------------------------------------
local curMult = 1
local wasFov = false

local function targetMult()
    if not S.stretchOn then return 1 end
    local cam = workspace.CurrentCamera
    local vp = cam.ViewportSize
    local screen = vp.X / vp.Y
    local m
    if S.preset == "Custom" then
        m = S.custom
    else
        m = PRESETS[S.preset] / screen
    end
    return 1 + (m - 1) * (S.intensity / 100)
end

RunService:BindToRenderStep("NeokeepStretch", Enum.RenderPriority.Camera.Value + 1, function(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end

    local target = targetMult()
    if S.smooth then
        curMult += (target - curMult) * math.clamp(dt * 12, 0, 1)
    else
        curMult = target
    end

    if S.fovOn then
        cam.FieldOfView = S.fov
        wasFov = true
    elseif wasFov then
        cam.FieldOfView = 70
        wasFov = false
    end

    if math.abs(curMult - 1) > 0.0005 then
        cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, curMult, 0, 0, 0, 1)
    end
end)

----------------------------------------------------------------------
-- СТРАНИЦЫ
----------------------------------------------------------------------
-- STRETCH
local StretchToggle = Toggle("Stretch", "Stretch Resolution", "Растягивает картинку по горизонтали, как в КС", S.stretchOn,
    function(v) S.stretchOn = v end)
Chips("Stretch", "Формат", "Выбор соотношения сторон растяга",
    { "4:3", "5:4", "16:10", "3:2", "1:1", "Custom" }, S.preset,
    function(v) S.preset = v end)
Slider("Stretch", "Сила растяга", "Насколько сильно применяется выбранный формат",
    0, 100, S.intensity, 1, "%", function(v) S.intensity = v end)
Slider("Stretch", "Custom растяг", "Свой множитель высоты для формата Custom",
    0.3, 1.2, S.custom, 0.01, "x", function(v) S.custom = v end)
Toggle("Stretch", "Плавный переход", "Плавно включает и выключает растяг", S.smooth,
    function(v) S.smooth = v end)
Keybind("Stretch", "Бинд растяга", "Клавиша быстрого включения растяга", "Stretch")

-- CAMERA
Toggle("Camera", "Custom FOV", "Позволяет менять угол обзора камеры", S.fovOn,
    function(v) S.fovOn = v end)
Slider("Camera", "FOV", "Угол обзора камеры",
    30, 120, S.fov, 1, "°", function(v) S.fov = v end)
Toggle("Camera", "Watermark", "Показывает ник, FPS и формат в углу экрана", S.hud,
    function(v) S.hud = v; HUD.Visible = v end)

-- WINTER
Toggle("Winter", "Снег в меню", "Анимированный снегопад внутри окна", S.snowMenu,
    function(v) S.snowMenu = v; WinSnowClip.Visible = v end)
Toggle("Winter", "Снег на экране", "Лёгкий снегопад поверх всей игры", S.snowScreen,
    function(v) S.snowScreen = v; ScreenSnowFrame.Visible = v end)
Slider("Winter", "Плотность снега", "Количество снежинок",
    5, 100, S.density, 1, "%", function(v)
        S.density = v
        SnowWin.Density = v / 100
        SnowScreen.Density = v / 100
    end)
Slider("Winter", "Скорость снега", "Как быстро падают снежинки",
    0.2, 3, S.snowSpeed, 0.1, "x", function(v)
        S.snowSpeed = v
        SnowWin.Speed = v
        SnowScreen.Speed = v
    end)
Slider("Winter", "Ветер", "Сносит снег влево или вправо",
    -1, 1, S.wind, 0.05, "", function(v)
        S.wind = v
        SnowWin.Wind = v
        SnowScreen.Wind = v
    end)
Toggle("Winter", "Гирлянда", "Мигающая новогодняя гирлянда на окне", S.garland,
    function(v) S.garland = v; Garland.Visible = v end)
Chips("Winter", "Цвет гирлянды", "Палитра лампочек",
    { "Multi", "Warm", "Ice" }, S.garlandPal,
    function(v) S.garlandPal = v; recolorGarland() end)

-- SETTINGS
Keybind("Settings", "Открыть меню", "Клавиша показа и скрытия меню", "Menu")
Slider("Settings", "Масштаб меню", "Размер окна интерфейса",
    70, 130, S.menuScale, 1, "%", function(v)
        S.menuScale = v
        WinScale.Scale = v / 100
    end)

local function Unload()
    pcall(function() RunService:UnbindFromRenderStep("NeokeepStretch") end)
    for _, c in ipairs(conns) do c:Disconnect() end
    local cam = workspace.CurrentCamera
    if cam and S.fovOn then cam.FieldOfView = 70 end
    Root:Destroy()
    _G.NeokeepUnload = nil
end
_G.NeokeepUnload = Unload

-- крестик сбоку меню
local CloseBtn = new("TextButton", {
    Name = "Close", Position = UDim2.new(1, 10, 0, 16), Size = UDim2.fromOffset(32, 32),
    BackgroundColor3 = C.bg, Text = "", AutoButtonColor = false,
    BorderSizePixel = 0, ZIndex = 70,
}, Window)
corner(CloseBtn, 16)
new("UIStroke", { Color = C.stroke, Thickness = 1 }, CloseBtn)
local CloseX = lbl(CloseBtn, {
    Text = "✕", TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = C.sub,
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
})
CloseBtn.MouseEnter:Connect(function()
    tween(CloseBtn, 0.15, { BackgroundColor3 = C.accent })
    tween(CloseX, 0.2, { TextColor3 = Color3.new(1, 1, 1), Rotation = 90 })
end)
CloseBtn.MouseLeave:Connect(function()
    tween(CloseBtn, 0.15, { BackgroundColor3 = C.bg })
    tween(CloseX, 0.2, { TextColor3 = C.sub, Rotation = 0 })
end)
local closing = false
CloseBtn.MouseButton1Click:Connect(function()
    if closing then return end
    closing = true
    tween(WinScale, 0.18, { Scale = WinScale.Scale * 0.85 })
    task.delay(0.18, Unload)
end)

Button("Settings", "Unload", "Полностью выгрузить скрипт и вернуть камеру", "✕", Unload)

----------------------------------------------------------------------
-- ПОИСК
----------------------------------------------------------------------
connect(Search:GetPropertyChangedSignal("Text"), function()
    local q = lower(Search.Text)
    local firstTab, curHas
    for _, e in ipairs(Registry) do
        local show = (q == "") or (string.find(e.key, q, 1, true) ~= nil)
        e.frame.Visible = show
        if show then
            firstTab = firstTab or e.tab
            if e.tab == CurrentTab then curHas = true end
        end
    end
    if q ~= "" and not curHas and firstTab then SelectTab(firstTab) end
end)

----------------------------------------------------------------------
-- ПЕРЕТАСКИВАНИЕ ОКНА
----------------------------------------------------------------------
local dragging, dragStart, startPos = false, nil, nil
local function makeDrag(handle)
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = i.Position
            startPos = Window.Position
        end
    end)
end
makeDrag(new("TextButton", {
    Size = UDim2.fromOffset(160, 58), BackgroundTransparency = 1, Text = "", ZIndex = 20,
}, Window))
makeDrag(new("TextButton", {
    Position = UDim2.fromOffset(160, 0), Size = UDim2.new(1, -160, 0, 14),
    BackgroundTransparency = 1, Text = "", ZIndex = 20,
}, Window))
connect(UIS.InputChanged, function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        Window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
connect(UIS.InputEnded, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

----------------------------------------------------------------------
-- ОТКРЫТИЕ / ЗАКРЫТИЕ МЕНЮ
----------------------------------------------------------------------
local menuOpen = true
local function toggleMenu()
    if LoaderState.active then return end
    menuOpen = not menuOpen
    local base = S.menuScale / 100
    if menuOpen then
        WinScale.Scale = base * 0.9
        Window.Visible = true
        tween(WinScale, 0.18, { Scale = base })
    else
        tween(WinScale, 0.12, { Scale = base * 0.9 })
        task.delay(0.12, function()
            if not menuOpen then Window.Visible = false end
        end)
    end
end

connect(UIS.InputBegan, function(input)
    if listening then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            listening.finish(input.KeyCode)
        end
        return
    end
    if UIS:GetFocusedTextBox() then return end
    if input.KeyCode == Keys.Menu then
        toggleMenu()
    elseif input.KeyCode == Keys.Stretch then
        StretchToggle.Set(not StretchToggle.State, true)
    end
end)

----------------------------------------------------------------------
-- ГЛАВНЫЙ ЦИКЛ (снег, гирлянда, HUD)
----------------------------------------------------------------------
local t, fpsAcc, fpsN, hudT = 0, 0, 0, 0
SnowWin.Density, SnowScreen.Density = S.density / 100, S.density / 100

connect(RunService.Heartbeat, function(dt)
    t += dt

    if LoaderState.active and LoaderState.step then LoaderState.step(dt, t) end
    if Window.Visible then MiniLogo.Update(t, 1) end

    if S.snowMenu and Window.Visible then SnowWin.Step(dt, t) end
    if S.snowScreen then SnowScreen.Step(dt, t) end

    if S.garland and Window.Visible then
        for _, b in ipairs(bulbs) do
            local w = 0.5 + 0.5 * math.sin(t * 2.5 + b.i * 1.3)
            b.obj.BackgroundTransparency = 0.05 + 0.55 * w
            b.stroke.Transparency = 0.35 + 0.55 * w
        end
    end

    fpsAcc += dt
    fpsN += 1
    hudT += dt
    if hudT >= 0.3 then
        local fps = math.floor(fpsN / fpsAcc + 0.5)
        fpsAcc, fpsN, hudT = 0, 0, 0
        local aspect = S.stretchOn and S.preset or "Native"
        local ping = getPing()
        local pc = ping < 80 and "#5BE37D" or (ping < 150 and "#FFD75E" or "#FF5C6C")
        local sec = math.floor(os.clock() - sessionStart)
        local sep = '<font color="#555866">  |  </font>'
        HUD.Text = '<font color="#EC385C"><b>Neokeep</b></font>' .. sep
            .. LP.Name .. sep
            .. fps .. " FPS" .. sep
            .. '<font color="' .. pc .. '">' .. ping .. " ms</font>" .. sep
            .. aspect .. sep
            .. string.format("%dm %02ds", math.floor(sec / 60), sec % 60)
    end
end)

----------------------------------------------------------------------
-- ЗАГРУЗОЧНЫЙ ЭКРАН С АНИМИРОВАННЫМ ЛОГОТИПОМ
----------------------------------------------------------------------
SelectTab("Stretch")
Window.Visible = false
HUD.Visible = false

local Loader = new("CanvasGroup", {
    Name = "Loader", Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(7, 7, 10), BorderSizePixel = 0,
    ZIndex = 200, Active = true,
}, Root)

local LoaderSnowFrame = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
}, Loader)
local LoaderSnow = Snow(LoaderSnowFrame, 90, 2, 5, 1)
LoaderSnow.Density = 1

local LogoBox = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -50),
    Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1, ZIndex = 3,
}, Loader)
local LoaderLogo = CreateLogo(LogoBox, 150, 72, 8)

local TitleLbl = lbl(Loader, {
    Text = "N E O K E E P", Font = Enum.Font.GothamBlack, TextSize = 24,
    TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center,
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 48),
    Size = UDim2.fromOffset(400, 30), ZIndex = 3,
})
local SubLbl = lbl(Loader, {
    Text = "Stretch Resolution  •  New Year Edition ❄", TextSize = 11, TextColor3 = C.sub,
    TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center,
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 80),
    Size = UDim2.fromOffset(400, 16), ZIndex = 3,
})

local Status = lbl(Loader, {
    Text = "Запуск...", TextSize = 11, TextColor3 = C.sub,
    Position = UDim2.new(0.5, -140, 0.5, 118), Size = UDim2.fromOffset(200, 16), ZIndex = 3,
})
local Pct = lbl(Loader, {
    Text = "0%", TextSize = 11, Font = Enum.Font.GothamBold, TextColor3 = C.accent,
    TextXAlignment = Enum.TextXAlignment.Right,
    Position = UDim2.new(0.5, 60, 0.5, 118), Size = UDim2.fromOffset(80, 16), ZIndex = 3,
})
local Track = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 140),
    Size = UDim2.fromOffset(280, 4), BackgroundColor3 = Color3.fromRGB(30, 31, 40),
    BorderSizePixel = 0, ZIndex = 3,
}, Loader)
corner(Track, 2)
local Fill = new("Frame", {
    Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BorderSizePixel = 0,
}, Track)
corner(Fill, 2)
new("UIGradient", {
    Color = ColorSequence.new(Color3.fromRGB(236, 56, 92), Color3.fromRGB(255, 140, 160)),
}, Fill)

local spin, progress = 0, 0
local logoStart = os.clock()
LoaderState.active = true
LoaderState.step = function(dt, tt)
    spin += dt * (1 + progress * 2.2) -- логотип раскручивается по мере загрузки
    local alpha = math.clamp((os.clock() - logoStart) / 0.8, 0, 1)
    LoaderLogo.Update(spin, alpha)
    LoaderSnow.Step(dt, tt)
end

task.spawn(function()
    task.wait(0.5)
    tween(TitleLbl, 0.7, { TextTransparency = 0 })
    tween(SubLbl, 0.7, { TextTransparency = 0 })
    task.wait(0.3)

    local steps = {
        { 0.18, "Инициализация ядра..." },
        { 0.42, "Загрузка модулей растяга..." },
        { 0.67, "Подготовка интерфейса..." },
        { 0.88, "Зажигаем гирлянду..." },
        { 1.00, "Готово! С Новым годом ❄" },
    }
    for _, s in ipairs(steps) do
        if not Root.Parent then return end
        Status.Text = s[2]
        local from, to = progress, s[1]
        local d = RNG:NextNumber(0.4, 0.75)
        local t0 = os.clock()
        while true do
            local x = math.clamp((os.clock() - t0) / d, 0, 1)
            progress = from + (to - from) * (1 - (1 - x) * (1 - x))
            Fill.Size = UDim2.fromScale(progress, 1)
            Pct.Text = math.floor(progress * 100 + 0.5) .. "%"
            if x >= 1 then break end
            task.wait()
        end
        task.wait(0.1)
    end
    task.wait(0.4)
    if not Root.Parent then return end

    -- открываем меню, пока загрузочный экран растворяется
    Window.Visible = true
    HUD.Visible = S.hud
    WinScale.Scale = 0.9
    tween(WinScale, 0.4, { Scale = S.menuScale / 100 })
    TweenService:Create(Loader, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { GroupTransparency = 1 }):Play()
    task.wait(0.75)
    LoaderState.active = false
    Loader:Destroy()
end)
