local highlights = require('navitron.highlights')

local M = {}

local namespace = vim.api.nvim_create_namespace('navitron')

--- Replace the current buffer's contents.
--- @param contents string[]
local function set_contents(contents)
  local setlocal = require('navitron.utils').setlocal

  setlocal('modifiable', true)
  setlocal('readonly', false)

  vim.api.nvim_buf_set_lines(0, 0, -1, false, contents)

  setlocal('modifiable', false)
  setlocal('readonly', true)
end

--- Format an entry for human eyes.
--- @param entry navitron.Entry
--- @return string
local function describe(entry)
  local line = entry.pretty_name

  if entry.type == 'link' then
    line = line .. ' -> ' .. entry.target
  end

  -- Filenames can contain newlines. Vim represents them as NUL within a line.
  return (line:gsub('\n', '\0'))
end

--- Color each line by its entry type. Extmarks belong to the buffer, so every
--- window showing it agrees, and only visible lines cost anything to redraw.
--- @param entries navitron.Entry[]
--- @param contents string[] The rendered line for each entry.
local function highlight(entries, contents)
  vim.api.nvim_buf_clear_namespace(0, namespace, 0, -1)

  for index, entry in ipairs(entries) do
    vim.api.nvim_buf_set_extmark(0, namespace, index - 1, 0, {
      end_col = #contents[index],
      hl_group = highlights.for_entry(entry),
    })
  end
end

--- Refresh the current directory and draw it on the buffer.
function M.render()
  local entries = require('navitron.search')(vim.b.navitron.path)
  require('navitron.listing').set(entries)

  local contents = vim.tbl_map(describe, entries)
  set_contents(contents)

  highlights.define()
  highlight(entries, contents)
end

return M
