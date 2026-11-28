local REPO = "https://raw.githubusercontent.com/loveadorned/storage/main/uis/softstatic"

local HttpService      = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local GuiService       = game:GetService("GuiService")
local Players          = game:GetService("Players")
local core_gui         = game:GetService("CoreGui")
local lp               = Players.LocalPlayer

local BUILDER = "rbxasset://fonts/families/BuilderSans.json"
local function font(weight)
    return Font.new(BUILDER, weight or Enum.FontWeight.Regular, Enum.FontStyle.Normal)
end

local T = {
    bg_window         = Color3.fromRGB(5,   5,   6),
    bg_topbar         = Color3.fromRGB(15,  15,  17),
    bg_sidebar        = Color3.fromRGB(5,   5,   6),
    bg_section        = Color3.fromRGB(15,  15,  17),
    bg_control        = Color3.fromRGB(23,  23,  25),
    stroke_window     = Color3.fromRGB(46,  46,  50),
    stroke_subtle     = Color3.fromRGB(34,  34,  38),
    stroke_bright     = Color3.fromRGB(228, 228, 230),
    text_bright       = Color3.fromRGB(240, 240, 240),
    text_dim          = Color3.fromRGB(153, 150, 153),
    text_muted        = Color3.fromRGB(100, 100, 108),
    tab_active_bg_t   = 0,
    tab_inactive_bg_t = 1,
    pill_on           = Color3.fromRGB(228, 228, 230),
    pill_off          = Color3.fromRGB(34,  34,  37),
    knob_on           = Color3.fromRGB(5,   5,   6),
    knob_off          = Color3.fromRGB(245, 245, 245),
    knob_x_on         = 31,
    knob_x_off        = 4,
    slider_fill       = Color3.fromRGB(228, 228, 230),
}

local function safe_parent(inst)
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then inst.Parent = h; return end
    end
    if typeof(cloneref) == "function" then
        local ok, c = pcall(cloneref, core_gui)
        if ok and c then inst.Parent = c; return end
    end
    inst.Parent = core_gui
end

local function tween(obj, props, time)
    TweenService:Create(obj,
        TweenInfo.new(time or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        props):Play()
end

local function make_draggable(frame)
    local dragging, start_mouse, start_pos
    frame.Active = true
    frame.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            start_mouse = Vector2.new(i.Position.X, i.Position.Y)
            start_pos = frame.Position
        end
    end)
    frame.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement
           and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local now = Vector2.new(i.Position.X, i.Position.Y)
        local dx, dy = now.X - start_mouse.X, now.Y - start_mouse.Y
        frame.Position = UDim2.new(
            start_pos.X.Scale, start_pos.X.Offset + dx,
            start_pos.Y.Scale, start_pos.Y.Offset + dy)
    end)
end

local function point_in(gui, m)
    local a, z = gui.AbsolutePosition, gui.AbsoluteSize
    return m.X >= a.X and m.X <= a.X + z.X and m.Y >= a.Y and m.Y <= a.Y + z.Y
end

local function ensure_assets_dir()
    if not isfolder then return end
    if not isfolder("softstatic") then pcall(makefolder, "softstatic") end
    if not isfolder("softstatic/assets") then pcall(makefolder, "softstatic/assets") end
end

local function fetch_asset(name)
    ensure_assets_dir()
    local path = "softstatic/assets/" .. name
    if isfile and isfile(path) then return path end
    local ok, body = pcall(function() return game:HttpGet(REPO .. "/assets/" .. name) end)
    if ok and body and writefile then pcall(writefile, path, body) end
    return path
end

local function custom_asset(name)
    local disk = fetch_asset(name)
    if type(getcustomasset) == "function" then
        local ok, s = pcall(getcustomasset, disk); if ok and s and s ~= "" then return s end
    end
    if type(getsynasset) == "function" then
        local ok, s = pcall(getsynasset, disk); if ok and s and s ~= "" then return s end
    end
    return "rbxasset://" .. disk
end

local ICONS = setmetatable({}, { __index = function(_, k)
    return custom_asset("icons_" .. k .. ".png")
end })

local function new(class, props, children)
    local inst = Instance.new(class)
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then pcall(function() inst[k] = v end) end
        end
    end
    if children then
        for _, c in ipairs(children) do c.Parent = inst end
    end
    if props and props.Parent then inst.Parent = props.Parent end
    return inst
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(color, thick, trans)
    return new("UIStroke", { Color = color, Thickness = thick or 1, Transparency = trans or 0 })
end
local function pad(t, b, l, r)
    return new("UIPadding", {
        PaddingTop    = UDim.new(0, t or 0),
        PaddingBottom = UDim.new(0, b or 0),
        PaddingLeft   = UDim.new(0, l or 0),
        PaddingRight  = UDim.new(0, r or 0),
    })
end
local function list(props)
    local p = {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        Padding = UDim.new(0, 0),
    }
    if props then for k, v in pairs(props) do p[k] = v end end
    return new("UIListLayout", p)
end

local function style_pill(pill, knob, on, animated)
    local pill_c = on and T.pill_on or T.pill_off
    local knob_c = on and T.knob_on or T.knob_off
    local kx     = on and T.knob_x_on or T.knob_x_off
    if animated then
        tween(pill, { BackgroundColor3 = pill_c })
        tween(knob, { BackgroundColor3 = knob_c, Position = UDim2.new(0, kx, 0.5, 0) })
    else
        pill.BackgroundColor3 = pill_c
        knob.BackgroundColor3 = knob_c
        knob.Position = UDim2.new(0, kx, 0.5, 0)
    end
end

local function make_pill(parent, initial_on)
    local pill = new("TextButton", {
        BackgroundColor3 = T.pill_off,
        AutoButtonColor = false, Active = true, BorderSizePixel = 0, Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -20, 0.5, 0),
        Size = UDim2.fromOffset(59, 32),
        Parent = parent,
    }, { corner(100) })
    local knob = new("Frame", {
        BackgroundColor3 = T.knob_off, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, T.knob_x_off, 0.5, 0),
        Size = UDim2.fromOffset(24, 24),
        Parent = pill,
    }, { corner(100) })
    style_pill(pill, knob, initial_on == true, false)
    return pill, knob
end

local function make_control(parent, height)
    return new("Frame", {
        BackgroundColor3 = T.bg_control, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height or 56),
        Parent = parent,
    }, { corner(10) })
end

local function make_label(parent, text)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 0),
        Size = UDim2.new(1, -104, 1, 0),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 17,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Text = text, Parent = parent,
    })
end

local W = {}

function W.Toggle(parent, o)
    o = o or {}
    local ctl = make_control(parent, 56)
    local lbl = make_label(ctl, o.text or "Toggle")
    local state = o.default == true
    local pill, knob = make_pill(ctl, state)
    pill.MouseButton1Click:Connect(function()
        state = not state
        style_pill(pill, knob, state, true)
        if o.callback then task.spawn(o.callback, state) end
    end)
    local self = { frame = ctl, type = "Toggle" }
    function self:Get() return state end
    function self:Set(v) v = v == true; if v == state then return end
        state = v; style_pill(pill, knob, state, true)
        if o.callback then task.spawn(o.callback, state) end end
    function self:SetText(t) lbl.Text = t end
    return self
end

function W.ToggleDesc(parent, o)
    o = o or {}
    local ctl = make_control(parent, 79)
    local lbl = make_label(ctl, o.text or "Toggle")
    lbl.Size = UDim2.new(1, -104, 0, 28)
    lbl.Position = UDim2.fromOffset(20, 12)
    local desc = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 40),
        Size = UDim2.new(1, -104, 0, 24),
        TextColor3 = T.text_dim,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true, Text = o.description or "", Parent = ctl,
    })
    local state = o.default == true
    local pill, knob = make_pill(ctl, state)
    pill.MouseButton1Click:Connect(function()
        state = not state
        style_pill(pill, knob, state, true)
        if o.callback then task.spawn(o.callback, state) end
    end)
    local self = { frame = ctl, type = "ToggleDesc" }
    function self:Get() return state end
    function self:Set(v) v = v == true; if v==state then return end
        state = v; style_pill(pill, knob, state, true)
        if o.callback then task.spawn(o.callback, state) end end
    function self:SetText(t) lbl.Text = t end
    function self:SetDescription(t) desc.Text = t end
    return self
end

function W.Slider(parent, o)
    o = o or {}
    local ctl = make_control(parent, 96)
    local title = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 14),
        Size = UDim2.new(1, -40, 0, 22),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
        Text = o.text or "Slider", Parent = ctl,
    })
    local val_lbl = new("TextLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -20, 0, 14),
        Size = UDim2.fromOffset(120, 22),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Bold),
        TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right,
        Text = "", Parent = ctl,
    })
    local track = new("TextButton", {
        BackgroundColor3 = T.pill_off, AutoButtonColor = false, Active = true,
        BorderSizePixel = 0, Text = "",
        Position = UDim2.fromOffset(20, 60),
        Size = UDim2.new(1, -40, 0, 10),
        Parent = ctl,
    }, { corner(100) })
    local fill = new("Frame", {
        BackgroundColor3 = T.slider_fill, BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0), Parent = track,
    }, { corner(100) })

    local min_v, max_v = o.min or 0, o.max or 1
    local round        = o.round or 0.01
    local suffix       = o.suffix or ""
    local value        = math.clamp(o.default or min_v, min_v, max_v)

    local function fmt(v)
        if round >= 1 then return tostring(math.floor(v + 0.5)) .. suffix end
        local dec = math.max(1, -math.floor(math.log10(round)) + 1)
        return string.format("%." .. dec .. "f", math.floor(v / round + 0.5) * round) .. suffix
    end
    local function paint()
        val_lbl.Text = fmt(value)
        local t = (value - min_v) / math.max(1e-6, max_v - min_v)
        fill.Size = UDim2.new(math.clamp(t, 0, 1), 0, 1, 0)
    end
    paint()

    local dragging = false
    local function upd(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
        value = min_v + (max_v - min_v) * rel
        value = math.floor(value / round + 0.5) * round
        value = math.clamp(value, min_v, max_v)
        paint()
        if o.callback then task.spawn(o.callback, value) end
    end
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; upd(i.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
           or i.UserInputType == Enum.UserInputType.Touch) then
            upd(i.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    local self = { frame = ctl, type = "Slider" }
    function self:Get() return value end
    function self:Set(v) value = math.clamp(v, min_v, max_v); paint()
        if o.callback then task.spawn(o.callback, value) end end
    function self:SetText(t) title.Text = t end
    return self
end

local HUE_SEQ = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255,   0,   0)),
    ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255,   0)),
    ColorSequenceKeypoint.new(0.33, Color3.fromRGB(  0, 255,   0)),
    ColorSequenceKeypoint.new(0.50, Color3.fromRGB(  0, 255, 255)),
    ColorSequenceKeypoint.new(0.67, Color3.fromRGB(  0,   0, 255)),
    ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255,   0, 255)),
    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255,   0,   0)),
})

local function build_color_picker(screen, swatch, state)
    local wrap = new("CanvasGroup", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromOffset(275, 211),
        GroupTransparency = 1, ZIndex = 50000, Parent = screen,
    })
    local scale = new("UIScale", { Scale = 0.9, Parent = wrap })
    local pop = new("Frame", {
        BackgroundColor3 = T.bg_control, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), ZIndex = 50000, Parent = wrap,
    }, { corner(13), stroke(T.stroke_window, 1, 0),
         pad(14, 14, 14, 14), list({ Padding = UDim.new(0, 14) }) })

    local sat = new("Frame", {
        LayoutOrder = 1, BackgroundColor3 = Color3.fromRGB(0, 255, 0),
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 152),
        ZIndex = 50001, Parent = pop,
    }, { corner(7) })

    local sat_white = new("Frame", {
        BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), ZIndex = 50002, Parent = sat,
    }, { corner(7) })
    new("UIGradient", {
        Color = ColorSequence.new(Color3.new(1,1,1)),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1),
        }), Rotation = 0, Parent = sat_white })

    local sat_black = new("Frame", {
        BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), ZIndex = 50002, Parent = sat,
    }, { corner(7) })
    new("UIGradient", {
        Color = ColorSequence.new(Color3.new(0,0,0)),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0),
        }), Rotation = 90, Parent = sat_black })

    local sv_cursor = new("Frame", {
        BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(20, 20), ZIndex = 50010, Parent = sat,
    }, { corner(100), stroke(Color3.new(1,1,1), 3, 0) })

    local hue = new("Frame", {
        LayoutOrder = 2, BackgroundColor3 = Color3.new(1,1,1),
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 17),
        ZIndex = 50001, Parent = pop,
    }, { corner(100), new("UIGradient", { Color = HUE_SEQ, Rotation = 0 }) })

    local hue_cursor = new("Frame", {
        BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(20, 20), ZIndex = 50010, Parent = hue,
    }, { corner(100), stroke(Color3.new(1,1,1), 3, 0) })

    local h, s, v = state.color:ToHSV()
    local function apply()
        state.color = Color3.fromHSV(h, s, v)
        sat.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        sv_cursor.Position = UDim2.new(s, 0, 1 - v, 0)
        sv_cursor.BackgroundColor3 = state.color
        hue_cursor.Position = UDim2.new(h, 0, 0.5, 0)
        swatch.BackgroundColor3 = state.color
        if state.callback then task.spawn(state.callback, state.color, state.on) end
    end
    apply()

    task.defer(function()
        if not wrap.Parent then return end
        local abs, sz = swatch.AbsolutePosition, swatch.AbsoluteSize
        wrap.AnchorPoint = Vector2.new(0, 0)
        wrap.Position = UDim2.fromOffset(
            math.max(10, abs.X + sz.X - wrap.AbsoluteSize.X),
            abs.Y + sz.Y + 8)
        tween(wrap, { GroupTransparency = 0 }, 0.18)
        tween(scale, { Scale = 1 }, 0.18)
    end)

    local drag_sv, drag_h = false, false
    local function upd_sv(pos)
        local rx = math.clamp((pos.X - sat.AbsolutePosition.X) / math.max(1, sat.AbsoluteSize.X), 0, 1)
        local ry = math.clamp((pos.Y - sat.AbsolutePosition.Y) / math.max(1, sat.AbsoluteSize.Y), 0, 1)
        s, v = rx, 1 - ry; apply()
    end
    local function upd_h(pos)
        local rx = math.clamp((pos.X - hue.AbsolutePosition.X) / math.max(1, hue.AbsoluteSize.X), 0, 1)
        h = rx; apply()
    end
    sat.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            drag_sv = true; upd_sv(i.Position)
        end
    end)
    hue.Active = true
    hue.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            drag_h = true; upd_h(i.Position)
        end
    end)
    local c1 = UserInputService.InputChanged:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseMovement
           or i.UserInputType == Enum.UserInputType.Touch then
            if drag_sv then upd_sv(i.Position) end
            if drag_h  then upd_h(i.Position)  end
        end
    end)
    local c2 = UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            drag_sv, drag_h = false, false
        end
    end)
    local close_conn
    close_conn = UserInputService.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
           and i.UserInputType ~= Enum.UserInputType.Touch then return end
        if not wrap.Parent then close_conn:Disconnect(); return end
        local m = Vector2.new(i.Position.X, i.Position.Y)
        if not point_in(wrap, m) and not point_in(swatch, m) then
            close_conn:Disconnect(); c1:Disconnect(); c2:Disconnect()
            state.pop = nil
            tween(wrap, { GroupTransparency = 1 }, 0.14)
            tween(scale, { Scale = 0.9 }, 0.14)
            task.delay(0.14, function() if wrap then wrap:Destroy() end end)
        end
    end)
    return wrap
end

function W.ColorPicker(parent, o, screen)
    o = o or {}
    local ctl = make_control(parent, 56)
    local lbl = make_label(ctl, o.text or "Color")
    local state = {
        color    = o.default_color or Color3.fromRGB(255, 255, 255),
        on       = o.default_enabled == true,
        pop      = nil,
        callback = o.callback,
    }
    local pill, knob = make_pill(ctl, state.on)
    local swatch = new("TextButton", {
        BackgroundColor3 = state.color, AutoButtonColor = false, Active = true,
        BorderSizePixel = 0, Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -92, 0.5, 0),
        Size = UDim2.fromOffset(32, 32), Parent = ctl,
    }, { corner(7) })
    pill.MouseButton1Click:Connect(function()
        state.on = not state.on
        style_pill(pill, knob, state.on, true)
        if o.callback then task.spawn(o.callback, state.color, state.on) end
    end)
    swatch.MouseButton1Click:Connect(function()
        if state.pop then return end
        state.pop = build_color_picker(screen, swatch, state)
    end)
    local self = { frame = ctl, type = "ColorPicker" }
    function self:GetColor() return state.color end
    function self:SetColor(c) state.color = c; swatch.BackgroundColor3 = c
        if o.callback then task.spawn(o.callback, state.color, state.on) end end
    function self:GetEnabled() return state.on end
    function self:SetEnabled(v) state.on = v == true; style_pill(pill, knob, state.on, true)
        if o.callback then task.spawn(o.callback, state.color, state.on) end end
    function self:SetText(t) lbl.Text = t end
    return self
end

function W.Keybind(parent, o, screen, win)
    o = o or {}
    local ctl = make_control(parent, 59)
    local lbl = make_label(ctl, o.text or "Keybind")
    local mode, key = o.mode or "Toggle", o.default
    local listening, toggled = false, false
    local btn = new("TextButton", {
        BackgroundColor3 = T.pill_off, AutoButtonColor = false, Active = true,
        BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -20, 0.5, 0),
        Size = UDim2.fromOffset(48, 34),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Bold),
        TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center,
        Text = "", Parent = ctl,
    }, { corner(7) })

    local reg
    if win and win._register_keybind then
        reg = win:_register_keybind(o.text or "Keybind", key, mode)
    end
    local function push_change() if reg then reg.set(key) end end
    local function push_active(v) if reg then reg.set_active(v) end end
    if mode == "Always" then task.defer(function() push_active(true) end) end

    local function paint() btn.Text = listening and "..." or (key and key.Name or "None") end
    paint()
    btn.MouseButton1Click:Connect(function() listening = true; paint() end)

    UserInputService.InputBegan:Connect(function(i, gp)
        if gp then return end
        if listening then
            if i.UserInputType == Enum.UserInputType.Keyboard then
                if i.KeyCode == Enum.KeyCode.Escape then
                    listening = false; paint(); return
                end
                key = i.KeyCode; listening = false; paint(); push_change()
                if o.on_change then task.spawn(o.on_change, key) end
            end
            return
        end
        if not key then return end
        if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode == key then
            if mode == "Toggle" then
                toggled = not toggled; push_active(toggled)
                if o.on_press then task.spawn(o.on_press, key, toggled) end
            elseif mode == "Hold" then
                push_active(true)
                if o.on_press then task.spawn(o.on_press, key, true) end
            elseif mode == "Always" then
                if o.on_press then task.spawn(o.on_press, key, true) end
            end
        end
    end)
    if mode == "Hold" then
        UserInputService.InputEnded:Connect(function(i)
            if key and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode == key then
                push_active(false)
                if o.on_press then task.spawn(o.on_press, key, false) end
            end
        end)
    end

    local self = { frame = ctl, type = "Keybind" }
    function self:Get() return key end
    function self:Set(k) key = k; paint(); push_change() end
    function self:SetText(t) lbl.Text = t; if reg then reg.set_text(t) end end
    function self:SetMode(m) mode = m end
    return self
end

function W.Button(parent, o)
    o = o or {}
    local ctl = make_control(parent, 56)
    local lbl = make_label(ctl, o.text or "Button")
    local btn = new("TextButton", {
        BackgroundColor3 = T.bg_control, AutoButtonColor = false, Active = true,
        BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -20, 0.5, 0),
        Size = UDim2.new(0, 0, 0, 34),
        AutomaticSize = Enum.AutomaticSize.X,
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Bold),
        TextSize = 14, Text = o.action or "Run", Parent = ctl,
    }, { corner(7), pad(0, 0, 14, 14), stroke(T.stroke_subtle, 1, 0) })
    local stk = btn:FindFirstChildOfClass("UIStroke")
    btn.MouseEnter:Connect(function()
        tween(btn, { BackgroundColor3 = Color3.fromRGB(34,34,38) }, 0.12)
        tween(stk, { Transparency = 0.3, Color = T.stroke_bright }, 0.12)
    end)
    btn.MouseLeave:Connect(function()
        tween(btn, { BackgroundColor3 = T.bg_control }, 0.12)
        tween(stk, { Transparency = 0, Color = T.stroke_subtle }, 0.12)
    end)
    btn.MouseButton1Click:Connect(function()
        tween(btn, { BackgroundColor3 = Color3.fromRGB(45,45,48) }, 0.06)
        task.delay(0.08, function()
            if btn and btn.Parent then tween(btn, { BackgroundColor3 = T.bg_control }, 0.1) end
        end)
        if o.callback then task.spawn(o.callback) end
    end)
    return {
        frame = ctl, type = "Button",
        Fire = function() if o.callback then task.spawn(o.callback) end end,
        SetText = function(_, t) lbl.Text = t end,
    }
end

function W.TextBox(parent, o)
    o = o or {}
    local ctl = make_control(parent, 96)
    local title = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 14),
        Size = UDim2.new(1, -40, 0, 22),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
        Text = o.text or "Text", Parent = ctl,
    })
    local tb = new("TextBox", {
        BackgroundColor3 = Color3.fromRGB(6, 5, 6), BorderSizePixel = 0,
        Position = UDim2.fromOffset(20, 48),
        Size = UDim2.new(1, -40, 0, 36),
        TextColor3 = T.text_bright,
        PlaceholderText = o.placeholder or "",
        PlaceholderColor3 = T.text_muted,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = o.clear_on_focus == true,
        Text = o.default or "", Active = true, Parent = ctl,
    }, { corner(7), pad(0, 0, 14, 14), stroke(T.stroke_subtle, 1, 0) })
    tb.FocusLost:Connect(function(enter)
        if o.callback then task.spawn(o.callback, tb.Text, enter) end
    end)
    local self = { frame = ctl, type = "TextBox" }
    function self:Get() return tb.Text end
    function self:Set(v) tb.Text = tostring(v or "") end
    function self:SetText(t) title.Text = t end
    return self
end

function W.Dropdown(parent, o)
    o = o or {}
    local ctl = make_control(parent, 110)
    ctl.AutomaticSize = Enum.AutomaticSize.None
    ctl.ClipsDescendants = true

    local title = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 14),
        Size = UDim2.new(1, -40, 0, 25),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
        Text = o.text or "Dropdown", Parent = ctl,
    })
    local anchor = new("TextButton", {
        BackgroundTransparency = 1, AutoButtonColor = false, Active = true,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(20, 53),
        Size = UDim2.new(1, -39, 0, 42),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left,
        Text = "", Parent = ctl,
    }, { corner(7), pad(0, 0, 17, 48), stroke(T.stroke_subtle, 1, 0) })
    local anchor_stk = anchor:FindFirstChildOfClass("UIStroke")

    local chev = new("ImageLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 20, 0.5, 0),
        Size = UDim2.fromOffset(22, 22),
        Image = ICONS["chevron-down"],
        ImageColor3 = T.text_dim, Rotation = 0, ZIndex = 4, Parent = anchor,
    })

    local CLOSED_H = 110
    local cg = new("CanvasGroup", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 20, 0, CLOSED_H),
        Size = UDim2.new(1, -39, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        GroupTransparency = 1, Visible = false, Parent = ctl,
    })
    local opts_frame = new("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, Parent = cg,
    }, { list({ Padding = UDim.new(0, 6) }), pad(0, 14, 0, 0) })

    local opts = o.options or {}
    local value = o.default or opts[1]
    local open = false

    local function is_selected(item)
        if type(value) == "table" then
            for _, x in ipairs(value) do if x == item then return true end end
            return false
        end
        return item == value
    end
    local function set_text()
        if type(value) == "table" then
            anchor.Text = (#value == 0) and "" or table.concat(value, ", ")
        else
            anchor.Text = tostring(value or "")
        end
    end
    local function paint_anchor()
        set_text()
        tween(chev, { Rotation = open and 180 or 0 }, 0.2)
        tween(anchor_stk, {
            Transparency = open and 0.3 or 0,
            Color = open and T.stroke_bright or T.stroke_subtle,
            Thickness = open and 2 or 1,
        }, 0.2)
    end

    local function populate()
        for _, c in ipairs(opts_frame:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for i, item in ipairs(opts) do
            local sel = is_selected(item)
            local row = new("TextButton", {
                AutoButtonColor = false, Active = true,
                BackgroundTransparency = 1, BorderSizePixel = 0,
                LayoutOrder = i, Size = UDim2.new(1, 0, 0, 45),
                FontFace = font(sel and Enum.FontWeight.Bold or Enum.FontWeight.Medium),
                TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = sel and T.text_bright or T.text_dim,
                Text = tostring(item), Parent = opts_frame,
            }, { corner(7), pad(0, 0, 14, 14) })
            row.MouseEnter:Connect(function()
                if not is_selected(item) then
                    tween(row, { TextColor3 = Color3.fromRGB(210, 208, 210) }, 0.12)
                end
            end)
            row.MouseLeave:Connect(function()
                if not is_selected(item) then
                    tween(row, { TextColor3 = T.text_dim }, 0.12)
                end
            end)
            row.MouseButton1Click:Connect(function()
                if o.multi then
                    if type(value) ~= "table" then value = {} end
                    local idx = table.find(value, item)
                    if idx then table.remove(value, idx) else table.insert(value, item) end
                    populate()
                else
                    value = item
                    open = false
                    paint_anchor()
                    tween(ctl, { Size = UDim2.new(1, 0, 0, CLOSED_H) }, 0.22)
                    tween(cg, { GroupTransparency = 1 }, 0.22)
                    task.delay(0.22, function() if not open then cg.Visible = false end end)
                    populate()
                end
                if o.callback then task.spawn(o.callback, value) end
            end)
        end
    end

    local anim_seq = 0
    local function set_open(v)
        if v == open then return end
        open = v
        anim_seq = anim_seq + 1
        local my = anim_seq
        paint_anchor()
        if v then
            cg.Visible = true
            cg.GroupTransparency = 1
            task.spawn(function()
                task.wait()
                if my ~= anim_seq then return end
                tween(ctl, { Size = UDim2.new(1, 0, 0, CLOSED_H + cg.AbsoluteSize.Y) }, 0.22)
                tween(cg, { GroupTransparency = 0 }, 0.22)
            end)
        else
            tween(ctl, { Size = UDim2.new(1, 0, 0, CLOSED_H) }, 0.22)
            tween(cg, { GroupTransparency = 1 }, 0.22)
            task.delay(0.22, function() if my == anim_seq and not open then cg.Visible = false end end)
        end
    end

    paint_anchor(); populate()
    anchor.MouseButton1Click:Connect(function() set_open(not open) end)
    UserInputService.InputBegan:Connect(function(i)
        if not open then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
           and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local m = Vector2.new(i.Position.X, i.Position.Y)
        if not point_in(ctl, m) then set_open(false) end
    end)

    local self = { frame = ctl, type = "Dropdown" }
    function self:Get() return value end
    function self:Set(v) value = v; paint_anchor(); populate()
        if o.callback then task.spawn(o.callback, value) end end
    function self:SetOptions(ls) opts = ls or {}
        if type(value) ~= "table" and not table.find(opts, value) then value = opts[1] end
        paint_anchor(); populate() end
    function self:SetText(t) title.Text = t end
    return self
end

function W.Label(parent, text)
    local ctl = make_control(parent, 32)
    ctl.BackgroundTransparency = 1
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 0),
        Size = UDim2.new(1, -40, 1, 0),
        TextColor3 = T.text_dim,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        Text = text or "", Parent = ctl,
    })
    return { frame = ctl, type = "Label" }
end

local M = {}

function M:CreateWindow(opts)
    opts = opts or {}

    local gui = new("ScreenGui", {
        Name = "SoftstaticUI_" .. HttpService:GenerateGUID(false):sub(1, 6),
        ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 2 ^ 30,
    })
    safe_parent(gui)

    local window = new("Frame", {
        BackgroundColor3 = T.bg_window, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(928, 618),
        Parent = gui,
    }, { corner(17), stroke(T.stroke_window, 1, 0) })

    local topbar = new("Frame", {
        BackgroundColor3 = T.bg_topbar, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 65), Parent = window,
    })
    make_draggable(window)

    new("ImageLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 20, 0.5, 0),
        Size = UDim2.fromOffset(39, 39),
        Image = opts.icon or "rbxassetid://11028823406", Parent = topbar,
    })
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 72, 0, 14),
        Size = UDim2.fromOffset(300, 22),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Bold),
        TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
        Text = opts.title or "Softstatic", Parent = topbar,
    })
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 72, 0, 36),
        Size = UDim2.fromOffset(300, 18),
        TextColor3 = T.text_dim,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        Text = opts.subtitle or "", Parent = topbar,
    })

    local close = new("TextButton", {
        BackgroundTransparency = 1, AutoButtonColor = false, Active = true, Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -20, 0.5, 0),
        Size = UDim2.fromOffset(28, 28), Parent = topbar,
    })
    new("ImageLabel", {
        BackgroundTransparency = 1, Image = ICONS["x"],
        ImageColor3 = T.text_dim, Size = UDim2.fromScale(1, 1), Parent = close,
    })
    local mini = new("TextButton", {
        BackgroundTransparency = 1, AutoButtonColor = false, Active = true, Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -58, 0.5, 0),
        Size = UDim2.fromOffset(28, 28), Parent = topbar,
    })
    new("ImageLabel", {
        BackgroundTransparency = 1, Image = ICONS["minus"],
        ImageColor3 = T.text_dim, Size = UDim2.fromScale(1, 1), Parent = mini,
    })
    close.MouseButton1Click:Connect(function() gui:Destroy() end)
    mini.MouseButton1Click:Connect(function() window.Visible = not window.Visible end)

    local chip = new("Frame", {
        BackgroundColor3 = T.bg_window, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -100, 0.5, 0),
        Size = UDim2.fromOffset(190, 36),
        Parent = topbar,
    }, { corner(100), pad(4, 4, 6, 12) })
    local avatar = new("ImageLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(28, 28),
        Image = opts.avatar or
            ("rbxthumb://type=AvatarHeadShot&id=" .. (lp and lp.UserId or 0) .. "&w=48&h=48"),
        Parent = chip,
    }, { corner(100) })
    local username = new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 36, 0, 0),
        Size = UDim2.new(1, -66, 1, 0),
        TextColor3 = T.text_bright,
        FontFace = font(Enum.FontWeight.Medium),
        TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        Text = opts.user or (lp and lp.Name) or "user", Parent = chip,
    })
    local eye_hit = new("TextButton", {
        BackgroundTransparency = 1, AutoButtonColor = false, Active = true, Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(22, 22), Parent = chip,
    })
    local eye_ic = new("ImageLabel", {
        BackgroundTransparency = 1, Image = ICONS["eye"],
        ImageColor3 = T.text_dim, Size = UDim2.fromScale(1, 1), Parent = eye_hit,
    })
    local hidden = false
    local real_name = username.Text
    eye_hit.MouseButton1Click:Connect(function()
        hidden = not hidden
        username.Text = hidden and string.rep("•", math.max(3, #real_name)) or real_name
        avatar.ImageColor3 = hidden and Color3.fromRGB(60, 60, 64) or Color3.new(1, 1, 1)
        avatar.ImageTransparency = hidden and 0.45 or 0
        eye_ic.Image = hidden and ICONS["eye-off"] or ICONS["eye"]
    end)

    local sidebar = new("Frame", {
        BackgroundColor3 = T.bg_sidebar, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 65),
        Size = UDim2.new(0, 222, 1, -65), Parent = window,
    })
    local tabs_box = new("ScrollingFrame", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
        Parent = sidebar,
    }, { list({ Padding = UDim.new(0, 4) }), pad(14, 14, 14, 14) })

    local content_box = new("Frame", {
        BackgroundColor3 = T.bg_window, BorderSizePixel = 0,
        Position = UDim2.new(0, 222, 0, 65),
        Size = UDim2.new(1, -222, 1, -65),
        Parent = window,
    }, { pad(22, 22, 22, 22) })

    local Win = {
        gui = gui, window = window,
        tabs = {}, _keybinds = {}, _keybind_subs = {},
    }

    local slider_ind = new("Frame", {
        BackgroundColor3 = T.pill_on, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(4, 25),
        Position = UDim2.fromOffset(0, 0),
        Visible = false, ZIndex = 10, Parent = sidebar,
    }, { corner(100) })

    local function activate(tab, instant)
        for _, t in ipairs(Win.tabs) do
            local on = (t == tab)
            tween(t.btn, { BackgroundTransparency = on and T.tab_active_bg_t or T.tab_inactive_bg_t }, 0.15)
            tween(t.tl, { TextColor3 = on and T.text_bright or T.text_dim }, 0.15)
        end
        local dur = instant and 0 or 0.18
        for _, t in ipairs(Win.tabs) do
            if t == tab then
                t.content.Visible = true
                if instant then
                    t.wrap.GroupTransparency = 0
                    t.wrap.Position = UDim2.new()
                else
                    t.wrap.Position = UDim2.fromOffset(16, 0)
                    t.wrap.GroupTransparency = 1
                    tween(t.wrap, { GroupTransparency = 0, Position = UDim2.new() }, dur)
                end
            else
                if instant then
                    t.content.Visible = false
                else
                    tween(t.wrap, { GroupTransparency = 1, Position = UDim2.fromOffset(-16, 0) }, dur)
                    task.delay(dur, function() if Win.active ~= t then t.content.Visible = false end end)
                end
            end
        end
        if tab then
            local rel_x = tab.btn.AbsolutePosition.X - sidebar.AbsolutePosition.X
            local rel_y = tab.btn.AbsolutePosition.Y - sidebar.AbsolutePosition.Y + tab.btn.AbsoluteSize.Y / 2
            slider_ind.Visible = true
            local target = UDim2.fromOffset(rel_x, rel_y)
            if instant then slider_ind.Position = target
            else tween(slider_ind, { Position = target }, 0.22) end
        end
        Win.active = tab
    end

    function Win:AddTab(def)
        if type(def) == "string" then def = { name = def } end
        local btn = new("TextButton", {
            BackgroundColor3 = T.bg_topbar, BackgroundTransparency = T.tab_inactive_bg_t,
            AutoButtonColor = false, Active = true, BorderSizePixel = 0,
            Text = "", Size = UDim2.new(1, 0, 0, 44), Parent = tabs_box,
        }, { corner(8) })

        local icon_name = def.icon_name
            or ({ esp = "eye", visuals = "palette", aim = "crosshair",
                  outspammer = "zap", helpers = "sparkles", steal = "package",
                  teleport = "map-pin", events = "bell-ring",
                  settings = "settings" })[def.name:lower()]
        if icon_name or def.icon then
            new("ImageLabel", {
                BackgroundTransparency = 1,
                Image = def.icon or ICONS[icon_name],
                ImageColor3 = T.text_dim,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 16, 0.5, 0),
                Size = UDim2.fromOffset(20, 20), Parent = btn,
            })
        end
        local tl = new("TextLabel", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 46, 0.5, 0),
            Size = UDim2.new(1, -56, 1, 0),
            TextColor3 = T.text_dim,
            FontFace = font(Enum.FontWeight.Medium),
            TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
            Text = def.name, Parent = btn,
        })

        local tc = new("ScrollingFrame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
            Visible = false, Parent = content_box,
        })
        local wrap = new("CanvasGroup", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            GroupTransparency = 1, Parent = tc,
        }, { list({ Padding = UDim.new(0, 18) }) })

        local Tab = { name = def.name, btn = btn, tl = tl, content = tc, wrap = wrap, sections = {} }

        function Tab:AddSection(def2)
            if type(def2) == "string" then def2 = { name = def2 } end
            local sec = new("Frame", {
                BackgroundColor3 = T.bg_section, BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Parent = wrap,
            }, { corner(13), pad(14, 18, 18, 18), list({ Padding = UDim.new(0, 10) }) })
            new("TextLabel", {
                BackgroundTransparency = 1, LayoutOrder = 0,
                Size = UDim2.new(1, 0, 0, 22),
                TextColor3 = T.text_dim,
                FontFace = font(Enum.FontWeight.Bold),
                TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
                Text = def2.name, Parent = sec,
            })
            local cont = new("Frame", {
                BackgroundTransparency = 1, LayoutOrder = 1,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Parent = sec,
            }, { list({ Padding = UDim.new(0, 8) }) })

            local Section = { frame = sec, container = cont, controls = {} }
            function Section:AddToggle(o)        local w = W.Toggle(cont, o);        table.insert(self.controls, w); return w end
            function Section:AddToggleWithDesc(o)local w = W.ToggleDesc(cont, o);    table.insert(self.controls, w); return w end
            function Section:AddSlider(o)        local w = W.Slider(cont, o);        table.insert(self.controls, w); return w end
            function Section:AddColorPicker(o)   local w = W.ColorPicker(cont, o, gui); table.insert(self.controls, w); return w end
            function Section:AddKeybind(o)       local w = W.Keybind(cont, o, gui, Win); table.insert(self.controls, w); return w end
            function Section:AddButton(o)        local w = W.Button(cont, o);        table.insert(self.controls, w); return w end
            function Section:AddTextBox(o)       local w = W.TextBox(cont, o);       table.insert(self.controls, w); return w end
            function Section:AddDropdown(o)      local w = W.Dropdown(cont, o);      table.insert(self.controls, w); return w end
            function Section:AddLabel(text)      local w = W.Label(cont, text);      table.insert(self.controls, w); return w end
            table.insert(self.sections, Section)
            return Section
        end

        btn.MouseButton1Click:Connect(function() activate(Tab) end)
        table.insert(Win.tabs, Tab)
        if #Win.tabs == 1 then task.defer(function() activate(Tab, true) end) end
        return Tab
    end

    function Win:SetVisible(v) window.Visible = v == true end
    function Win:IsVisible() return window.Visible end
    function Win:Close() gui:Destroy() end
    function Win:Destroy() gui:Destroy() end
    function Win:Toggle() window.Visible = not window.Visible end

    if opts.toggle_key then
        UserInputService.InputBegan:Connect(function(i, gp)
            if gp then return end
            if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode == opts.toggle_key then
                Win:Toggle()
            end
        end)
    end

    local function fire_kb_change()
        for _, cb in ipairs(Win._keybind_subs) do pcall(cb, Win._keybinds) end
    end
    function Win:_register_keybind(text, key, mode)
        local entry = { text = text, key = key, mode = mode, active = (mode == "Always") }
        table.insert(self._keybinds, entry)
        fire_kb_change()
        return {
            set        = function(k) entry.key = k; fire_kb_change() end,
            set_text   = function(t) entry.text = t; fire_kb_change() end,
            set_active = function(v) entry.active = v and true or false; fire_kb_change() end,
            remove     = function()
                for i, e in ipairs(self._keybinds) do
                    if e == entry then table.remove(self._keybinds, i); break end
                end
                fire_kb_change()
            end,
        }
    end
    function Win:_on_keybinds_changed(cb)
        table.insert(self._keybind_subs, cb)
        return function()
            for i, c in ipairs(self._keybind_subs) do
                if c == cb then table.remove(self._keybind_subs, i); break end
            end
        end
    end

    local kbl_gui, kbl_unsub
    function Win:ToggleKeybindList(state)
        if state then
            if kbl_gui then kbl_gui:Destroy() end
            local g = new("ScreenGui", {
                Name = "SoftstaticKeybindList",
                ResetOnSpawn = false, IgnoreGuiInset = true,
                DisplayOrder = 2 ^ 28,
            })
            safe_parent(g)
            local frame = new("Frame", {
                BackgroundColor3 = T.bg_topbar, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.new(0, 25, 1, -25),
                Size = UDim2.fromOffset(295, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Parent = g,
            }, { corner(13), stroke(T.stroke_window, 1, 0),
                 pad(14, 14, 18, 18), list({ Padding = UDim.new(0, 10) }) })
            make_draggable(frame)
            new("TextLabel", {
                BackgroundTransparency = 1, LayoutOrder = 1,
                Size = UDim2.new(1, 0, 0, 22),
                FontFace = font(Enum.FontWeight.Bold),
                TextSize = 17, TextColor3 = T.text_bright,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = "Keybinds", Parent = frame,
            })
            local list_frame = new("Frame", {
                BackgroundTransparency = 1, LayoutOrder = 2,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Parent = frame,
            }, { list({ Padding = UDim.new(0, 8) }) })
            local cache = {}
            local function build_row(entry, order)
                local row = new("Frame", {
                    BackgroundTransparency = 1, LayoutOrder = order,
                    Size = UDim2.new(1, 0, 0, 22), Parent = list_frame,
                })
                local dot = new("Frame", {
                    BackgroundColor3 = T.text_muted, BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(6, 6), Parent = row,
                }, { corner(100) })
                local function mk(weight, align, color)
                    return new("TextLabel", {
                        BackgroundTransparency = 1,
                        AnchorPoint = Vector2.new(align == "right" and 1 or 0, 0.5),
                        Position = UDim2.new(align == "right" and 1 or 0, align == "right" and 0 or 16, 0.5, 0),
                        Size = UDim2.new(align == "right" and 0 or 1, align == "right" and 60 or -16, 1, 0),
                        FontFace = font(weight), TextSize = 15, TextColor3 = color,
                        TextXAlignment = (align == "right") and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left,
                        Parent = row,
                    })
                end
                local txt_med  = mk(Enum.FontWeight.Medium, "left", T.text_dim)
                local txt_bold = mk(Enum.FontWeight.Bold,   "left", T.text_bright)
                txt_bold.TextTransparency = 1
                txt_med.Text = entry.text; txt_bold.Text = entry.text
                local chip_med  = mk(Enum.FontWeight.Medium, "right", T.text_dim)
                local chip_bold = mk(Enum.FontWeight.Bold,   "right", T.text_bright)
                chip_bold.TextTransparency = 1
                local kt = entry.key and (entry.key.Name or tostring(entry.key)) or "-"
                chip_med.Text = kt; chip_bold.Text = kt
                return { row=row, dot=dot, txt_med=txt_med, txt_bold=txt_bold,
                         chip_med=chip_med, chip_bold=chip_bold, active = false }
            end
            local function apply_active(c, active, instant)
                if c.active == active and not instant then return end
                c.active = active
                local dur = instant and 0 or 0.22
                tween(c.dot, {
                    BackgroundColor3 = active and T.text_bright or T.text_muted,
                    Size = UDim2.fromOffset(active and 8 or 6, active and 8 or 6),
                }, dur)
                tween(c.txt_med,   { TextTransparency = active and 1 or 0 }, dur)
                tween(c.txt_bold,  { TextTransparency = active and 0 or 1 }, dur)
                tween(c.chip_med,  { TextTransparency = active and 1 or 0 }, dur)
                tween(c.chip_bold, { TextTransparency = active and 0 or 1 }, dur)
            end
            local function refresh(items)
                frame.Visible = #items > 0
                local present = {}; for _, kb in ipairs(items) do present[kb] = true end
                for e, c in pairs(cache) do
                    if not present[e] then c.row:Destroy(); cache[e] = nil end
                end
                for i, kb in ipairs(items) do
                    local c = cache[kb]
                    if not c then
                        c = build_row(kb, i); cache[kb] = c
                        apply_active(c, kb.active == true, true)
                    else
                        c.row.LayoutOrder = i
                        local kt = kb.key and (kb.key.Name or tostring(kb.key)) or "-"
                        c.chip_med.Text = kt; c.chip_bold.Text = kt
                        c.txt_med.Text = kb.text; c.txt_bold.Text = kb.text
                        apply_active(c, kb.active == true, false)
                    end
                end
            end
            refresh(Win._keybinds)
            kbl_unsub = Win:_on_keybinds_changed(refresh)
            kbl_gui = g
        else
            if kbl_unsub then kbl_unsub(); kbl_unsub = nil end
            if kbl_gui then kbl_gui:Destroy(); kbl_gui = nil end
        end
    end

    local wm_gui
    function Win:ToggleWatermark(state)
        if state then
            if wm_gui then wm_gui:Destroy() end
            local g = new("ScreenGui", {
                Name = "SoftstaticWatermark",
                ResetOnSpawn = false, IgnoreGuiInset = true,
                DisplayOrder = 2 ^ 28,
            })
            safe_parent(g)
            local frame = new("Frame", {
                BackgroundColor3 = T.bg_topbar, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -25, 0, 25),
                Size = UDim2.fromOffset(332, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Parent = g,
            }, { corner(13), stroke(T.stroke_window, 1, 0),
                 pad(13, 13, 17, 17), list({ Padding = UDim.new(0, 10) }) })
            make_draggable(frame)
            local top = new("Frame", {
                BackgroundTransparency = 1, LayoutOrder = 1,
                Size = UDim2.new(1, 0, 0, 25), Parent = frame,
            })
            new("ImageLabel", {
                BackgroundTransparency = 1,
                Image = opts.icon or "rbxassetid://11028823406",
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(22, 22), Parent = top,
            })
            new("TextLabel", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 30, 0.5, 0),
                Size = UDim2.new(1, -30, 1, 0),
                FontFace = font(Enum.FontWeight.Bold),
                TextSize = 17, TextColor3 = T.text_bright,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = opts.title or "Softstatic", Parent = top,
            })
            new("TextLabel", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.new(0, 150, 1, 0),
                FontFace = font(Enum.FontWeight.Medium),
                TextSize = 14, TextColor3 = T.text_dim,
                TextXAlignment = Enum.TextXAlignment.Right,
                Text = opts.user or (lp and lp.Name) or "user", Parent = top,
            })
            new("Frame", {
                BackgroundColor3 = Color3.new(1,1,1), BackgroundTransparency = 0.92,
                BorderSizePixel = 0, LayoutOrder = 2,
                Size = UDim2.new(1, 0, 0, 1), Parent = frame,
            })
            local stats = new("Frame", {
                BackgroundTransparency = 1, LayoutOrder = 3,
                Size = UDim2.new(1, 0, 0, 22), Parent = frame,
            }, { list({ FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 13),
                        VerticalAlignment = Enum.VerticalAlignment.Center }) })
            local function metric(color, label)
                local box = new("Frame", {
                    BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.X, Parent = stats,
                }, { list({ FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 6),
                            VerticalAlignment = Enum.VerticalAlignment.Center }) })
                local value = new("TextLabel", {
                    BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.new(0, 0, 1, 0),
                    FontFace = font(Enum.FontWeight.Bold), TextSize = 15, TextColor3 = color,
                    TextXAlignment = Enum.TextXAlignment.Left, Parent = box,
                })
                new("TextLabel", {
                    BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.new(0, 0, 1, 0),
                    FontFace = font(Enum.FontWeight.Medium), TextSize = 13, TextColor3 = T.text_muted,
                    TextXAlignment = Enum.TextXAlignment.Left, Text = label, Parent = box,
                })
                return value
            end
            local fps_v   = metric(Color3.fromRGB(80, 230, 90),  "FPS")
            local ms_v    = metric(Color3.fromRGB(240, 190, 70), "MS")
            local clock_v = metric(T.text_bright, "")

            local start_t, last_t, frames, fps = os.clock(), os.clock(), 0, 0
            local conn = RunService.Heartbeat:Connect(function()
                frames = frames + 1
                local now = os.clock()
                if now - last_t >= 0.5 then
                    fps = math.floor(frames / (now - last_t) + 0.5)
                    frames = 0; last_t = now
                end
                fps_v.Text = tostring(fps)
                local ping
                local ok, s = pcall(function()
                    return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
                end)
                if ok and s then ping = math.floor(s + 0.5)
                else ping = math.floor((lp and lp:GetNetworkPing() or 0) * 1000 + 0.5) end
                ms_v.Text = tostring(ping)
                local el = math.floor(now - start_t)
                clock_v.Text = string.format("%02d:%02d:%02d",
                    math.floor(el / 3600), math.floor(el / 60) % 60, el % 60)
            end)
            g.Destroying:Connect(function() conn:Disconnect() end)
            wm_gui = g
        else
            if wm_gui then wm_gui:Destroy(); wm_gui = nil end
        end
    end

    return Win
end

M.Theme = T
M.Icons = ICONS

return M
