require('which-key').add {
  {
    '<Leader>e',
    function()
      require('snacks').picker.explorer()
    end,
    desc = 'File tree',
    icon = '󰙅',
  },
  {
    '<Leader>E',
    function()
      local path = vim.api.nvim_buf_get_name(0)
      if path == '' or vim.bo.buftype ~= '' or not vim.uv.fs_stat(path) then
        vim.notify('Current buffer is not a file on disk', vim.log.levels.WARN)
        return
      end

      local utils = require 'utils'
      if utils.is_mac() then
        vim.system { 'open', '-R', path }
      elseif utils.is_windows() then
        vim.system { 'explorer', '/select,' .. path }
      elseif utils.is_wsl() then
        local win_path = vim.trim(vim.system({ 'wslpath', '-w', path }):wait().stdout or '')
        vim.system { 'explorer.exe', '/select,' .. win_path }
      else
        utils.dbus_show_item(path, function()
          vim.ui.open(vim.fs.dirname(path))
        end)
      end
    end,
    desc = 'Reveal in file manager',
    icon = '',
  },
  { '<Leader>f', group = 'Find' },
  {
    '<Leader>,',
    function()
      require('snacks').picker.buffers()
    end,
    desc = 'Open buffers',
  },
  {
    '<Leader>f/',
    function()
      require('snacks').picker.resume()
    end,
    desc = 'Resume previous search',
  },
  {
    '<Leader>fl',
    function()
      require('snacks').picker.lines()
    end,
    desc = 'Lines',
  },
  {
    '<Leader>fw',
    function()
      require('snacks').picker.grep {
        hidden = true,
        ignored = true,
      }
    end,
    desc = 'Word',
    cond = vim.fn.executable 'rg' == 1,
  },
  {
    '<Leader>fw',
    function()
      require('snacks').picker.grep_word { hidden = true, ignored = true }
    end,
    cond = vim.fn.executable 'rg' == 1,
    desc = 'Word (selection)',
    mode = { 'x' },
  },
  {
    '<Leader>fh',
    function()
      require('snacks').picker.help()
    end,
    desc = 'Help',
  },
  {
    '<Leader>fk',
    function()
      require('snacks').picker.keymaps()
    end,
    desc = 'Keymaps',
  },
  {
    '<Leader>fn',
    function()
      require('snacks').picker.notifications()
    end,
    desc = 'Notifications',
  },
  {
    '<Leader>fm',
    function()
      require('snacks').picker.marks()
    end,
    desc = 'Marks',
  },
  {
    '<Leader>fs',
    function()
      require('snacks').picker.smart { hidden = true, ignored = true }
    end,
    desc = 'Files (smart)',
  },
  {
    '<Leader>ff',
    function()
      require('snacks').picker.files { hidden = true, ignored = true }
    end,
    desc = 'Files (all)',
  },
  {
    '<Leader>fr',
    function()
      require('snacks').picker.recent {
        filter = {
          paths = {
            [vim.fn.getcwd()] = true,
          },
        },
      }
    end,
    desc = 'Files (recent)',
  },
  {
    '<Leader>fp',
    function()
      require('snacks').picker.snippets()
    end,
    desc = 'Snippets',
  },
  {
    '<Leader>fu',
    function()
      require('snacks').picker.undo()
    end,
    desc = 'Undo history',
  },
  {
    '<Leader>fj',
    function()
      require('snacks').picker.jumps()
    end,
    desc = 'Jumps',
  },
  {
    '<Leader>fc',
    function()
      require('snacks').picker.command_history()
    end,
    desc = 'Commands',
  },
}
