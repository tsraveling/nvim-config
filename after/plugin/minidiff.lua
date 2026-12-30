local diff = require('mini.diff')

-- Runs git in `dir`, nil on failure.
local function git(dir, cmd)
  local out = vim.fn.systemlist(vim.list_extend({ 'git', '-C', dir }, cmd))
  if vim.v.shell_error ~= 0 then return nil end
  return out
end

-- Merge base of HEAD with main, then master.
local function trunk_rev(dir)
  for _, name in ipairs({ 'main', 'master' }) do
    local out = git(dir, { 'merge-base', name, 'HEAD' })
    if out and out[1] then return out[1] end
  end
  return nil
end

-- Source that reads reference text from a revision. `resolve` maps a directory
-- to a rev, or nil to skip the buffer. Hunks cannot be staged from these.
local function rev_source(name, resolve)
  return {
    name = name,
    attach = function(buf_id)
      local path = vim.api.nvim_buf_get_name(buf_id)
      if path == '' or vim.fn.filereadable(path) == 0 then return false end
      local dir = vim.fn.fnamemodify(path, ':h')
      local rev = resolve(dir)
      if not rev then return false end
      -- Untracked at this rev: empty reference, so every line reads as added.
      local text = git(dir, { 'show', rev .. ':./' .. vim.fn.fnamemodify(path, ':t') })
      diff.set_ref_text(buf_id, text or '')
    end,
  }
end

local sources = {
  { label = 'index — unstaged only', src = diff.gen_source.git() },
  { label = 'HEAD — all uncommitted', src = rev_source('head', function() return 'HEAD' end) },
  { label = 'branch base — all branch work', src = rev_source('trunk', trunk_rev) },
}
local current = 1

diff.setup({
  source = sources[current].src,
  view = { style = 'sign', signs = { add = '┃', change = '┃', delete = '▁' } },
})

-- Re-reads reference text in every enabled buffer.
local function reattach()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if diff.get_buf_data(buf) ~= nil then
      diff.disable(buf)
      pcall(diff.enable, buf)
    end
  end
end

local function set_source(i)
  current = i
  diff.config.source = sources[i].src
  reattach()
  vim.notify('Diff source: ' .. sources[i].label)
end

vim.keymap.set('n', '<leader>gs', function()
  set_source(current % #sources + 1)
end, { desc = 'Cycle diff source' })

vim.keymap.set('n', '<leader>gS', function()
  set_source(current)
end, { desc = 'Refresh diff reference' })

vim.keymap.set('n', '<leader>go', function()
  diff.toggle_overlay()
end, { desc = 'Toggle diff overlay' })
