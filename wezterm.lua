-- ~/.config/wezterm/wezterm.lua
local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()

--------------------------------------------------------------------------------
-- Shell
--------------------------------------------------------------------------------
-- Windows: use PowerShell 7 instead of the cmd.exe fallback. Left unset on
-- Linux/macOS so this config keeps using the normal shell there.
if wezterm.target_triple:find('windows') then
  config.default_prog = { 'pwsh.exe', '-NoLogo' }
end

--------------------------------------------------------------------------------
-- Theme / palette
--------------------------------------------------------------------------------
local SCHEME = 'Catppuccin Mocha'
config.color_scheme = SCHEME
local palette = wezterm.color.get_builtin_schemes()[SCHEME]

-- Catppuccin Mocha accents used for the tab bar / status.
local mocha = {
  base = '#1e1e2e',
  mantle = '#181825',
  crust = '#11111b',
  surface0 = '#313244',
  surface1 = '#45475a',
  text = '#cdd6f4',
  subtext = '#a6adc8',
  overlay = '#6c7086',
  blue = '#89b4fa',
  sapphire = '#74c7ec',
  green = '#a6e3a1',
  yellow = '#f9e2af',
  peach = '#fab387',
  red = '#f38ba8',
  mauve = '#cba6f7',
}

--------------------------------------------------------------------------------
-- Fonts
--------------------------------------------------------------------------------
config.font = wezterm.font_with_fallback {
  { family = 'JetBrains Mono', weight = 'Medium', harfbuzz_features = { 'calt=1', 'liga=1', 'clig=1' } },
  'Symbols Nerd Font',
}
config.font_size = 13.0
config.line_height = 1.05
config.freetype_load_target = 'Light'
config.freetype_render_target = 'HorizontalLcd'

--------------------------------------------------------------------------------
-- Appearance
--------------------------------------------------------------------------------
-- GNOME's Wayland backend mis-sizes the window on snap/tile (bottom rows
-- spill off-screen); run through XWayland instead, which resizes correctly.
config.enable_wayland = false

config.window_background_opacity = 0.92
config.macos_window_background_blur = 30      -- ignored on Linux, harmless
config.text_background_opacity = 1.0
config.window_decorations = 'RESIZE'
config.window_padding = { left = 14, right = 14, top = 12, bottom = 8 }
config.adjust_window_size_when_changing_font_size = false
config.window_close_confirmation = 'NeverPrompt'
config.scrollback_lines = 50000
config.enable_scroll_bar = false

-- Cursor
config.default_cursor_style = 'BlinkingBar'
config.cursor_blink_rate = 500
config.cursor_blink_ease_in = 'Constant'
config.cursor_blink_ease_out = 'Constant'

-- Inactive panes dim slightly so the focused one pops.
config.inactive_pane_hsb = { saturation = 0.85, brightness = 0.72 }

-- Subtle animated color scheme fade on switch is off by default; smooth resize:
config.animation_fps = 60
config.max_fps = 120

--------------------------------------------------------------------------------
-- Tab bar (fancy, powerline separators)
--------------------------------------------------------------------------------
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = false
config.hide_tab_bar_if_only_one_tab = false
config.tab_max_width = 32
config.show_new_tab_button_in_tab_bar = false

config.colors = {
  tab_bar = {
    background = mocha.crust,
    new_tab = { bg_color = mocha.crust, fg_color = mocha.overlay },
    new_tab_hover = { bg_color = mocha.surface0, fg_color = mocha.text },
  },
}

local SOLID_LEFT = utf8.char(0xe0b6)
local SOLID_RIGHT = utf8.char(0xe0b4)

local function tab_title(tab)
  local title = tab.tab_title
  if title and #title > 0 then
    return title
  end
  -- Fall back to the running program's basename.
  local uri = tab.active_pane.foreground_process_name or ''
  local proc = uri:gsub('(.*[/\\])(.*)', '%2')
  return proc ~= '' and proc or 'shell'
end

wezterm.on('format-tab-title', function(tab, tabs, _panes, _conf, hover, max_width)
  local active = tab.is_active
  local bg = active and mocha.mauve or mocha.surface0
  local fg = active and mocha.crust or mocha.subtext
  if hover and not active then
    bg = mocha.surface1
    fg = mocha.text
  end
  local edge = mocha.crust
  local idx = tostring(tab.tab_index + 1)
  local title = tab_title(tab)
  -- truncate
  local budget = (max_width or 24) - 6
  if #title > budget then
    title = wezterm.truncate_right(title, budget) .. '…'
  end
  return {
    { Background = { Color = edge } },
    { Foreground = { Color = bg } },
    { Text = SOLID_LEFT },
    { Background = { Color = bg } },
    { Foreground = { Color = fg } },
    { Attribute = { Intensity = active and 'Bold' or 'Normal' } },
    { Text = ' ' .. idx .. ' · ' .. title .. ' ' },
    { Background = { Color = edge } },
    { Foreground = { Color = bg } },
    { Text = SOLID_RIGHT },
    { Background = { Color = edge } },
    { Foreground = { Color = edge } },
    { Text = ' ' },
  }
end)

--------------------------------------------------------------------------------
-- Right-side status: workspace · git-ish cwd · battery · clock
--------------------------------------------------------------------------------
local function battery_status()
  local info = wezterm.battery_info()
  if not info or #info == 0 then
    return nil
  end
  local b = info[1]
  local pct = b.state_of_charge * 100
  local icon
  if b.state == 'Charging' then
    icon = ''
  elseif pct >= 80 then
    icon = ''
  elseif pct >= 50 then
    icon = ''
  elseif pct >= 25 then
    icon = ''
  else
    icon = ''
  end
  return string.format('%s %.0f%%', icon, pct)
end

-- Cache git lookups per-cwd so we don't shell out on every status tick.
local git_cache = {}
local GIT_TTL = 3 -- seconds

-- Returns branch name and a boolean "dirty" flag, or nil if not a git repo.
-- One `git status` call yields both the branch and whether the tree is dirty.
local function git_status(cwd)
  if not cwd or cwd == '' then
    return nil
  end
  local now = os.time()
  local hit = git_cache[cwd]
  if hit and (now - hit.at) < GIT_TTL then
    return hit.branch, hit.dirty
  end

  local ok, stdout = wezterm.run_child_process {
    'git', '-C', cwd, 'status', '--porcelain=v2', '--branch',
  }
  local branch, dirty = nil, false
  if ok and stdout then
    for line in stdout:gmatch('[^\n]+') do
      local head = line:match('^# branch%.head (.+)$')
      if head then
        branch = (head == '(detached)') and 'detached' or head
      elseif line:sub(1, 1) ~= '#' then
        dirty = true -- any non-header line = a changed/untracked file
      end
    end
  end

  git_cache[cwd] = { at = now, branch = branch, dirty = dirty }
  return branch, dirty
end

wezterm.on('update-status', function(window, pane)
  local cells = {}

  -- workspace
  table.insert(cells, { fg = mocha.mauve, text = '  ' .. window:active_workspace() })

  -- current working directory (basename)
  local cwd_uri = pane:get_current_working_dir()
  if cwd_uri then
    local cwd = ''
    if type(cwd_uri) == 'userdata' then
      cwd = cwd_uri.file_path or ''
    else
      cwd = tostring(cwd_uri):gsub('^file://[^/]*', '')
    end
    local base = cwd:gsub('/$', ''):gsub('(.*/)(.*)', '%2')
    if base ~= '' then
      table.insert(cells, { fg = mocha.sapphire, text = '  ' .. base })
    end

    -- git branch (only shows inside a repo)
    local branch, dirty = git_status(cwd)
    if branch then
      local mark = dirty and ' *' or ''
      table.insert(cells, {
        fg = dirty and mocha.yellow or mocha.green,
        text = ' ' .. branch .. mark,
      })
    end
  end

  -- battery
  local batt = battery_status()
  if batt then
    table.insert(cells, { fg = mocha.green, text = batt })
  end

  -- clock
  table.insert(cells, { fg = mocha.peach, text = wezterm.strftime('  %a %H:%M') })

  local elements = {}
  for i, cell in ipairs(cells) do
    if i > 1 then
      table.insert(elements, { Foreground = { Color = mocha.overlay } })
      table.insert(elements, { Text = '  ' })
    end
    table.insert(elements, { Foreground = { Color = cell.fg } })
    table.insert(elements, { Text = cell.text })
  end
  table.insert(elements, { Text = '  ' })
  window:set_right_status(wezterm.format(elements))

  -- Left status: sticky-mode badge takes priority, then the leader indicator.
  local function badge(label, color)
    window:set_left_status(wezterm.format {
      { Background = { Color = color } },
      { Foreground = { Color = mocha.crust } },
      { Attribute = { Intensity = 'Bold' } },
      { Text = ' ' .. label .. ' ' },
      { Background = { Color = mocha.crust } },
      { Foreground = { Color = color } },
      { Text = SOLID_RIGHT .. ' ' },
    })
  end

  local mode = window:active_key_table()
  if mode == 'resize_pane' then
    badge('⤢ RESIZE · arrows/hjkl · Esc', mocha.peach)
  elseif window:leader_is_active() then
    badge('⌨ LEADER', mocha.red)
  else
    window:set_left_status('')
  end
end)

--------------------------------------------------------------------------------
-- Keybindings — leader = CTRL+a (tmux-like)
--------------------------------------------------------------------------------
config.leader = { key = 'a', mods = 'CTRL', timeout_milliseconds = 1500 }

config.keys = {
  -- Splits
  { key = '\\', mods = 'LEADER', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  { key = '-', mods = 'LEADER', action = act.SplitVertical { domain = 'CurrentPaneDomain' } },

  -- Pane navigation (leader + hjkl)
  { key = 'h', mods = 'LEADER', action = act.ActivatePaneDirection 'Left' },
  { key = 'j', mods = 'LEADER', action = act.ActivatePaneDirection 'Down' },
  { key = 'k', mods = 'LEADER', action = act.ActivatePaneDirection 'Up' },
  { key = 'l', mods = 'LEADER', action = act.ActivatePaneDirection 'Right' },

  -- Pane resize (leader + arrows)
  { key = 'LeftArrow', mods = 'LEADER', action = act.AdjustPaneSize { 'Left', 5 } },
  { key = 'DownArrow', mods = 'LEADER', action = act.AdjustPaneSize { 'Down', 5 } },
  { key = 'UpArrow', mods = 'LEADER', action = act.AdjustPaneSize { 'Up', 5 } },
  { key = 'RightArrow', mods = 'LEADER', action = act.AdjustPaneSize { 'Right', 5 } },

  -- Pane management
  { key = 'z', mods = 'LEADER', action = act.TogglePaneZoomState },
  { key = 'x', mods = 'LEADER', action = act.CloseCurrentPane { confirm = true } },
  { key = 's', mods = 'LEADER', action = act.PaneSelect { mode = 'SwapWithActive' } },

  -- Pop the active pane out into its own window (no way back short of closing it).
  -- Does nothing when it's the last pane, since that would leave an empty window.
  { key = 'd', mods = 'LEADER', action = wezterm.action_callback(function(_win, pane)
      pane:move_to_new_window()
  end) },

  -- Brand-new window with a fresh shell. Creates; moves nothing (contrast: 'd').
  { key = 'o', mods = 'LEADER', action = act.SpawnWindow },

  -- Sticky resize mode: leader then Ctrl+r, then tap arrows/hjkl as many
  -- times as you like. Escape / Enter / q leaves the mode.
  { key = 'r', mods = 'LEADER|CTRL', action = act.ActivateKeyTable {
      name = 'resize_pane', one_shot = false, replace_current = true,
  } },

  -- Tabs
  { key = 't', mods = 'LEADER', action = act.SpawnTab 'CurrentPaneDomain' },
  { key = 'n', mods = 'LEADER', action = act.ActivateTabRelative(1) },
  { key = 'p', mods = 'LEADER', action = act.ActivateTabRelative(-1) },
  { key = 'q', mods = 'LEADER', action = act.CloseCurrentTab { confirm = true } },
  { key = ',', mods = 'LEADER', action = act.PromptInputLine {
      description = 'Rename tab:',
      action = wezterm.action_callback(function(win, _pane, line)
        if line then win:active_tab():set_title(line) end
      end),
  } },

  -- Jump to tab 1-9
  { key = '1', mods = 'LEADER', action = act.ActivateTab(0) },
  { key = '2', mods = 'LEADER', action = act.ActivateTab(1) },
  { key = '3', mods = 'LEADER', action = act.ActivateTab(2) },
  { key = '4', mods = 'LEADER', action = act.ActivateTab(3) },
  { key = '5', mods = 'LEADER', action = act.ActivateTab(4) },
  { key = '6', mods = 'LEADER', action = act.ActivateTab(5) },
  { key = '7', mods = 'LEADER', action = act.ActivateTab(6) },
  { key = '8', mods = 'LEADER', action = act.ActivateTab(7) },
  { key = '9', mods = 'LEADER', action = act.ActivateTab(-1) },

  -- Workspaces
  { key = 'w', mods = 'LEADER', action = act.ShowLauncherArgs { flags = 'FUZZY|WORKSPACES' } },
  { key = 'f', mods = 'LEADER', action = act.ShowLauncherArgs { flags = 'FUZZY|TABS' } },

  -- Copy / search / quick-select
  { key = '[', mods = 'LEADER', action = act.ActivateCopyMode },
  { key = '/', mods = 'LEADER', action = act.Search { CaseInSensitiveString = '' } },
  { key = ' ', mods = 'LEADER', action = act.QuickSelect },
  { key = 'v', mods = 'LEADER', action = act.PasteFrom 'Clipboard' },

  -- Font size
  { key = '=', mods = 'CTRL', action = act.IncreaseFontSize },
  { key = '-', mods = 'CTRL', action = act.DecreaseFontSize },
  { key = '0', mods = 'CTRL', action = act.ResetFontSize },

  -- Reload config
  { key = 'r', mods = 'LEADER', action = act.ReloadConfiguration },

  -- Send a literal CTRL+a with leader,a
  { key = 'a', mods = 'LEADER|CTRL', action = act.SendKey { key = 'a', mods = 'CTRL' } },
}

-- Fast tab switching with CMD/ALT numbers too
for i = 1, 9 do
  table.insert(config.keys, { key = tostring(i), mods = 'ALT', action = act.ActivateTab(i - 1) })
end

--------------------------------------------------------------------------------
-- Sticky key tables (stay active until you press Escape)
--------------------------------------------------------------------------------
-- To add another mode (e.g. pane-switching or tabs), copy this block, swap the
-- actions, and bind an activation key above with ActivateKeyTable { one_shot = false }.
config.key_tables = {
  resize_pane = {
    { key = 'h', action = act.AdjustPaneSize { 'Left', 3 } },
    { key = 'j', action = act.AdjustPaneSize { 'Down', 3 } },
    { key = 'k', action = act.AdjustPaneSize { 'Up', 3 } },
    { key = 'l', action = act.AdjustPaneSize { 'Right', 3 } },
    { key = 'LeftArrow', action = act.AdjustPaneSize { 'Left', 3 } },
    { key = 'DownArrow', action = act.AdjustPaneSize { 'Down', 3 } },
    { key = 'UpArrow', action = act.AdjustPaneSize { 'Up', 3 } },
    { key = 'RightArrow', action = act.AdjustPaneSize { 'Right', 3 } },
    -- Leave the mode
    { key = 'Escape', action = 'PopKeyTable' },
    { key = 'Enter', action = 'PopKeyTable' },
    { key = 'q', action = 'PopKeyTable' },
  },
}

--------------------------------------------------------------------------------
-- Mouse
--------------------------------------------------------------------------------
config.mouse_bindings = {
  -- Ctrl-click opens hyperlinks
  {
    event = { Up = { streak = 1, button = 'Left' } },
    mods = 'CTRL',
    action = act.OpenLinkAtMouseCursor,
  },
  -- Right-click pastes
  {
    event = { Down = { streak = 1, button = 'Right' } },
    mods = 'NONE',
    action = act.PasteFrom 'Clipboard',
  },
}

config.hyperlink_rules = wezterm.default_hyperlink_rules()

return config
