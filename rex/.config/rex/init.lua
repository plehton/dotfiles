rex.action{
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
        local layer, err = rex.session.new_layer{
            bounds = { 0.1, 0.1, 0.8, 0.8 },
            focus = true,
            layout = rex.layout.block{
                flavor = "com.superlogical.terminal.shell",
                options = { command = { "lazygit" }, cwd = cwd or os.getenv("HOME") },
            },
        }
        if err then error(err, 0) end
        return layer
    end,
}
rex.bind("cmd+g", "lazygit_popup")

rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")

rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>r", "client.config.reload")
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>'", "pane.split", { direction = "right" })
rex.bind("ctrl+a>/", "pane.split", { direction = "down" })
rex.bind("ctrl+a>shift+h", "pane.resize", { amount = 6, direction = "left" })
rex.bind("repeat/shift+h", "pane.resize", { amount = 6, direction = "left" })
rex.bind("ctrl+a>shift+j", "pane.resize", { amount = 4, direction = "down" })
rex.bind("repeat/shift+j", "pane.resize", { amount = 4, direction = "down" })
rex.bind("ctrl+a>shift+k", "pane.resize", { amount = 4, direction = "up" })
rex.bind("repeat/shift+k", "pane.resize", { amount = 4, direction = "up" })
rex.bind("ctrl+a>shift+l", "pane.resize", { amount = 6, direction = "right" })
rex.bind("repeat/shift+l", "pane.resize", { amount = 6, direction = "right" })
