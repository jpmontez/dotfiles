-- Rex config, mirroring tmux/.tmux.conf (prefix ctrl+a, tmux-pain-control).
-- Check: rex config check · Apply: rex config reload (or prefix r)
-- Appearance lives in Rex's app settings, not here; see README.md Post-Install.

local P = "ctrl+a>"
local function bind(keys, action, args) rex.bind(P .. keys, action, args) end

-- prefix
bind("a", "pane.send_key", { key = "ctrl+a" })
bind("r", "client.config.reload")

-- tabs (tmux windows), numbered from 1 like base-index 1
bind("c", "client.tab.new")
bind("n", "client.tab.next")
bind("p", "client.tab.previous")
bind("ctrl+n", "client.tab.next")
bind("ctrl+p", "client.tab.previous")
bind(",", "client.tab.rename")
bind("shift+7", "client.tab.close") -- &
for i = 1, 9 do bind(tostring(i), "client.tab.goto", { index = i }) end
bind("shift+,", "client.tab.move.backward") -- < (pain-control swap-window)
bind("shift+.", "client.tab.move.forward")  -- >

-- sessions
bind("s", "session.switch")
bind("shift+4", "session.rename") -- $
bind("shift+9", "session.previous") -- (
bind("shift+0", "session.next")     -- )

-- splits: tmux defaults (% ") and pain-control (| - \ _)
bind("shift+5", "pane.split", { direction = "right" })
bind("shift+'", "pane.split", { direction = "down" })
bind("shift+\\", "pane.split", { direction = "right" })
bind("-", "pane.split", { direction = "down" })

-- panes
bind("ctrl+a", "pane.focus_next") -- quick switch, like `bind ^A select-pane -t :.+`
bind("o", "pane.focus_next")
bind(";", "pane.focus_previous")
bind("h", "pane.focus", { direction = "left" })
bind("j", "pane.focus", { direction = "down" })
bind("k", "pane.focus", { direction = "up" })
bind("l", "pane.focus", { direction = "right" })
bind("z", "pane.zoom")
-- tmux kill-pane: closing the last pane closes the tab. Built-in pane.close won't (keep_last).
rex.action{
  name = "pane_kill",
  title = "Kill Pane",
  run = function(ctx)
    rex.call("block.close", { session_id = ctx.session_id, block_id = ctx.block_id, undoable = true })
  end,
}
bind("x", "pane_kill")
bind("shift+1", "pane.move_to_new_tab") -- !
bind("tab", "pane.balance") -- closest thing to next-layout
bind("[", "pane.copy_mode.enter")

-- resize: arrows by 10 (tmux.conf), HJKL by 5 (pain-control)
local dirs = { up = "k", down = "j", left = "h", right = "l" }
for dir, key in pairs(dirs) do
  bind(dir, "pane.resize", { direction = dir, amount = 10 })
  bind("shift+" .. key, "pane.resize", { direction = dir, amount = 5 })
end

-- tmux `bind -r`: prefix ctrl+r enters a repeat mode; enter/escape leaves
rex.mode("repeat", { exclusive = true })
bind("ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
for dir, key in pairs(dirs) do
  rex.bind("repeat/" .. dir, "pane.resize", { direction = dir, amount = 10 })
  rex.bind("repeat/shift+" .. key, "pane.resize", { direction = dir, amount = 5 })
end

-- Popups (tmux display-popup): a floating pane in the current pane's directory.
local function popup(name, title, size, command, keep_open)
  rex.action{
    name = name,
    title = title,
    run = function(ctx)
      local proc = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
      local options = { cwd = proc.foreground and proc.foreground.cwd, command = command }
      if keep_open then options.exit = { on_completion = false } end
      local margin = (1 - size) / 2
      rex.session.new_layer{
        bounds = { margin, margin, size, size },
        focus = true,
        layout = rex.layout.block{ flavor = "com.superlogical.terminal.shell", options = options },
      }
    end,
  }
end
-- `zsh -i -c` so the zshrc `claude` wrapper (resume-last-session) applies
popup("popup_claude", "Claude Popup", 0.85, { "zsh", "-i", "-c", "claude" })
popup("popup_shell", "Shell Popup", 0.85)
popup("popup_git_status", "Git Status Popup", 0.80, { "git", "status" }, true)
bind("g", "popup_claude")
bind("b", "popup_shell")
bind("shift+g", "popup_git_status")
