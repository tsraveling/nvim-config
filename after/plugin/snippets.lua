-- Snippets live in ~/process/snippets as VSCode-format JSON, one file per
-- language. Appending ~/process to runtimepath lets gen_loader.from_lang()
-- find them via its `snippets/**/<lang>.json` pattern with no extra config.
vim.opt.runtimepath:append(vim.fn.expand('~/process'))

local snippets = require('mini.snippets')
local gen_loader = snippets.gen_loader

-- from_lang() keys off the tree-sitter language at the cursor, not 'filetype'.
-- Those differ for the JSX family (typescriptreact -> tsx), while scissors
-- names files by filetype, so map the mismatches back by hand.
local lang_patterns = {
  tsx = { '**/typescriptreact.json' },
  jsx = { '**/javascriptreact.json' },
}

snippets.setup({
  snippets = {
    gen_loader.from_file('~/process/snippets/global.json'),
    gen_loader.from_lang({ lang_patterns = lang_patterns }),
  },
})

-- Mappings are left at mini defaults on purpose:
--   i_<C-j> expand prefix, i_<C-l> jump next, i_<C-h> jump prev, i_<C-c> stop
-- <C-h> shadows backspace and <C-c> shadows insert-escape while a session runs.

vim.keymap.set('n', '<leader>kt', function()
  snippets.expand({ match = false })
end, { desc = 'Insert snippet at cursor' })

-- mini.snippets maps jump/stop in Insert mode only, and auto-stops a session
-- only while the final tabstop is current. Leaving Insert mode from any other
-- tabstop therefore strands a live session that no key can end, leaving the
-- tabstop markers on screen. Mirror the stop key into Normal mode for the
-- duration of a session, so Esc-then-<C-c> always gets out.
local STOP_KEY = '<C-c>'
local saved_stop_map = nil

local function stop_key_on()
  if saved_stop_map ~= nil then return end
  saved_stop_map = vim.fn.maparg(STOP_KEY, 'n', false, true)
  vim.keymap.set('n', STOP_KEY, function()
    snippets.session.stop()
  end, { desc = 'Stop active snippet session' })
end

local function stop_key_off()
  if saved_stop_map == nil then return end
  pcall(vim.keymap.del, 'n', STOP_KEY)
  if not vim.tbl_isempty(saved_stop_map) then
    pcall(vim.fn.mapset, saved_stop_map)
  end
  saved_stop_map = nil
end

local session_group = vim.api.nvim_create_augroup('tsr_snippet_session', { clear = true })

vim.api.nvim_create_autocmd('User', {
  group = session_group,
  pattern = { 'MiniSnippetsSessionStart', 'MiniSnippetsSessionResume' },
  callback = stop_key_on,
})

vim.api.nvim_create_autocmd('User', {
  group = session_group,
  pattern = { 'MiniSnippetsSessionStop', 'MiniSnippetsSessionSuspend' },
  callback = function()
    -- fires *before* the session is removed, and nested sessions may remain,
    -- so only give the key back once nothing is active
    vim.schedule(function()
      if snippets.session.get() == nil then stop_key_off() end
    end)
  end,
})
