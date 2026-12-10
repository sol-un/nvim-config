--- Derived from mini.sessions' own state, so deletions done elsewhere are reflected
--- @return string|nil
local current_session = function()
  return vim.v.this_session ~= '' and vim.fn.fnamemodify(vim.v.this_session, ':t') or nil
end

local WORKTREE_ICON = ' '

--- @param sessions table<string, { name: string, path: string, modify_time: number }>
local sessions_by_modify_time = function(sessions)
  local session_metas = vim
    .iter(vim.tbl_values(sessions))
    :filter(function(session)
      return session.name ~= current_session()
    end)
    :totable()

  table.sort(session_metas, function(a, b)
    return a.modify_time > b.modify_time
  end)

  return session_metas
end

--- @param action "read"|"delete"
local read_or_delete = function(action)
  local ms = require 'mini.sessions'
  local ws = require 'worktree-sessions'
  ws.prune_stale()

  local items = vim
    .iter(sessions_by_modify_time(ms.detected))
    :map(function(session)
      local label, is_worktree = ws.label(session)
      return { session = session.name, text = (is_worktree and WORKTREE_ICON or '') .. label }
    end)
    :totable()

  if action == 'read' then
    for _, dir in ipairs(ws.unopened()) do
      table.insert(items, { dir = dir, text = WORKTREE_ICON .. ws.dir_label(dir) .. ' (new)' })
    end
  end

  local current = current_session()
  local current_label = current and ms.detected[current] and ws.label(ms.detected[current]) or current
  local current_suffix = current_label ~= nil and ' (current: ' .. current_label .. ')' or ''

  vim.ui.select(items, {
    prompt = 'Select session to ' .. action .. current_suffix,
    format_item = function(item)
      return item.text
    end,
  }, function(item)
    if not item then
      return
    end

    if item.dir then
      ws.open(item.dir)
    else
      ms[action](item.session)
    end
  end)
end

return {
  { 'notjedi/nvim-rooter.lua', lazy = false, opts = {} },
  {
    'nvim-mini/mini.sessions',
    lazy = false,
    opts = {
      autoread = true,
      autowrite = true,
      hooks = {
        post = {
          read = function()
            vim.api.nvim_exec_autocmds('User', {
              pattern = 'SessionRead',
            })

            vim.cmd ':Rooter'
          end,
        },
      },
    },
    keys = {
      {
        '<Leader>sd',
        function()
          read_or_delete 'delete'
        end,
        desc = 'Delete',
      },
      {
        '<Leader>sf',
        function()
          read_or_delete 'read'
        end,
        desc = 'Select',
      },
      {
        '<Leader>ss',
        function()
          local session_name = require('utils').get_cwd_name()
          require('mini.sessions').write(session_name)
          require('mini.sessions').read(session_name)
        end,
        desc = 'Create & switch to',
      },
      {
        '<Leader>qr',
        function()
          -- Preserves current session
          require('mini.sessions').restart()
        end,
        desc = 'Restart',
      },
    },
  },
}
