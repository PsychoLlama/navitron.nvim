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

    return groups
  end

  it('writes only the visible text to the buffer', function()
    assert.are.same(
      { '.git/', 'sub/', '.env', 'file.txt', 'link -> file.txt' },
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
      ['link -> file.txt'] = 'navitronSymlinkEntry',
    }, get_highlights())
  end)

  it('replaces stale highlights when the directory changes', function()
    vim.fn.delete(dir .. '/sub', 'rf')
    vim.fn.delete(dir .. '/.git', 'rf')
    require('navitron.render').render()

    assert.are.same({
      ['.env'] = 'navitronHiddenEntry',
      ['file.txt'] = 'navitronFileEntry',
      ['link -> file.txt'] = 'navitronSymlinkEntry',
    }, get_highlights())
  end)
end)
