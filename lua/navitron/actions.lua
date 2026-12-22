local cursor = require('navitron.cursor')
local navitron = require('navitron')
local utils = require('navitron.utils')

local M = {}

local function get_file_or_directory_under_cursor()
  return require('navitron.listing').get()[vim.fn.line('.')]
end

function M.go_up(dir_count)
  cursor.save_position()

  local prev_dir_path = vim.b.navitron.path
  local target_dir = vim.b.navitron.path

  while dir_count > 0 do
    target_dir = vim.fn.fnamemodify(target_dir, ':h')
    dir_count = dir_count - 1
  end

  navitron.open(target_dir)
  utils.focus_cursor_over_path(prev_dir_path)
end

--- Open the parent directory.
function M.open_parent()
  M.go_up(1)
end

--- Open the Navitron entry under the cursor.
function M.open()
  local directory = get_file_or_directory_under_cursor()

  if directory == nil then
    return
  end

  cursor.save_position()

  if vim.fn.isdirectory(directory.path) == 1 then
    navitron.open(directory.path)
  else
    pcall(function()
      -- Raises an error if the file is open in another instance of neovim.
      vim.cmd.edit(vim.fn.fnameescape(directory.path))
    end)
  end
end

--- Open the home directory.
function M.open_home()
  local homedir = vim.uv.os_homedir()

  if not homedir then
    vim.notify("Couldn't resolve home directory.", vim.log.levels.WARN)
    return
  end

  navitron.open(homedir)
end

--- Check if something exists at the path, and complain if so. Guards against
--- silently overwriting files.
--- @param path string
--- @return boolean
local function is_taken(path)
  -- `lstat` also catches broken symlinks.
  if not vim.uv.fs_lstat(path) then
    return false
  end

  vim.notify('Navitron: Already exists: ' .. path, vim.log.levels.ERROR)
  return true
end

local function create_file(name, callback)
  local absolute_path = vim.fs.joinpath(vim.b.navitron.path, name)

  if is_taken(absolute_path) then
    return
  end

  vim.fn.writefile({}, absolute_path)
  require('navitron.render').render()
  utils.focus_cursor_over_path(absolute_path)

  if callback then
    callback()
  end
end

local function create_directory(name, callback)
  local absolute_path = vim.fs.joinpath(vim.b.navitron.path, name)

  if is_taken(absolute_path) then
    return
  end

  vim.fn.mkdir(absolute_path)
  require('navitron.render').render()
  utils.focus_cursor_over_path(absolute_path)

  if callback then
    callback()
  end
end

--- Create a new file, but don't open it yet.
function M.new_file()
  vim.ui.input({ prompt = 'New file' }, function(file)
    if not file or file == '' then
      return
    end

    create_file(file)
  end)
end

--- Create a new file and open it immediately.
function M.open_new_file()
  vim.ui.input({ prompt = 'New file' }, function(file)
    if not file or file == '' then
      return
    end

    create_file(file, M.open)
  end)
end

--- Create a new directory, but don't open it yet.
function M.new_directory()
  vim.ui.input({ prompt = 'New directory' }, function(directory)
    if not directory or directory == '' then
      return
    end

    create_directory(directory)
  end)
end

--- Create a new directory and open it immediately.
function M.open_new_directory()
  vim.ui.input({ prompt = 'New directory' }, function(directory)
    if not directory or directory == '' then
      return
    end

    create_directory(directory, M.open)
  end)
end

--- Recursively delete the file or directory under the cursor. Blocks until it
--- finishes so the listing never shows something half deleted. `<C-c>` cancels.
function M.delete()
  local entry = get_file_or_directory_under_cursor()

  if entry == nil then
    return
  end

  if vim.fn.confirm('Delete ' .. entry.name .. '?', '&Yes\n&No') ~= 1 then
    return
  end

  -- Clear the confirmation first, or both messages trigger a hit-enter prompt.
  vim.cmd.redraw()
  vim.api.nvim_echo({
    { 'Deleting ' .. entry.name .. '... (<C-c> to cancel)' },
  }, false, {})
  vim.cmd.redraw()

  -- YOLO. Waiting on a process (unlike `vim.fn.delete`) can be interrupted.
  local command = vim.system({ 'rm', '-rf', '--', entry.path })
  local finished, result = pcall(command.wait, command)

  vim.api.nvim_echo({ { '' } }, false, {})
  require('navitron.render').render()

  if not finished then
    vim.notify(
      'Navitron: Stopped. ' .. entry.name .. ' may be partially deleted.',
      vim.log.levels.WARN
    )
  elseif result.code ~= 0 then
    vim.notify('Navitron: ' .. vim.trim(result.stderr), vim.log.levels.ERROR)
  end
end

--- @param entry navitron.Entry
--- @param path string Relative paths resolve from the directory on screen.
local function move_entry(entry, path)
  local new_path = vim.fn.fnamemodify(path, ':p'):gsub('/+$', '')

  if new_path == entry.path or is_taken(new_path) then
    return
  end

  local ok, result = pcall(function()
    vim.fn.mkdir(vim.fn.fnamemodify(new_path, ':h'), 'p')
    return vim.fn.rename(entry.path, new_path)
  end)

  if not ok or result ~= 0 then
    vim.notify(
      ("Navitron: Couldn't move %s to %s"):format(entry.name, new_path),
      vim.log.levels.ERROR
    )
  end

  require('navitron.render').render()
  utils.focus_cursor_over_path(new_path)
end

--- Rename the entry under the cursor.
function M.rename()
  local entry = get_file_or_directory_under_cursor()

  if entry == nil then
    return
  end

  vim.ui.input({ prompt = 'Rename' }, function(target_name)
    if not target_name or target_name == '' then
      return
    end

    local new_path = vim.fn.fnamemodify(entry.path, ':h')
      .. '/'
      .. target_name

    move_entry(entry, new_path)
  end)
end

--- Move the entry under the cursor to a new location.
function M.move()
  local entry = get_file_or_directory_under_cursor()

  if entry == nil then
    return
  end

  vim.ui.input({
    prompt = 'Move',
    default = entry.path,
    completion = 'file',
  }, function(new_path)
    if new_path and new_path ~= '' then
      move_entry(entry, new_path)
    end
  end)
end

--- Fuzzy search for files (excludes directories).
function M.find_file()
  require('telescope.builtin').find_files({
    cwd = vim.b.navitron.path,
    find_command = require('navitron.fd').command({
      '--type',
      'file',
    }),
  })
end

--- Fuzzy search for directories.
function M.find_directory()
  require('navitron.pickers').find_directory({
    cwd = vim.b.navitron.path,
  })
end

return M
