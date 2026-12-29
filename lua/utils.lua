--- @class Utils
local M = {
  --- @return boolean
  is_windows = function()
    local platform = vim.uv.os_uname().sysname
    return platform == 'Windows_NT'
  end,
  --- @return boolean
  is_mac = function()
    local platform = vim.uv.os_uname().sysname
    return platform == 'Darwin'
  end,
  --- @return boolean
  is_wsl = function()
    return vim.fn.isdirectory '/mnt/c' == 1
  end,
  --- @return boolean
  is_kitty = function()
    return vim.env.KITTY_WINDOW_ID ~= nil
  end,
  --- @return string
  get_cwd_name = function()
    return vim.fn.fnamemodify(vim.fn.getcwd(), ':t')
  end,
  --- Opens the parent folder in the file manager with the file selected via the
  --- org.freedesktop.FileManager1 D-Bus interface (Dolphin, Nautilus, Nemo, Thunar…)
  --- @param path string absolute path to the file
  --- @param on_error? fun() called on the main loop if dbus-send is missing or the call fails
  dbus_show_item = function(path, on_error)
    on_error = on_error or function() end
    if vim.fn.executable 'dbus-send' == 0 then
      on_error()
      return
    end

    -- commas are array separators for dbus-send
    local uri = vim.uri_from_fname(path):gsub(',', '%%2C')
    vim.system({
      'dbus-send',
      '--session',
      '--print-reply',
      '--dest=org.freedesktop.FileManager1',
      '--type=method_call',
      '/org/freedesktop/FileManager1',
      'org.freedesktop.FileManager1.ShowItems',
      'array:string:' .. uri,
      'string:',
    }, {}, function(result)
      if result.code ~= 0 then
        vim.schedule(on_error)
      end
    end)
  end,
}

return M
