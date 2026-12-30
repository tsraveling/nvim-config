vim.g.mapleader = " "
vim.keymap.set("n", "<leader>pv", vim.cmd.Ex)

-- Switch between recent buffers
vim.keymap.set("n", "<leader><Tab>", ":b#<CR>")

--I can move lines up and down
vim.keymap.set("v", "J", ":m '>+1<CR>gv")
vim.keymap.set("v", "K", ":m '<-2<CR>gv") -- Move up and reselect

--i can scroll w/ ctrl + u/d
vim.keymap.set("n", "<c-u>", "<c-u>zz")
vim.keymap.set("n", "<c-d>", "<c-d>zz")

--keep search terms in middle
vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "n", "nzzzv")

-- shoutout
vim.keymap.set("n", "<leader>so", "<cmd>so<cr>", { desc = "shout out" })

-- clear search
vim.keymap.set("n", "<leader>sc", "<cmd>noh<cr>", { desc = "clear search" })

-- close other panes
vim.keymap.set("n", "<leader><esc>", "<cmd>on<cr>")

-- save shortcut
vim.keymap.set("n", "<leader>w", "<cmd>w<cr>")

-- SECTION: Writing Tools

vim.keymap.set('n', '<leader>th', function()
  vim.ui.input({ prompt = 'Thesaurus >' }, function(word)
    if word and #word > 0 then
      require('telescope').extensions.thesaurus.query({ word = word })
    end
  end)
end)
vim.keymap.set('n', '<leader>tH', '<cmd>Telescope thesaurus lookup<CR>')

-- SECTION: Todos
local function quick_search(term)
  require('telescope.builtin').live_grep({
    search_dirs = { vim.fn.expand('%:p') },
    default_text = term,
    layout_config = {
      width = 120,
      height = 20,
    },
    path_display = { "hidden" },
  })
end

vim.keymap.set("n", "<leader>tQ", "<cmd>TodoQuickFix<cr>")
vim.keymap.set("n", "<leader>ta", "<cmd>TodoTelescope<cr>")
vim.keymap.set("n", "<leader>tf", "<cmd>TodoTelescope keywords=FIXME<cr>")
vim.keymap.set("n", "<leader>tt", "<cmd>TodoTelescope keywords=TODO<cr>")
vim.keymap.set("n", "<leader>ts", "<cmd>TodoTelescope keywords=STUB<cr>")
vim.keymap.set("n", "<leader>tc", "<cmd>TodoTelescope keywords=CLEANUP<cr>")

-- Taskell TODO
vim.keymap.set("n", "<leader>tk", "<cmd>Taskell ~/notes/_sync/taskell/Main.md<cr>")
vim.keymap.set("n", "<leader>tl", "<cmd>Taskell " .. vim.fn.getcwd() .. "/KANBAN.md<cr>")


vim.keymap.set("n", "<leader>cJ", function()
  quick_search("section: ")
end)

-- fuzzy finder
vim.keymap.set("n", "<leader>f", function()
  require('telescope.builtin').current_buffer_fuzzy_find({
    layout_config = {
      width = 0.9,
      height = 0.8,
    },
  })
end)

--_y to copy to clipboard
vim.keymap.set("n", "<leader>y", "\"+y")
vim.keymap.set("v", "<leader>y", "\"+y")

--_pp to paste from clipboard
vim.keymap.set("n", "<leader>pp", "\"+p")
vim.keymap.set("v", "<leader>pp", "\"+p")

--_x to chmod+x a script from right in here
--vim.keymap.set("n", "<leader>x", "<cmd>!chmod +x %<cr>", { silent = true })

vim.keymap.set("n", "<leader>lw", function()
  vim.cmd([[
      set wrap
      set linebreak
  ]])
end)

-- typewriter mode
vim.keymap.set('n', '<leader>tW', function()
  vim.o.scrolloff = 9999 - vim.o.scrolloff
end, { noremap = true, silent = true })

-- SECTION: External apps

vim.keymap.set('n', '<leader>of', function()
  if vim.fn.has('mac') == 1 then
    local current_dir = vim.fn.expand('%:p:h') -- Get directory of current buffer
    vim.fn.system(string.format('open "%s"', current_dir))
  else
    vim.notify("This command only works on macOS", vim.log.levels.ERROR)
  end
end, { desc = "Open current file location in Finder" })

-- SECTION: Building and running

-- Generate build folder and run cmake in it
vim.keymap.set('n', '<leader>bg', function()
  vim.cmd('split')
  vim.cmd('resize 15')
  vim.cmd('terminal')
  vim.cmd([[
        call feedkeys("mkdir -p ./build\r", 't')
        call feedkeys("cd build\r", 't')
        call feedkeys("cmake ..\r", 't')
    ]])
  vim.cmd('startinsert')
end, { noremap = true, desc = "Open terminal, setup build dir & run cmake" })


-- Run the build (compile.sh or cmake fallback)
require('tsr.adv._bb')

-- Run the software in various environments (<leader>br / <leader>bR)
require('tsr.adv._br')

-- Handle qflist stuff
require('tsr.adv._qf')

-- Writing helpers (word counts)
require('tsr.adv.writing')

-- Region tags: highlight `@region domain:subject` + BrowseRegions (<leader>jj)
require('tsr.adv.domains')

-- Section markers: :BrowseSections float for `SECTION:` comments (<leader>cJ)
require('tsr.adv.sections')

-- :GodotB — repoint Godot LSP/DAP to alternate ports (matches gd_b in .zshrc)
require('tsr.adv.godot_b')

-- :MdRenumberList, :MdRenumberHeadings, § links (<leader>ln/lR/li/lI/lu, i_<C-g>, <leader>cd)
local mdtools = require('tsr.adv.mdtools')

-- Switch between header and source files in c++ (only works with .h and .cpp)
vim.keymap.set('n', '<leader>cf', function()
  local current_file = vim.fn.expand('%')
  local alternate_file

  if current_file:match('%.cpp$') then
    alternate_file = current_file:gsub('%.cpp$', '.h')
  elseif current_file:match('%.h$') then
    alternate_file = current_file:gsub('%.h$', '.cpp')
  else
    print('Not a .cpp or .h file')
    return
  end

  if vim.fn.filereadable(alternate_file) == 1 then
    vim.cmd('edit ' .. alternate_file)
  else
    print('Alternate file not found: ' .. alternate_file)
  end
end, { desc = "Switch source - header file" })

-- Quickly jump between methods
vim.keymap.set('n', '<leader>cm', function()
  require('telescope.builtin').lsp_document_symbols({
    symbols = { 'method', 'function', 'constructor', 'destructor' }
  })
end, { desc = 'List methods in current file' })

-- Insert filename without extension at cursor
vim.keymap.set("i", "<D-/>", function()
  return vim.fn.expand('%:t:r')
end, { expr = true, desc = "Insert filename without extension" })

-- Markdown formatting hotkeys
vim.keymap.set("i", "<D-b>", "**")

-- Wrap selection in markdown bold with Cmd+b (visual and visual-line)
vim.keymap.set("v", "<D-b>", function()
  -- Exit visual mode to set '< and '> marks
  vim.cmd('normal! ' .. vim.api.nvim_replace_termcodes('<Esc>', true, false, true))

  local start_row, start_col = unpack(vim.api.nvim_buf_get_mark(0, '<'))
  local end_row, end_col = unpack(vim.api.nvim_buf_get_mark(0, '>'))
  local mode = vim.fn.visualmode()

  if mode == 'V' then
    -- Line-wise: bold at start of first line, end of last line
    local first_line = vim.api.nvim_buf_get_lines(0, start_row - 1, start_row, false)[1]
    if start_row == end_row then
      vim.api.nvim_buf_set_lines(0, start_row - 1, start_row, false, { '**' .. first_line .. '**' })
    else
      local last_line = vim.api.nvim_buf_get_lines(0, end_row - 1, end_row, false)[1]
      vim.api.nvim_buf_set_lines(0, end_row - 1, end_row, false, { last_line .. '**' })
      vim.api.nvim_buf_set_lines(0, start_row - 1, start_row, false, { '**' .. first_line })
    end
  else
    -- Character-wise: bold around the exact selection
    local end_line = vim.api.nvim_buf_get_lines(0, end_row - 1, end_row, false)[1]
    local insert_at = math.min(end_col + 1, #end_line)
    vim.api.nvim_buf_set_text(0, end_row - 1, insert_at, end_row - 1, insert_at, { '**' })
    vim.api.nvim_buf_set_text(0, start_row - 1, start_col, start_row - 1, start_col, { '**' })
  end
end, { desc = 'Wrap selection in markdown bold' })

-- SECTION: Split navigation
local function close_zen_if_active()
  local ok, Snacks = pcall(require, 'snacks')
  if ok and Snacks.zen and Snacks.zen.win and Snacks.zen.win:valid() then
    Snacks.zen.win:close()
    Snacks.zen.win = nil
  end
end

vim.keymap.set('n', '<leader>/v', function()
  close_zen_if_active()
  vim.cmd('vsplit')
end, { desc = 'Open vertical split' })
vim.keymap.set('n', '<leader>/h', function()
  close_zen_if_active()
  vim.cmd('split')
end, { desc = 'Open horizontal split' })

vim.keymap.set('n', '<leader>/x', function()
  vim.api.nvim_set_hl(0, 'NormalNC', { bg = 'NONE', ctermbg = 'NONE' })
end, { desc = 'Set all panes transparent' })

vim.keymap.set('n', '<leader>/n', function()
  vim.api.nvim_set_hl(0, 'NormalNC', { bg = '#1e1e2e' })
end, { desc = 'Set all panes normal' })

vim.keymap.set('n', '<Tab>', '<C-w>w', { desc = 'Next split' })
vim.keymap.set('n', '<S-Tab>', '<C-w>W', { desc = 'Previous split' })

-- Restore Ctrl-i functionality (jump forward in jump list)
vim.keymap.set('n', '<C-i>', '<C-i>', { noremap = true })

-- Turn off weird esc key nav
vim.keymap.set('n', '<Esc>', '<Nop>', { desc = 'Disable escape' })

-- Copy current file path (relative to project root)
local function yank_relpath(with_line)
  local filepath = vim.fn.expand('%:.')
  if filepath == '' then
    vim.notify('No file in current buffer', vim.log.levels.WARN)
    return
  end
  if with_line then
    filepath = filepath .. ':' .. vim.api.nvim_win_get_cursor(0)[1]
  end
  vim.fn.setreg('+', filepath)
  vim.notify('Copied to clipboard: ' .. filepath, vim.log.levels.INFO)
end

vim.keymap.set('n', '<leader>yf', function() yank_relpath(false) end, { desc = "Copy file path to clipboard" })
vim.keymap.set('n', '<leader>yF', function() yank_relpath(true) end, { desc = "Copy file path + line to clipboard" })
vim.keymap.set('n', '<leader>yl', mdtools.yank_section_link, { desc = "Copy obsidian link to section" })
vim.keymap.set('n', '<leader>yc', function() mdtools.yank_code_block('"') end,
  { desc = "Yank code block under cursor" })
vim.keymap.set('n', '<leader>yC', function() mdtools.yank_code_block('+') end,
  { desc = "Yank code block under cursor to clipboard" })

-- Copy current file path (absolute)
vim.keymap.set('n', '<leader>yp', function()
  local filepath = vim.fn.expand('%:p')
  if filepath == '' then
    vim.notify('No file in current buffer', vim.log.levels.WARN)
    return
  end
  vim.fn.setreg('+', filepath)
  vim.notify('Copied to clipboard: ' .. filepath, vim.log.levels.INFO)
end, { desc = "Copy absolute file path to clipboard" })

-- SECTION: Transparency

local bg_transparent = true

local function toggle_background()
  if bg_transparent then
    vim.cmd("highlight Normal guibg=#1e1e2e") -- Adjust color to match your theme
    vim.cmd("highlight NonText guibg=#1e1e2e")
    vim.cmd("highlight NormalNC guibg=#1e1e2e")
    vim.cmd("highlight SignColumn guibg=#1e1e2e")
    vim.cmd("highlight EndOfBuffer guibg=#1e1e2e")
    bg_transparent = false
    print("Background: Opaque")
  else
    vim.cmd("highlight Normal guibg=NONE")
    vim.cmd("highlight NonText guibg=NONE")
    vim.cmd("highlight NormalNC guibg=NONE")
    vim.cmd("highlight SignColumn guibg=NONE")
    vim.cmd("highlight EndOfBuffer guibg=NONE")
    bg_transparent = true
    print("Background: Transparent")
  end
end

-- Map Ctrl+' in all modes
vim.keymap.set({ 'n', 'i', 'v', 'x', 't' }, '<C-\'>', toggle_background, { desc = 'Toggle background transparency' })

-- Folding
vim.keymap.set("n", "<leader>z{", 'zfi{', { desc = "Fold in brackets" })

-- SECTION: DEBUG NAV

vim.opt.grepprg = 'rg --vimgrep --smart-case --follow'
vim.opt.grepformat = '%f:%l:%c:%m'
