describe('render', function()
  local navitron = require('navitron')
  local dir

  before_each(function()
    dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. '/sub', 'p')
    vim.fn.mkdir(dir .. '/.git')
    vim.fn.writefile({}, dir .. '/file.txt')
    vim.fn.writefile({}, dir .. '/.env')
    vim.uv.fs_symlink('file.txt', dir .. '/link')

    navitron.setup()
    navitron.open(dir)
  end)

  after_each(function()
    vim.cmd('silent! %bwipeout!')
    vim.fn.delete(dir, 'rf')
  end)

  --- Map each line's text to the highlight group covering it.
  local function get_highlights()
    local namespace = vim.api.nvim_create_namespace('navitron')
    local marks =
      vim.api.nvim_buf_get_extmarks(0, namespace, 0, -1, { details = true })

    local groups = {}
    for _, mark in ipairs(marks) do
      local _, row, col, details = unpack(mark)
      if not details.virt_text then
        local text = vim.api.nvim_buf_get_text(
          0,
          row,
          col,
          details.end_row,
          details.end_col,
          {}
        )[1]

        assert.is_nil(groups[text])
        groups[text] = details.hl_group
      end
    end

    return groups
  end

  it('writes only the visible text to the buffer', function()
    assert.are.same(
      { '.git/', 'sub/', '.env', 'file.txt', 'link' },
      vim.api.nvim_buf_get_lines(0, 0, -1, false)
    )
  end)

  it('draws filenames containing newlines on one line', function()
    vim.fn.delete(dir .. '/file.txt')
    vim.fn.writefile({}, dir .. '/new\nline')
    require('navitron.render').render()

    assert.equal('new\0line', vim.fn.getline(4):gsub('\n', '\0'))
    assert.equal(5, vim.fn.line('$'))
  end)

  it('leaves registers alone when the listing shrinks', function()
    vim.fn.setreg('"', 'precious')
    vim.fn.delete(dir .. '/file.txt')
    require('navitron.render').render()

    assert.equal('precious', vim.fn.getreg('"'))
  end)

  it('highlights whole lines by entry type', function()
    assert.are.same({
      ['.git/'] = 'navitronHiddenEntry',
      ['sub/'] = 'navitronDirectoryEntry',
      ['.env'] = 'navitronHiddenEntry',
      ['file.txt'] = 'navitronFileEntry',
      ['link'] = 'navitronSymlinkEntry',
    }, get_highlights())
  end)

  it('replaces stale highlights when the directory changes', function()
    vim.fn.delete(dir .. '/sub', 'rf')
    vim.fn.delete(dir .. '/.git', 'rf')
    require('navitron.render').render()

    assert.are.same({
      ['.env'] = 'navitronHiddenEntry',
      ['file.txt'] = 'navitronFileEntry',
      ['link'] = 'navitronSymlinkEntry',
    }, get_highlights())
  end)

  it('shows symlink targets as virtual text', function()
    local namespace = vim.api.nvim_create_namespace('navitron')
    local marks = vim.api.nvim_buf_get_extmarks(
      0,
      namespace,
      0,
      -1,
      { details = true, type = 'virt_text' }
    )

    assert.equal(1, #marks)
    assert.same({ 4, #'link' }, { marks[1][2], marks[1][3] })
    assert.same(
      { { ' -> file.txt', 'navitronSymlinkEntry' } },
      marks[1][4].virt_text
    )
  end)

  it('keeps each cursor on its entry when lines shift', function()
    local first = vim.api.nvim_get_current_win()
    vim.fn.cursor(4, 3)
    vim.cmd.split()
    vim.fn.cursor(2, 1)

    vim.fn.mkdir(dir .. '/a-dir')
    require('navitron.render').render()

    assert.equal('sub/', vim.fn.getline('.'))
    assert.same({ 5, 2 }, vim.api.nvim_win_get_cursor(first))
  end)

  it('stays on the same line when the entry is gone', function()
    vim.fn.cursor(3, 1)
    vim.fn.delete(dir .. '/.env')
    require('navitron.render').render()

    assert.equal('file.txt', vim.fn.getline('.'))
  end)

  it('redraws visible listings from another window', function()
    local buffer = vim.api.nvim_get_current_buf()
    vim.cmd.new()
    vim.fn.writefile({}, dir .. '/z.txt')
    require('navitron.render').render_visible()

    assert.equal('z.txt', vim.fn.getbufline(buffer, 5)[1])
  end)
end)
