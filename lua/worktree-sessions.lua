-- Sessions for t3 worktrees: t3-code creates and removes them, Neovim only labels, discovers and prunes

local T3_WORKTREES = vim.fs.normalize '~/.t3/worktrees'

-- Branch prefixes that carry no meaning in a label
local NOISE_PREFIXES = { 'solovev.aa/', 't3/' }

--- @param path string
local normalize = function(path)
  return vim.fs.normalize(vim.fn.fnamemodify(path, ':p'))
end

--- @param dir string
local is_t3_worktree_dir = function(dir)
  return vim.startswith(dir, T3_WORKTREES .. '/')
end

--- Working directory recorded in a session file (the `cd` line written by `curdir`)
--- @param path string
--- @return string|nil
local session_cwd = function(path)
  local ok, lines = pcall(vim.fn.readfile, path)

  if not ok then
    return nil
  end

  for _, line in ipairs(lines) do
    local dir = line:match '^cd (.+)$'

    if dir then
      return normalize(vim.fn.expand(dir))
    end
  end
end

--- Project and branch of a linked worktree, read straight from its git files: cheap enough for every
--- session in a picker. A linked worktree has a `.git` file pointing into `<repo>/.git/worktrees/`,
--- unlike a main checkout (a `.git` directory) or a submodule (a `.git` file pointing into `modules/`)
--- @param dir string
--- @return { project: string, branch: string|nil }|nil
local worktree_info = function(dir)
  local dotgit = vim.fs.joinpath(dir, '.git')
  local stat = vim.uv.fs_stat(dotgit)

  if not stat or stat.type ~= 'file' then
    return nil
  end

  local gitdir = (vim.fn.readfile(dotgit, '', 1)[1] or ''):match '^gitdir: (.+)$'
  gitdir = gitdir and vim.fs.normalize(gitdir)
  local repo = gitdir and gitdir:match '^(.*)/%.git/worktrees/[^/]+$'

  if not repo then
    return nil
  end

  local ok, head = pcall(vim.fn.readfile, vim.fs.joinpath(gitdir, 'HEAD'), '', 1)
  local branch = ok and (head[1] or ''):match '^ref: refs/heads/(.+)$' or nil

  if branch then
    for _, prefix in ipairs(NOISE_PREFIXES) do
      if vim.startswith(branch, prefix) then
        branch = branch:sub(#prefix + 1)
        break
      end
    end
  end

  return { project = vim.fs.basename(repo), branch = branch }
end

--- @param dir string
--- @return string|nil label, boolean is_worktree
local label_for_dir = function(dir)
  local info = worktree_info(dir)

  if not info then
    return nil, false
  end

  return info.branch and (info.project .. ' · ' .. info.branch) or nil, true
end

local M = {}

--- Session label: `<project> · <branch>` for a worktree session, the session key otherwise
--- @param session { name: string, path: string }
--- @return string label, boolean is_worktree
M.label = function(session)
  local dir = session_cwd(session.path)

  if not dir then
    return session.name, false
  end

  local label, is_worktree = label_for_dir(dir)
  return label or session.name, is_worktree
end

--- Label for a directory that has no session yet, falling back to its basename (the future key)
--- @param dir string
M.dir_label = function(dir)
  return label_for_dir(dir) or vim.fs.basename(dir)
end

--- Discard stale sessions: those whose t3 worktree no longer exists. The current session is kept so
--- that autowrite doesn't recreate the file on exit.
M.prune_stale = function()
  local ms = require 'mini.sessions'

  for name, session in pairs(ms.detected) do
    local dir = session_cwd(session.path)

    if dir and is_t3_worktree_dir(dir) and vim.fn.isdirectory(dir) == 0 and normalize(session.path) ~= normalize(vim.v.this_session) then
      vim.fn.delete(session.path)
      ms.detected[name] = nil
    end
  end
end

--- Unopened worktrees: t3 worktrees no session points at, newest first
--- @return string[]
M.unopened = function()
  local ms = require 'mini.sessions'
  local opened = {}

  for name, session in pairs(ms.detected) do
    opened[name] = true
    local dir = session_cwd(session.path)

    if dir then
      opened[dir] = true
    end
  end

  local dirs = vim
    .iter(vim.fn.glob(T3_WORKTREES .. '/*/*', true, true))
    :map(normalize)
    :filter(function(dir)
      return vim.fn.isdirectory(dir) == 1 and not opened[dir] and not opened[vim.fs.basename(dir)]
    end)
    :totable()

  local mtimes = {}

  for _, dir in ipairs(dirs) do
    mtimes[dir] = vim.fn.getftime(dir)
  end

  table.sort(dirs, function(a, b)
    return mtimes[a] > mtimes[b]
  end)

  return dirs
end

--- Create the session for an unopened worktree and switch to it. The session is written as a bare
--- `cd` first: `MiniSessions.write` would capture the current project's buffers under the new key.
--- @param dir string
M.open = function(dir)
  local ms = require 'mini.sessions'
  local name = vim.fs.basename(dir)
  local file = vim.fs.joinpath(normalize(ms.config.directory), name)
  vim.fn.writefile({ 'cd ' .. vim.fn.fnameescape(vim.fn.fnamemodify(dir, ':~')) }, file)

  ms.detected[name] = { modify_time = vim.fn.getftime(file), name = name, path = file, type = 'global' }
  ms.read(name)
end

return M
