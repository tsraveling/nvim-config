-- Section markers: `SECTION: Title` in a comment, any filetype.
-- <leader>cJ opens a float listing them in file order, cursor on the one the
-- main buffer is currently inside.

-- @region adv:sections

local ICON = '▶'
local MIN_WIDTH = 30
local MAX_WIDTH = 60

local function set_hl()
  vim.api.nvim_set_hl(0, 'SectionListTitle', { fg = '#e0def4' })
  vim.api.nvim_set_hl(0, 'SectionListCurrent', { fg = '#f6c177', bold = true })
  vim.api.nvim_set_hl(0, 'SectionListIcon', { fg = '#cba6f7' })
end
set_hl()

vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('SectionList', { clear = true }),
  callback = set_hl,
})

-- Only a comment lead may precede the marker, so prose that merely mentions it
-- is not picked up. `-- SECTION: Foo` and `// SECTION: Foo` both yield "Foo".
local function collect(bufnr)
  local sections = {}
  for lnum, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)) do
    local lead, title = line:match('^(.-)SECTION:%s*(.-)%s*$')
    if title and lead:match('^[%s%p]*$') then
      title = vim.trim((title:gsub('%s*%-%->$', ''):gsub('%s*%*/$', '')))
      table.insert(sections, {
        lnum = lnum,
        title = #title > 0 and title or '(untitled)',
      })
    end
  end
  return sections
end

-- Last section at or above the cursor; 1 when the cursor sits above them all.
local function current_index(sections, cursor_line)
  local idx = 1
  for i, s in ipairs(sections) do
    if s.lnum <= cursor_line then idx = i else break end
  end
  return idx
end

local function render(sections)
  local lines, widest = {}, 0
  for _, s in ipairs(sections) do
    local left = string.format('%s %s', ICON, s.title)
    local right = tostring(s.lnum)
    lines[#lines + 1] = { left = left, right = right }
    widest = math.max(widest, vim.fn.strdisplaywidth(left) + #right + 2)
  end

  local width = math.max(MIN_WIDTH, math.min(MAX_WIDTH, widest))
  local text = {}
  for _, row in ipairs(lines) do
    local left = row.left
    -- truncate long titles so the line number stays visible
    local room = width - #row.right - 1
    if vim.fn.strdisplaywidth(left) > room then
      left = vim.fn.strcharpart(left, 0, room - 1) .. '…'
    end
    local pad = width - vim.fn.strdisplaywidth(left) - #row.right
    text[#text + 1] = left .. string.rep(' ', math.max(pad, 1)) .. row.right
  end

  return text, width
end

local function browse_sections()
  local src_win = vim.api.nvim_get_current_win()
  local src_buf = vim.api.nvim_get_current_buf()
  local sections = collect(src_buf)

  if #sections == 0 then
    vim.notify('No sections in this file', vim.log.levels.INFO)
    return
  end

  local text, width = render(sections)
  local height = math.min(#sections, math.max(1, vim.o.lines - 6))

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, text)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = 'wipe'

  local cursor_line = vim.api.nvim_win_get_cursor(src_win)[1]
  local idx = current_index(sections, cursor_line)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = 'minimal',
    border = 'rounded',
    title = ' Sections ',
    title_pos = 'center',
  })

  vim.wo[win].cursorline = true
  vim.wo[win].winblend = 10

  local ns = vim.api.nvim_create_namespace('SectionList')
  local function hl(row, col, end_col, group)
    vim.api.nvim_buf_set_extmark(buf, ns, row, col, { end_col = end_col, hl_group = group })
  end

  for i, s in ipairs(sections) do
    local row = i - 1
    local lnum_start = #text[i] - #tostring(s.lnum)
    hl(row, 0, #ICON, 'SectionListIcon')
    hl(row, #ICON, lnum_start, (i == idx) and 'SectionListCurrent' or 'SectionListTitle')
    hl(row, lnum_start, #text[i], 'Comment')
  end

  vim.api.nvim_win_set_cursor(win, { idx, 0 })

  local function close()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end

  local function jump()
    local pick = vim.api.nvim_win_get_cursor(win)[1]
    local target = sections[pick]
    close()
    if not target or not vim.api.nvim_win_is_valid(src_win) then return end
    vim.api.nvim_set_current_win(src_win)
    vim.cmd("normal! m'") -- jumplist, so <C-o> comes back
    vim.api.nvim_win_set_cursor(src_win, { target.lnum, 0 })
    vim.cmd('normal! zz')
  end

  local opts = { buffer = buf, nowait = true, silent = true }
  vim.keymap.set('n', 'q', close, vim.tbl_extend('force', opts, { desc = 'Close sections' }))
  vim.keymap.set('n', '<Esc>', close, vim.tbl_extend('force', opts, { desc = 'Close sections' }))
  vim.keymap.set('n', '<CR>', jump, vim.tbl_extend('force', opts, { desc = 'Go to section' }))
end

vim.api.nvim_create_user_command('BrowseSections', browse_sections, {})
vim.keymap.set('n', '<leader>cj', browse_sections, { desc = 'Browse sections in file' })
