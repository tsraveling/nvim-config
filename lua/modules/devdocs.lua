-- nvim-devdocs resolves a buffer's docsets with vim.startswith(slug, name), so a
-- Go buffer also matches godot-4.7. This resolves exact aliases instead, treating
-- `name` and `name-<version>` as the only valid matches.
local M = {}

-- filetypes whose name is not the doc name; values are exact aliases
local OVERRIDES = {
  gdscript = { 'godot-4.7' },
  gdshader = { 'godot-4.7' },
}

local function exact_installed(names, installed)
  local found = {}
  for _, name in ipairs(names) do
    local versioned = '^' .. vim.pesc(name) .. '%-%d'
    for _, alias in ipairs(installed) do
      if alias == name or alias:match(versioned) then
        found[#found + 1] = alias
      end
    end
  end
  return found
end

-- 'ignorecase' is global-only, so case-insensitive search inside doc buffers has
-- to be swapped in on entry and put back on the way out.
local saved = nil

local function search_on()
  if saved == nil then
    saved = { ignorecase = vim.o.ignorecase, smartcase = vim.o.smartcase }
  end
  vim.o.ignorecase = true
  vim.o.smartcase = false
end

local function search_off()
  if saved ~= nil then
    vim.o.ignorecase = saved.ignorecase
    vim.o.smartcase = saved.smartcase
    saved = nil
  end
end

function M.on_open(bufnr)
  local group = vim.api.nvim_create_augroup('tsr_devdocs_' .. bufnr, { clear = true })
  vim.api.nvim_create_autocmd({ 'BufEnter', 'WinEnter' }, {
    group = group, buffer = bufnr, callback = search_on,
  })
  vim.api.nvim_create_autocmd({ 'BufLeave', 'WinLeave', 'BufWipeout', 'BufDelete' }, {
    group = group, buffer = bufnr, callback = search_off,
  })

  vim.keymap.set('n', 'q', function()
    local win = vim.fn.bufwinid(bufnr)
    if win ~= -1 then vim.api.nvim_win_close(win, true) end
  end, { buffer = bufnr, nowait = true, desc = 'Close docs' })

  -- after_open runs with the buffer already current
  search_on()
end

-- nvim-devdocs feeds the doc buffer's own lines to the previewer but never
-- clears them, and nvim_open_term appends rather than replacing, so the raw
-- markdown is left sitting above the rendered output. This is the upstream
-- render_cmd with a clear added.
local function patch_render_cmd()
  local ops = require('nvim-devdocs.operations')
  if ops.__tsr_clears_buffer then return end
  ops.__tsr_clears_buffer = true

  ops.render_cmd = function(bufnr, is_picker)
    local cfg = require('nvim-devdocs.config')
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)

    vim.bo[bufnr].ft = cfg.options.previewer_cmd

    local was_modifiable = vim.bo[bufnr].modifiable
    vim.bo[bufnr].modifiable = true
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, {})
    vim.bo[bufnr].modifiable = was_modifiable

    local chan = vim.api.nvim_open_term(bufnr, {})
    local args = is_picker and cfg.options.picker_cmd_args or cfg.options.cmd_args

    require('plenary.job'):new({
      command = cfg.options.previewer_cmd,
      args = args,
      writer = lines,
      on_stdout = vim.schedule_wrap(function(_, data)
        if not data then return end
        for _, line in ipairs(vim.split(data, '\n', {})) do
          pcall(function() vim.api.nvim_chan_send(chan, line .. '\r\n') end)
        end
      end),
    }):start()
  end
end

-- glow renders to a fixed width, so float size and render width have to agree.
-- get_float_options() also mutates float_win with a row/col the first time it
-- runs, which would otherwise leave the float off-centre after a resize, so
-- both are recomputed here on every open.
local function sync_float()
  local cfg = require('nvim-devdocs.config')
  local width = math.floor(vim.o.columns * 0.8)
  local height = math.floor(vim.o.lines * 0.8)

  cfg.options.float_win.width = width
  cfg.options.float_win.height = height
  cfg.options.float_win.row = math.floor((vim.o.lines - height) / 2)
  cfg.options.float_win.col = math.floor((vim.o.columns - width) / 2)

  -- less the border and glow's own two-column margin
  cfg.options.cmd_args = { tostring(math.max(40, width - 4)) }

  if cfg.options.previewer_cmd then patch_render_cmd() end
end

function M.current(float)
  local list = require('nvim-devdocs.list')
  local pickers = require('nvim-devdocs.pickers')

  local ft = vim.bo.filetype
  if ft == '' then
    vim.notify('No filetype — no docs', vim.log.levels.WARN)
    return
  end

  local installed = list.get_installed_alias()
  local aliases = exact_installed(OVERRIDES[ft] or { ft }, installed)

  -- the plugin's own aliases cover things like sh -> bash, scss -> sass
  if #aliases == 0 then
    local names = require('nvim-devdocs.filetypes')[ft]
    if type(names) == 'string' then names = { names } end
    aliases = exact_installed(names or {}, installed)
  end

  if #aliases == 0 then
    vim.notify('No docs installed for filetype ' .. ft, vim.log.levels.WARN)
    return
  end

  local entries = list.get_doc_entries(aliases)
  if not entries or vim.tbl_isempty(entries) then
    vim.notify('No doc entries for ' .. table.concat(aliases, ', '), vim.log.levels.WARN)
    return
  end

  -- lets :DevdocsToggle reopen it
  if #aliases == 1 then
    pcall(function() require('nvim-devdocs.state').set('current_doc', aliases[1]) end)
  end

  sync_float()
  pickers.open_picker(entries, float)
end

-- DevdocsOpenFloat shows an empty picker when nothing is installed; say so instead
function M.all(float)
  local installed = require('nvim-devdocs.list').get_installed_alias()
  if #installed == 0 then
    vim.notify('No devdocs installed — run :DevdocsInstall', vim.log.levels.WARN)
    return
  end
  sync_float()
  vim.cmd(float and 'DevdocsOpenFloat' or 'DevdocsOpen')
end

return M
