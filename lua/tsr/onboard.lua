local M = {}

local sections = {
  {
    title = 'flash',
    items = {
      's - jump',
      'S - treesitter select',
      'r - remote op (yr*iw)',
      'R - remote treesitter op',
      '<c-s> - jump tags while / searching',
    },
  },
  {
    title = 'surround',
    items = {
      'dst - delete surrounding tags',
      'ysiw" - surround inner word',
    },
  },
  {
    title = 'markdown',
    items = {
      '_ln - renumber ordered list',
      '_lR - renumber headings + TOC',
      '_li / i_<C-g> - insert labeled § link',
      '_lI - insert bare § link',
      '_lu - update § link',
      '_cd - go to § section',
      '_yl - yank [[File#Section]]',
      '_yc - yank code block',
      '_yC - yank code block to clipboard',
      '_mca / _mcs - word count all / section',
    },
  },
  {
    title = 'snippets',
    items = {
      '_kt - insert snippet at cursor',
      '_kT - new snippet (n/visual)',
      '_ke - edit snippet',
      'i:<C-j> - expand prefix',
      'i:<C-l> / i:<C-h> - jump next / prev',
      '<C-c> - stop session (insert or normal)',
    },
  },
  {
    title = 'knowledge',
    items = {
      '_kb - find kb note',
      '_ks - grep kb notes',
      '_kB - new kb note',
      '_kc - cheatsheet (filetype)',
      '_kC - cheatsheet picker',
      '_km - devdocs (filetype)',
      '_kM - devdocs (all)',
      'q - close docs / kb float',
    },
  },
  {
    title = 'quickfix',
    items = {
      '_gqd - uncommitted hunks to qflist',
      'C-. - next qflist entry',
      'C-, - prev qflist entry',
    },
  },
  {
    title = 'telescope',
    items = {
      'C-q - send results to quickfix',
      'M-q - send tab-selected to quickfix',
    },
  },
}

local GUTTER = 4
local MAX_COLS = 3

local function fits(sizes, ncols, limit)
  local used, filled = 1, 0
  for _, size in ipairs(sizes) do
    if size > limit then return false end
    if filled + size > limit then
      used, filled = used + 1, size
      if used > ncols then return false end
    else
      filled = filled + size
    end
  end
  return true
end

-- Height of the tallest column under the best contiguous split. Greedy filling
-- alone strands the remainder in the last column.
local function shortest_column(sizes, ncols)
  local lo, hi = 0, 0
  for _, size in ipairs(sizes) do
    lo = math.max(lo, size)
    hi = hi + size
  end
  while lo < hi do
    local mid = math.floor((lo + hi) / 2)
    if fits(sizes, ncols, mid) then hi = mid else lo = mid + 1 end
  end
  return lo
end

local function make_header(title, width)
  local lead = '── ' .. title .. ' '
  local pad = math.max(0, width - vim.fn.strdisplaywidth(lead))
  return lead .. string.rep('─', pad)
end

-- Packs sections into columns, returning rendered lines plus the byte ranges of
-- every header. A row holds headers from several columns at different offsets,
-- so highlighting has to be per-range, not per-line.
local function render()
  local width = 0
  for _, section in ipairs(sections) do
    width = math.max(width, vim.fn.strdisplaywidth(section.title) + 4)
    for _, item in ipairs(section.items) do
      width = math.max(width, vim.fn.strdisplaywidth(item))
    end
  end

  local ncols = math.floor((vim.o.columns - GUTTER) / (width + GUTTER))
  ncols = math.max(1, math.min(MAX_COLS, ncols))

  local blocks, sizes = {}, {}
  for _, section in ipairs(sections) do
    local block = { { text = make_header(section.title, width), header = true } }
    for _, item in ipairs(section.items) do
      block[#block + 1] = { text = item }
    end
    blocks[#blocks + 1] = block
    sizes[#sizes + 1] = #block + 1
  end

  local limit = shortest_column(sizes, ncols)

  local cols, current, filled = {}, {}, 0
  for i, block in ipairs(blocks) do
    if filled > 0 and filled + sizes[i] > limit then
      cols[#cols + 1] = current
      current, filled = {}, 0
    end
    if filled > 0 then
      current[#current + 1] = { text = '' }
    end
    for _, cell in ipairs(block) do
      current[#current + 1] = cell
    end
    filled = filled + sizes[i]
  end
  cols[#cols + 1] = current

  local height = 0
  for _, col in ipairs(cols) do
    height = math.max(height, #col)
  end

  local lines, marks = {}, {}
  for row = 1, height do
    local parts, bytes = {}, 0

    for ci, col in ipairs(cols) do
      local cell = col[row]
      local text = cell and cell.text or ''

      if ci > 1 then
        parts[#parts + 1] = string.rep(' ', GUTTER)
        bytes = bytes + GUTTER
      end

      if cell and cell.header then
        marks[#marks + 1] = { row - 1, bytes, bytes + #text }
      end

      parts[#parts + 1] = text
      bytes = bytes + #text

      if ci < #cols then
        local pad = math.max(0, width - vim.fn.strdisplaywidth(text))
        parts[#parts + 1] = string.rep(' ', pad)
        bytes = bytes + pad
      end
    end

    lines[row] = (table.concat(parts):gsub('%s+$', ''))
  end

  return lines, marks
end

function M.show()
  local lines, marks = render()

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"

  local ns = vim.api.nvim_create_namespace('tsr_onboard')
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, mark[1], mark[2], {
      end_col = mark[3],
      hl_group = 'Title',
    })
  end

  local max_line = 0
  for _, line in ipairs(lines) do
    max_line = math.max(max_line, vim.fn.strdisplaywidth(line))
  end

  local ui_w = vim.o.columns
  local ui_h = vim.o.lines
  local width = math.max(10, math.min(max_line + 2, ui_w - 4))
  local height = math.min(#lines, ui_h - 4)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((ui_h - height) / 2),
    col = math.floor((ui_w - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " onboard ",
    title_pos = "center",
  })

  vim.wo[win].wrap = false

  local function close()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end

  vim.keymap.set("n", "q", close, { buffer = buf, nowait = true, silent = true })
  vim.keymap.set("n", "<esc>", close, { buffer = buf, nowait = true, silent = true })
end

vim.keymap.set("n", "<leader>?", M.show, { desc = "Onboard help modal" })

return M
