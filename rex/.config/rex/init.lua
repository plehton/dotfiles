rex.action {
    name = "lazygit_popup",
    title = "Open Lazygit Popup",
    run = function(ctx)
        local process = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
        local cwd = process and process.foreground and process.foreground.cwd
        if not cwd and process and process.ancestors then
            for _, ancestor in ipairs(process.ancestors) do
                if ancestor.cwd then
                    cwd = ancestor.cwd
                    break
                end
            end
        end
        -- Refocus the origin pane before the shell exits. Once the layer closes, Rex picks the last pane.
        local layer, err = rex.session.new_layer {
            bounds = { 0.1, 0.1, 0.8, 0.8 },
            focus = true,
            layout = rex.layout.block {
                flavor = "com.superlogical.terminal.shell",
                options = {
                    command = { "sh", "-c", 'export PATH=/opt/homebrew/bin:$PATH; lazygit; rex focus "$1"', "sh", ctx.block_id },
                    shell = "none",
                    cwd = cwd or os.getenv("HOME"),
                },
            },
        }
        if err then error(err, 0) end
        return layer
    end,
}
rex.bind("cmd+g", "lazygit_popup")

-- override per pane font shortcuts with terminal settings, so all panes change at the same time
local size = "client.setting.terminal.typography.size"
rex.bind("cmd+=", size, { increase = 1 })
rex.bind("shift+cmd+=", size, { increase = 1 })
rex.bind("cmd+-", size, { decrease = 1 })
rex.bind("cmd+[Digit0]", size, { reset = true })

-- repeat mode settings
rex.mode("window", { exclusive = true })
rex.bind("ctrl+a>w", "client.mode.enter", { name = "window" })
rex.bind("window/enter", "client.mode.exit")
rex.bind("window/escape", "client.mode.exit")

-- tmux like binds for navigation and pane sizing
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>r", "client.config.reload")
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+a>n", "client.tab.next")
rex.bind("ctrl+a>p", "client.tab.previous")
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>,", "client.tab.rename")
rex.bind("ctrl+a>'", "pane.split", { direction = "right" })
rex.bind("ctrl+a>/", "pane.split", { direction = "down" })
rex.bind("ctrl+a>]", "pane.copy_mode.enter")

-- window sizing with ctrl-a and 'window' mode
rex.bind("ctrl+a>shift+h", "pane.resize", { amount = 6, direction = "left" })
rex.bind("window/h", "pane.resize", { amount = 6, direction = "left" })
rex.bind("ctrl+a>shift+j", "pane.resize", { amount = 4, direction = "down" })
rex.bind("window/j", "pane.resize", { amount = 4, direction = "down" })
rex.bind("ctrl+a>shift+k", "pane.resize", { amount = 4, direction = "up" })
rex.bind("window/k", "pane.resize", { amount = 4, direction = "up" })
rex.bind("ctrl+a>shift+l", "pane.resize", { amount = 6, direction = "right" })
rex.bind("window/l", "pane.resize", { amount = 6, direction = "right" })
