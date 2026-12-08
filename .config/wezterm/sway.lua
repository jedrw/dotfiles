local wezterm = require 'wezterm'
local module = {}

function module.apply_to_config(config)
  local last_tab_by_window = {}

  wezterm.on('update-status', function(window, pane)
    local tab = window:active_tab()
    if not tab then return end

    local win_id = window:window_id()
    local tab_id = tab:tab_id()
    if last_tab_by_window[win_id] == tab_id then return end

    -- Wait until the new tab's shell actually reports a CWD before locking in this tab_id
    local cwd_uri = pane:get_current_working_dir()
    if not cwd_uri or not cwd_uri.file_path then return end

    last_tab_by_window[win_id] = tab_id

    local path = cwd_uri.file_path:gsub('/+$', '')
    if path == '' or path == wezterm.home_dir then return end

    local target = path:match('([^/]+)$')
    if not target or target == '' then return end

    local ok, stdout = wezterm.run_child_process({ 'swaymsg', '-t', 'get_workspaces' })
    if not ok or not stdout then return end

    local workspaces = wezterm.json_parse(stdout)
    for _, ws in ipairs(workspaces) do
      if ws.name == target and not ws.focused then
        local cmd = string.format(
          'workspace "%s"; [app_id="dropdownddterm_id"] move container to workspace current; [app_id="dropdownddterm_id"] focus',
          target
        )
        wezterm.run_child_process({ 'swaymsg', cmd })
        break
      end
    end
  end)
end

return module
