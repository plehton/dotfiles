local M = {}

local namespace = vim.api.nvim_create_namespace("pjl-dim")

-- Dim rules, same constants as zsh/bin/tmux-sync-ghostty-theme.
-- Surfaces lose a constant OKLab lightness step. Colors move along the
-- lightness axis toward the dimmed background until their perceptual
-- contrast (APCA) reaches a constant share of the active contrast.
local bg_step = 0.05
local text_ratio = 0.6

local text_floor = 30
local bg_match = 0.02
local iterations = 32

local normal_fg
local normal_bg
local active_fg
local active_bg
local dimmed_bg
local active_bg_L
local unfocused = false

-- color math {{{

local function srgb_to_lin(c)
    c = c / 255
    if c <= 0.04045 then
        return c / 12.92
    end
    return ((c + 0.055) / 1.055) ^ 2.4
end

local function lin_to_srgb(c)
    if c < 0 then
        c = 0
    elseif c > 1 then
        c = 1
    end
    if c <= 0.0031308 then
        return 12.92 * c * 255
    end
    return (1.055 * c ^ (1 / 2.4) - 0.055) * 255
end

local function cbrt(x)
    if x < 0 then
        return -((-x) ^ (1 / 3))
    end
    return x ^ (1 / 3)
end

local function unpack_rgb(color)
    return math.floor(color / 0x10000) % 0x100,
        math.floor(color / 0x100) % 0x100,
        color % 0x100
end

local function pack_rgb(r, g, b)
    local function quantize(v)
        v = math.floor(v + 0.5)
        if v < 0 then
            v = 0
        elseif v > 255 then
            v = 255
        end
        return v
    end
    return quantize(r) * 0x10000 + quantize(g) * 0x100 + quantize(b)
end

local function hex_number(hex)
    return tonumber(hex:match("^#(%x%x%x%x%x%x)$"), 16)
end

local function to_oklab(color)
    local r, g, b = unpack_rgb(color)
    local lr, lg, lb = srgb_to_lin(r), srgb_to_lin(g), srgb_to_lin(b)
    local l = cbrt(0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb)
    local m = cbrt(0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb)
    local s = cbrt(0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb)
    return 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
end

local function from_oklab(L, a, b)
    local l = L + 0.3963377774 * a + 0.2158037573 * b
    local m = L - 0.1055613458 * a - 0.0638541728 * b
    local s = L - 0.0894841775 * a - 1.2914855480 * b
    l, m, s = l * l * l, m * m * m, s * s * s
    return pack_rgb(
        lin_to_srgb(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
        lin_to_srgb(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
        lin_to_srgb(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
    )
end

local function luminance(color)
    local r, g, b = unpack_rgb(color)
    return 0.2126 * srgb_to_lin(r) + 0.7152 * srgb_to_lin(g) + 0.0722 * srgb_to_lin(b)
end

local function apca_y(color)
    local r, g, b = unpack_rgb(color)
    local y = (r / 255) ^ 2.4 * 0.2126729
        + (g / 255) ^ 2.4 * 0.7151522
        + (b / 255) ^ 2.4 * 0.072175
    if y < 0.022 then
        return y + (0.022 - y) ^ 1.414
    end
    return y
end

-- APCA lightness contrast of text on a background.
local function apca(text, bg)
    local yt, yb = apca_y(text), apca_y(bg)
    local s
    if yb > yt then
        s = (yb ^ 0.56 - yt ^ 0.57) * 1.14
    else
        s = (yb ^ 0.65 - yt ^ 0.62) * 1.14
    end
    if s < 0.1 and s > -0.1 then
        return 0
    end
    if s > 0 then
        return (s - 0.027) * 100
    end
    return (s + 0.027) * 100
end

-- }}}

-- Rule 1: a surface loses a constant OKLab lightness step.
local function dim_background(color)
    local L, a, b = to_oklab(color)
    return from_oklab(math.max(0, L - bg_step), a, b)
end

-- Anchors: the active colorscheme colors, with tmux as fallback because the
-- editor background may be transparent.
local function tmux_colors()
    local file = vim.fn.expand("~/.config/tmux/theme.conf")
    if vim.fn.filereadable(file) ~= 1 then
        return nil, nil
    end
    local lines = vim.fn.readfile(file)
    for _, style in ipairs({ "window%-active%-style", "window%-style" }) do
        for _, line in ipairs(lines) do
            local fg, bg = line:match(style .. " fg=(%S+),bg=(%S+)")
            if fg and bg then
                return fg, bg
            end
        end
    end
    return nil, nil
end

local function resolve_anchors()
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local tmux_fg, tmux_bg = tmux_colors()
    local tmux_fg_n = tmux_fg and hex_number(tmux_fg)
    local tmux_bg_n = tmux_bg and hex_number(tmux_bg)

    active_fg = normal_fg or normal.fg or tmux_fg_n or 0x6b6b6b
    active_bg = normal_bg or normal.bg or tmux_bg_n or 0x1e1e1e
    active_bg_L = to_oklab(active_bg)
    dimmed_bg = dim_background(active_bg)
end

-- Rule 2: move along the lightness axis toward the dimmed background, on the
-- same side of it as the active color, until APCA contrast hits the target.
-- `surface` marks background colors: the pane surface itself gets rule 1.
local function dim_color(color, surface)
    if type(color) ~= "number" or not active_bg then
        return color
    end

    local L, a, b = to_oklab(color)
    if surface and math.abs(L - active_bg_L) <= bg_match then
        return dim_background(color)
    end

    local target = text_ratio * math.abs(apca(color, active_bg))
    if target < text_floor then
        target = text_floor
    end

    local Ybg = luminance(dimmed_bg)
    local lo, hi = 0, 1
    for _ = 1, iterations do
        local mid = (lo + hi) / 2
        if luminance(from_oklab(mid, a, b)) < Ybg then
            lo = mid
        else
            hi = mid
        end
    end

    local Leq, direction, span
    if luminance(color) < Ybg then
        Leq, direction, span = hi, -1, hi - L
    else
        Leq, direction, span = lo, 1, L - lo
    end
    if span < 0 then
        span = 0
    end

    lo, hi = 0, span
    for _ = 1, iterations do
        local mid = (lo + hi) / 2
        local value = direction > 0 and (Leq + mid) or (Leq - mid)
        if math.abs(apca(from_oklab(value, a, b), dimmed_bg)) > target then
            hi = mid
        else
            lo = mid
        end
    end

    local value = direction > 0 and (Leq + (lo + hi) / 2) or (Leq - (lo + hi) / 2)
    return from_oklab(value, a, b)
end

local function set_window_namespace(winid)
    if not vim.api.nvim_win_is_valid(winid) then
        return
    end

    local config = vim.api.nvim_win_get_config(winid)
    if config.relative ~= "" or vim.bo[vim.api.nvim_win_get_buf(winid)].buftype == "terminal" then
        vim.api.nvim_win_set_hl_ns(winid, 0)
    elseif unfocused or winid ~= vim.api.nvim_get_current_win() then
        vim.api.nvim_win_set_hl_ns(winid, namespace)
    else
        vim.api.nvim_win_set_hl_ns(winid, 0)
    end
end

local function refresh_windows()
    for _, winid in ipairs(vim.api.nvim_list_wins()) do
        set_window_namespace(winid)
    end
end

local function build_namespace()
    resolve_anchors()
    vim.api.nvim_set_hl(namespace, "Normal", { fg = dim_color(active_fg, false) })

    for _, name in ipairs(vim.fn.getcompletion("", "highlight")) do
        local highlight = vim.api.nvim_get_hl(0, { name = name, link = false })
        if highlight.fg or highlight.bg or highlight.sp then
            highlight.fg = dim_color(highlight.fg, false)
            highlight.bg = dim_color(highlight.bg, true)
            highlight.sp = dim_color(highlight.sp, false)
            pcall(vim.api.nvim_set_hl, namespace, name, highlight)
        end
    end
end

function M.setup(opts)
    opts = opts or {}
    normal_fg = opts.normal_fg or normal_fg
    normal_bg = opts.normal_bg or normal_bg
    build_namespace()

    local group = vim.api.nvim_create_augroup("pjl-dim", { clear = true })
    vim.api.nvim_create_autocmd({ "WinEnter", "WinNew", "WinClosed" }, {
        group = group,
        callback = refresh_windows,
    })
    vim.api.nvim_create_autocmd("ColorScheme", {
        group = group,
        callback = function()
            build_namespace()
            refresh_windows()
        end,
    })
    vim.api.nvim_create_autocmd("FocusLost", {
        group = group,
        callback = function()
            unfocused = true
            refresh_windows()
        end,
    })
    vim.api.nvim_create_autocmd("FocusGained", {
        group = group,
        callback = function()
            unfocused = false
            build_namespace()
            refresh_windows()
        end,
    })

    refresh_windows()
end

return M
