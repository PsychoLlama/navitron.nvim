local M = {}

--- Buffer-local state for a Navitron buffer (`vim.b.navitron`).
--- @class navitron.State
--- @field path string The directory the buffer is displaying.

--- Plugin-global state (`vim.g.navitron`).
--- @class navitron.GlobalState
--- @field cursor_positions table<string, integer> Last cursor line, keyed by path.
--- @field previous_buffer? string Path of the last-focused buffer, if any.

local function initialize_navitron_buffer(path)
  local setlocal = require('navitron.utils').setlocal

  setlocal('autoread', true)
  setlocal('bufhidden', 'hide')
  setlocal('buflisted', false)
  setlocal('buftype', 'nofile')
  setlocal('modifiable', false)
  setlocal('number', false)
  setlocal('readonly', true)
  setlocal('signcolumn', 'no')
  setlocal('swapfile', false)
  setlocal('wrap', true)

  -- Remove trailing slashes to simplify downstream scripts.
  local normalized_path = path:gsub('/+$', '')

  --- @type navitron.State
  vim.b.navitron = {
    path = normalized_path == '' and '/' or normalized_path,
  }

  -- Run `:!` and friends from the directory on screen. Fails without permission
  -- to enter the directory, but we might still be able to list it.
  pcall(vim.api.nvim_cmd, {
    cmd = 'bcd',
    args = { vim.b.navitron.path },
    magic = { file = false, bar = false },
  }, {})

  require('navitron.keymap').init()
end

--- Set while `open(...)` is switching buffers.
local is_opening = false

--- Edit a directory. This fires `BufEnter`, which calls `open(...)` again. Block
--- the inner call so the directory is only read and drawn once.
--- @param path string
local function edit_directory(path)
  is_opening = true
  local ok, err = pcall(vim.api.nvim_cmd, {
    cmd = 'edit',
    args = { path },
    magic = { file = false, bar = false },
  }, {})
  is_opening = false

  if not ok then
    error(err, 0)
  end
end

--- @param config? navitron.Config
function M.setup(config)
  -- Officially recommended way to disable netrw.
  -- See `:help netrw-noload`
  vim.g.loaded_netrw = true
  vim.g.loaded_netrwPlugin = true

  -- Same for its successor. See `:help g:loaded_nvim_dir_plugin`
  vim.g.loaded_nvim_dir_plugin = true

  -- Initialize global state.
  --- @type navitron.GlobalState
  vim.g.navitron = {
    cursor_positions = {},
    previous_buffer = nil,
  }

  require('navitron.config').set(config or {})
end

--- Open the directory with Navitron. Replaces the current window.
--- @param directory_path string
function M.open(directory_path)
  if is_opening then
    return
  end

  if vim.fn.isdirectory(directory_path) == 0 then
    error('Navitron: Not a directory: ' .. directory_path)
  end

  -- Relative paths would break after changing directories.
  directory_path = vim.fn.fnamemodify(directory_path, ':p')

  -- `open(...)` can be called from existing buffers. Make sure we're
  -- operating in a new buffer, rather than overwriting an old.
  if vim.fn.expand('%:p') ~= directory_path then
    edit_directory(directory_path)
  end

  if vim.b.navitron == nil then
    initialize_navitron_buffer(directory_path)
  end

  require('navitron.render').render()

  if vim.g.navitron.previous_buffer ~= nil then
    require('navitron.utils').focus_cursor_over_path(
      vim.g.navitron.previous_buffer
    )
  end
end

return M
