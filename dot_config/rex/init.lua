-- ~/.config/rex/init.lua -- synced by chezmoi; keep it machine-agnostic.
-- Per-machine settings (rex.host declarations, local key tweaks) belong in
-- ~/.config/rex/local.lua, which is intentionally unmanaged. See the end.
--
--   rex config reload   apply edits        rex config check   validate
--   rex keymap          what is bound      rex actions        what is defined
--   Docs: https://www.superlogical.com/rex/docs/customize/config
--
-- Rex replaces tmux as the local multiplexer (fish skips tmux_autoattach when
-- REX_BLOCK is set). The bindings below keep the tmux muscle memory from
-- dot_config/tmux/tmux.conf: prefix ctrl+b, ctrl+h/j/k/l between panes,
-- alt+h/l between tabs, ctrl+alt+h/j/k/l to resize. Rex's own cmd shortcuts
-- are left as they are: cmd+t tab, cmd+d / shift+cmd+d split, cmd+w close,
-- cmd+k session picker, cmd+p go-to-anything, shift+cmd+c copy mode,
-- alt+cmd+arrows focus pane, cmd+up/down jump between prompts.

local TERMINAL = "com.superlogical.terminal"

-- ---------------------------------------------------------------------------
-- Smart pane navigation (the Rex counterpart of vim-tmux-navigator).
--
-- ctrl+h/j/k/l move focus between panes, except when the pane's foreground
-- program wants the key itself (vim, fzf, an ssh/mosh/tmux session), and
-- except at an edge with no pane that way, where the key goes to the terminal
-- so ctrl+l still clears a lone shell. ctrl+\ returns to the previous pane.
--
-- nvim's keymaps (dot_config/nvim/lua/config/keymaps.lua) run
-- `rex do nav direction=<d> force=true` when a window motion hits nvim's own
-- edge, so moving out of nvim into the next pane works too.

local PASSTHROUGH = {
  vim = true, vi = true, view = true, nvim = true, gvim = true, vimdiff = true,
  fzf = true, ssh = true, mosh = true, ["mosh-client"] = true, tmux = true,
}

local function basename(path)
  return (path or ""):match("([^/]+)$") or ""
end

local function foreground_program()
  local p = rex.block.call(TERMINAL, "process", {})
  local fg = p and p.foreground
  if not fg then return nil end
  local argv0 = fg.argv0
  if argv0 == nil or argv0 == "" then argv0 = fg.name end
  return basename(argv0)
end

local function focused_block()
  local view = rex.session.view{}
  if not view then return nil end
  for _, w in ipairs(view.windows or {}) do
    if w.window_id == view.active_window_id then return w.focused_block_id end
  end
end

local function queue(action, args)
  -- No client when run from the CLI (e.g. from nvim); then there is no key to
  -- pass through anyway.
  pcall(rex.client.queue, action, args)
end

rex.action{
  name        = "nav",
  title       = "Focus Pane (vim-aware)",
  category    = "Pane",
  description = "Move focus like vim-tmux-navigator: vim, fzf, ssh and tmux keep "
             .. "the key, and at an edge the key goes to the terminal.",
  args        = { direction = "string", key = "string?", force = "boolean?" },
  run = function(ctx, args)
    if not args.force then
      local prog = foreground_program()
      if prog and PASSTHROUGH[prog] then
        if args.key then queue("pane.send_key", { key = args.key }) end
        return
      end
    end
    if args.direction == "back" then
      queue("client.navigate.back")
      return
    end
    local before = focused_block()
    local _, err = rex.session.focus_direction{ direction = args.direction, wrap = false }
    if err then error(err, 0) end
    if args.key and focused_block() == before then
      queue("pane.send_key", { key = args.key })
    end
  end,
}

rex.bind("ctrl+h",  "nav", { direction = "left",  key = "ctrl+h" })
rex.bind("ctrl+j",  "nav", { direction = "down",  key = "ctrl+j" })
rex.bind("ctrl+k",  "nav", { direction = "up",    key = "ctrl+k" })
rex.bind("ctrl+l",  "nav", { direction = "right", key = "ctrl+l" })
rex.bind("ctrl+\\", "nav", { direction = "back",  key = "ctrl+\\" })

-- ---------------------------------------------------------------------------
-- Prefix-free keys, as in tmux.conf's `bind -n` lines.

rex.bind("alt+h", "client.tab.previous")
rex.bind("alt+l", "client.tab.next")

rex.bind("ctrl+alt+h", "pane.resize", { direction = "left",  amount = 2 })
rex.bind("ctrl+alt+j", "pane.resize", { direction = "down",  amount = 2 })
rex.bind("ctrl+alt+k", "pane.resize", { direction = "up",    amount = 2 })
rex.bind("ctrl+alt+l", "pane.resize", { direction = "right", amount = 2 })

-- ---------------------------------------------------------------------------
-- tmux prefix sequences. ctrl+b alone no longer reaches the terminal, so
-- ctrl+b b (and ctrl+b ctrl+b) send it through, exactly as the nested-tmux
-- setup in tmux.conf did; that is how you drive a remote tmux over ssh.

local P = "ctrl+b>"

rex.bind(P .. "b",      "pane.send_key", { key = "ctrl+b" })
rex.bind(P .. "ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- windows -> tabs
rex.bind(P .. "c", "client.tab.new")
rex.bind(P .. "n", "client.tab.next")
rex.bind(P .. "p", "client.tab.previous")
rex.bind(P .. "h", "client.tab.move", { direction = "backward" })  -- swap-window -1
rex.bind(P .. "l", "client.tab.move", { direction = "forward" })   -- swap-window +1
rex.bind(P .. ",", "client.tab.rename")
for i = 1, 9 do
  rex.bind(P .. i, "client.tab.goto", { index = i })
end

-- panes
rex.bind(P .. "shift+\\", "pane.split", { direction = "right" })  -- |  (tmux.conf)
rex.bind(P .. "-",        "pane.split", { direction = "down" })   -- -  (tmux.conf)
rex.bind(P .. "shift+5",  "pane.split", { direction = "right" })  -- %  (tmux default)
rex.bind(P .. "shift+'",  "pane.split", { direction = "down" })   -- "  (tmux default)
rex.bind(P .. "z",        "pane.zoom")
rex.bind(P .. "x",        "pane.close")
rex.bind(P .. "o",        "pane.focus_next")
rex.bind(P .. ";",        "client.navigate.back")                 -- last-pane
rex.bind(P .. "space",    "pane.balance")
rex.bind(P .. "shift+,",  "pane.rename")                          -- <  (pane title)
rex.bind(P .. "left",  "pane.focus", { direction = "left" })
rex.bind(P .. "down",  "pane.focus", { direction = "down" })
rex.bind(P .. "up",    "pane.focus", { direction = "up" })
rex.bind(P .. "right", "pane.focus", { direction = "right" })
rex.bind(P .. "r", "client.mode.enter", { name = "resize" })

-- sessions and the rest
rex.bind(P .. "s",       "session.switch")
rex.bind(P .. "shift+4", "session.rename")                        -- $
rex.bind(P .. "w",       "pane.go_to")                            -- choose-tree
rex.bind(P .. "[",       "pane.copy_mode.enter")
rex.bind(P .. "]",       "pane.paste")
rex.bind(P .. "shift+p", "pane.paste")
rex.bind(P .. "shift+;", "client.palette.toggle")                 -- :
rex.bind(P .. "shift+/", "client.palette.toggle")                 -- ?
rex.bind(P .. "shift+r", "client.config.reload")                  -- R

-- ---------------------------------------------------------------------------
-- Resize mode: ctrl+b r, then h/j/k/l or arrows (shift for bigger steps),
-- = to balance, z to zoom, enter/q/escape to leave. Exclusive, so nothing is
-- typed into the terminal by accident meanwhile.

rex.mode("resize", { exclusive = true })
for key, dir in pairs{ h = "left", j = "down", k = "up", l = "right",
                       left = "left", down = "down", up = "up", right = "right" } do
  rex.bind("resize/" .. key,            "pane.resize", { direction = dir, amount = 2 })
  rex.bind("resize/shift+" .. key,      "pane.resize", { direction = dir, amount = 10 })
end
rex.bind("resize/=",     "pane.balance")
rex.bind("resize/z",     "pane.zoom")
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/q",     "client.mode.exit")

-- ---------------------------------------------------------------------------
-- Session restore. Rex brings every session, tab and pane back after a server
-- restart. Claude Code resumes through the hook `rex skill setup` installs
-- (dot_claude/settings.json.tmpl carries it) and Rex's built-in trust rule.
-- Interactive ssh sessions come back too: Rex relaunches the same command and
-- you land in your shell in the same directory when you quit it.
-- Docs: https://www.superlogical.com/rex/docs/customize/resume-rules

-- rex.match.any is documented but not yet in server build 2202, so the rule
-- is skipped until a server has it; `rex config check` lists it when in force.
if rex.match.any then
  rex.set("resume.trust.ssh", {
    command = { "ssh", rex.match.any },
    flags = {
      ["-A"] = "keep",
      ["-t"] = "keep",
      ["-p"] = { "keep", values = 1 },
      ["-l"] = { "keep", values = 1 },
      ["-J"] = { "keep", values = 1 },
    },
    detect = true,
  })
end

-- Tighten Claude Code's rule if wanted, e.g.
--   rex.set("resume.trust.claude.dir", "~/code")
--   rex.set("resume.trust.claude.flags.--dangerously-skip-permissions", "drop")

-- ---------------------------------------------------------------------------
-- Per-machine file. Hosts are the usual content, e.g.
--   rex.host{ label = "studio", endpoint = "ssh://dwood@studio.local" }
-- so the iPhone and every Mac that follows this home see the same list.
-- (Hosts added with `rex hosts add` are stored by the server instead.)

local ok, err = pcall(require, "local")
if not ok and not tostring(err):find("module 'local' not found", 1, true) then
  rex.log("local.lua failed to load: " .. tostring(err))
end
