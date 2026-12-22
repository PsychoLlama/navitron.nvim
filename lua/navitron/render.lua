local highlights = require('navitron.highlights')

local M = {}

local namespace = vim.api.nvim_create_namespace('navitron')

--- Replace the current buffer's contents.
--- @param contents string[]
local function set_contents(contents)
  local setlocal = require('navitron.utils').setlocal

  setlocal('modifiable', true)
  setlocal('readonly', false)

  vim.fn.setline(1, contents)
  if vim.fn.line('$') > #contents then
    vim.cmd('silent ' .. #contents + 1 .. ',$ delete')
  end

  setlocal('modifiable', false)
  setlocal('readonly', true)
end

--- Format an entry for human eyes.
--- @param entry navitron.Entry
--- @return string
local function describe(entry)
  if entry.type == 'link' then
    return entry.pretty_name .. ' -> ' .. entry.target
  end

  return entry.pretty_name
end

--- Color each line by its entry type. Extmarks belong to the buffer, so every
--- window showing it agrees, and only visible lines cost anything to redraw.
--- @param entries navitron.Entry[]
--- @param contents string[] The rendered line for each entry.
local function highlight(entries, contents)
  vim.api.nvim_buf_clear_namespace(0, namespace, 0, -1)

  for index, entry in ipairs(entries) do
    local group = highlights.for_entry(entry)

    if group then
      vim.api.nvim_buf_set_extmark(0, namespace, index - 1, 0, {
        end_col = #contents[index],
        hl_group = group,
      })
    end
  end
end

--- Refresh the current directory and draw it on the buffer.
function M.render()
  local state = vim.b.navitron
  state.directory = require('navitron.search')(state.path)
  vim.b.navitron = state

  local contents = vim.tbl_map(describe, state.directory)
  set_contents(contents)

  highlights.define()
  highlight(state.directory, contents)
end

return M
