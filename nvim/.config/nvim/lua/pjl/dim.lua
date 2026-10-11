local M = {}

local namespace = vim.api.nvim_create_namespace("pjl-dim")
local dim_factor = 0.7
local normal_fg
local unfocused = false

local function dim_color(color)
    if type(color) ~= "number" then
        return color
    end

    local r = math.floor(color / 0x10000) % 0x100
    local g = math.floor(color / 0x100) % 0x100
    local b = color % 0x100

    r = math.floor(r * dim_factor + 0.5)
    g = math.floor(g * dim_factor + 0.5)
    b = math.floor(b * dim_factor + 0.5)

    return r * 0x10000 + g * 0x100 + b
end

local function tmux_foreground()
    local file = vim.fn.expand("~/.config/tmux/theme.conf")
    for _, line in ipairs(vim.fn.filereadable(file) == 1 and vim.fn.readfile(file) or {}) do
        local fg = line:match("window%-style fg=([^,]+)")
        if fg then
            return fg
        end
    end
end

local function build_namespace()
    vim.api.nvim_set_hl(namespace, "Normal", { fg = normal_fg or tmux_foreground() or "#6b6b6b" })

    for _, name in ipairs(vim.fn.getcompletion("", "highlight")) do
        local highlight = vim.api.nvim_get_hl(0, { name = name, link = false })
        if highlight.fg or highlight.bg or highlight.sp then
            highlight.fg = dim_color(highlight.fg)
            highlight.bg = dim_color(highlight.bg)
            highlight.sp = dim_color(highlight.sp)
            pcall(vim.api.nvim_set_hl, namespace, name, highlight)
        end
    end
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

function M.setup(opts)
    opts = opts or {}
    dim_factor = opts.factor or dim_factor
    normal_fg = opts.normal_fg or normal_fg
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
