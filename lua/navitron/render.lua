local highlights = require('navitron.highlights')
local listing = require('navitron.listing')

local M = {}

local namespace = vim.api.nvim_create_namespace('navitron')

--- Replace the buffer's contents.
--- @param buffer integer
--- @param contents string[]
local function set_contents(buffer, contents)
  vim.bo[buffer].modifiable = true
  vim.bo[buffer].readonly = false

  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, contents)

  vim.bo[buffer].modifiable = false
  vim.bo[buffer].readonly = true
end

--- Format an entry for human eyes.
--- @param entry navitron.Entry
--- @return string
local function describe(entry)
  -- Filenames can contain newlines. Vim represents them as NUL within a line.
  return (entry.pretty_name:gsub('\n', '\0'))
end

--- Color each line by its entry type and show where links point. Extmarks
--- belong to the buffer, so every window showing it agrees, and only visible
--- lines cost anything to redraw.
--- @param buffer integer
--- @param entries navitron.Entry[]
--- @param contents string[] The rendered line for each entry.
local function decorate(buffer, entries, contents)
  vim.api.nvim_buf_clear_namespace(buffer, namespace, 0, -1)

  for index, entry in ipairs(entries) do
    local group = highlights.for_entry(entry)
    local length = #contents[index]

    vim.api.nvim_buf_set_extmark(buffer, namespace, index - 1, 0, {
      end_col = length,
      hl_group = group,
    })

    if entry.target then
      vim.api.nvim_buf_set_extmark(buffer, namespace, index - 1, length, {
        virt_text = { { ' -> ' .. entry.target, group } },
        virt_text_pos = 'inline',
      })
    end
  end
end

--- Capture what each window is looking at. Call the result after redrawing to
--- put every cursor back on its entry, even if it moved to another line. If the
--- entry is gone, the cursor stays on the same line.
--- @param buffer integer
--- @return fun()
local function preserve_views(buffer)
  local entries = listing.get(buffer)
  local views = {}

  for _, window in ipairs(vim.fn.win_findbuf(buffer)) do
    views[window] = vim.api.nvim_win_call(window, vim.fn.winsaveview)
  end

  return function()
    local lines = {}
    for line, entry in ipairs(listing.get(buffer)) do
      lines[entry.path] = line
    end

    for window, view in pairs(views) do
      local entry = entries[view.lnum]
      view.lnum = entry and lines[entry.path] or view.lnum

      vim.api.nvim_win_call(window, function()
        vim.fn.winrestview(view)
      end)
    end
  end
end

--- Read the directory again and draw it on the buffer.
--- @param buffer? integer Defaults to the current buffer.
function M.render(buffer)
  buffer = buffer or vim.api.nvim_get_current_buf()

  local entries = require('navitron.search')(vim.b[buffer].navitron.path)
  local contents = vim.tbl_map(describe, entries)
  local restore_views = preserve_views(buffer)

  listing.set(buffer, entries)
  set_contents(buffer, contents)

  highlights.define()
  decorate(buffer, entries, contents)
  restore_views()
end

--- Redraw every Navitron buffer on screen, in case files changed elsewhere.
function M.render_visible()
  local seen = {}

  for _, window in ipairs(vim.api.nvim_list_wins()) do
    local buffer = vim.api.nvim_win_get_buf(window)

    if not seen[buffer] and vim.b[buffer].navitron then
      seen[buffer] = true
      M.render(buffer)
    end
  end
end

return M
