describe('navitron', function()
  local spy = require('luassert.spy')
  local navitron = require('navitron')
  local render = require('navitron.render')
  local dir, render_spy

  before_each(function()
    dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. '/sub', 'p')

    navitron.setup()
    vim.cmd.source('plugin/navitron.lua')

    render_spy = spy.on(render, 'render')
  end)

  after_each(function()
    render_spy:revert()
    vim.cmd('silent! %bwipeout!')
    vim.fn.delete(dir, 'rf')
  end)

  it('renders once when opening a directory', function()
    navitron.open(dir)
    assert.spy(render_spy).was.called(1)
    assert.equal('navitron', vim.bo.filetype)

    navitron.open(dir .. '/sub')
    assert.spy(render_spy).was.called(2)
  end)

  it('renders once when editing a directory', function()
    vim.cmd.edit(dir)

    assert.spy(render_spy).was.called(1)
    assert.equal('sub/', vim.fn.getline(1))
  end)

  it('focuses the directory you came from', function()
    vim.fn.mkdir(dir .. '/another')
    navitron.open(dir .. '/sub')
    require('navitron.actions').open_parent()

    assert.equal(dir, vim.b.navitron.path)
    assert.equal('sub/', vim.fn.getline('.'))
  end)

  it('stays put when going up from the root', function()
    navitron.open('/')
    require('navitron.actions').open_parent()

    assert.equal('/', vim.b.navitron.path)
  end)

  it('recovers after failing to open a directory', function()
    vim.o.hidden = false
    vim.cmd.enew()
    vim.fn.setline(1, 'unsaved')
    assert.has_error(function()
      navitron.open(dir)
    end)

    vim.bo.modified = false
    vim.o.hidden = true
    navitron.open(dir)

    assert.equal('sub/', vim.fn.getline(1))
  end)

  it('disables the builtin directory browser', function()
    assert.is_true(vim.g.loaded_nvim_dir_plugin)
  end)

  it('refreshes when neovim regains focus', function()
    navitron.open(dir)
    vim.fn.writefile({}, dir .. '/new.txt')
    vim.api.nvim_exec_autocmds('FocusGained', {})

    assert.equal('new.txt', vim.fn.getline(2))
  end)

  it('uses the listing as the working directory', function()
    local cwd = vim.fn.getcwd()
    navitron.open(dir)
    assert.equal(vim.uv.fs_realpath(dir), vim.uv.fs_realpath(vim.fn.getcwd()))

    vim.cmd.enew()
    assert.equal(cwd, vim.fn.getcwd())
  end)

  it('resolves relative paths', function()
    navitron.open('lua')

    assert.equal(vim.fn.getcwd(-1, -1) .. '/lua', vim.b.navitron.path)
    assert.equal('navitron/', vim.fn.getline(1))
  end)
end)
