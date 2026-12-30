-- mdtools: markdown editing helpers

-- matches "  12. text" / "  12) text"; returns indent, number, delimiter
local function parse_item(line)
  return line:match("^(%s*)(%d+)([.)])%s")
end

-- renumber ordered list under cursor 1..n (same indent level; deeper lines skipped)
local function renumber_list()
  local bufnr = vim.api.nvim_get_current_buf()
  local cur = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)

  local indent = parse_item(lines[cur])
  if not indent then
    vim.notify("Not over ordered list.", vim.log.levels.ERROR)
    return
  end

  -- line belongs to list if it's an item at this indent, or a deeper continuation
  local function in_list(line)
    if line:match("^%s*$") then return false end
    local ind = parse_item(line)
    if ind then return #ind == #indent end
    local lead = line:match("^(%s*)")
    return #lead > #indent
  end

  local first, last = cur, cur
  while first > 1 and in_list(lines[first - 1]) do first = first - 1 end
  while last < #lines and in_list(lines[last + 1]) do last = last + 1 end

  local n = 0
  for i = first, last do
    local ind, num, delim = parse_item(lines[i])
    if ind and #ind == #indent then
      n = n + 1
      lines[i] = lines[i]:gsub("^(%s*)%d+([.)])", "%1" .. n .. "%2", 1)
    end
  end

  vim.api.nvim_buf_set_lines(bufnr, first - 1, last, false, vim.list_slice(lines, first, last))
end

vim.api.nvim_create_user_command("MdRenumberList", renumber_list, { desc = "Renumber ordered list under cursor" })

-- SECTION: numbered headings, § links, TOC

-- [§2.5](#slug) and [§2.5 Any Label](#slug); captures number, label tail, slug
local REF = "%[§([%d%.]+)([^%]]*)%]%(#([^%)]*)%)"
local NONUM = "<!%-%-%s*nonum%s*%-%->"
local NOTOC = "<!%-%-%s*notoc%s*%-%->"
local TOC_OPEN = "^%s*<!%-%-%s*toc(.-)%-%->%s*$"
local TOC_CLOSE = "^%s*<!%-%-%s*/toc%s*%-%->%s*$"
local TOC_DEPTH = 2

-- returns { level, nonum, num (or nil), title, text } for an ATX heading line
local function parse_heading(line)
  local hashes, raw = line:match("^(#+)%s+(.-)%s*$")
  if not hashes or #hashes > 6 then return nil end
  local h = { level = #hashes, nonum = raw:find(NONUM) ~= nil }
  local clean = vim.trim((raw:gsub(NONUM, "")))
  h.text = clean
  local num, rest = clean:match("^(%d[%d%.]*)%s+(.*)$")
  if not num then num, rest = clean:match("^(%d[%d%.]*)$"), "" end
  if num then
    num = num:gsub("%.$", "")
    if num:find("%.%.") then num = nil end
  end
  h.num = num
  h.title = num and rest or clean
  return h
end

-- GitHub-style anchor slug
local function slugify(text)
  text = text:gsub("<!%-%-.-%-%->", "")
  text = text:gsub("%[([^%]]*)%]%b()", "%1")
  text = text:gsub("<[^>]+>", "")
  text = vim.trim(text):lower()
  text = text:gsub("[^%w%s%-_\128-\255]", "")
  text = text:gsub("%s", "-")
  return text
end

-- slugs for a list of heading texts, with GitHub's -1, -2 dedupe suffixes
local function assign_slugs(texts)
  local seen, out = {}, {}
  for i, t in ipairs(texts) do
    local base = slugify(t)
    if seen[base] then
      out[i] = base .. "-" .. seen[base]
      seen[base] = seen[base] + 1
    else
      out[i] = base
      seen[base] = 1
    end
  end
  return out
end

local function scan(lines)
  local doc = { headings = {}, by_lnum = {}, code = {}, fm_end = 0 }
  if lines[1] == "---" then
    for j = 2, #lines do
      if lines[j] == "---" or lines[j] == "..." then
        doc.fm_end = j
        break
      end
    end
  end

  local fence, first_content
  for n = doc.fm_end + 1, #lines do
    local line = lines[n]
    local f = line:match("^%s*(```+)") or line:match("^%s*(~~~+)")
    if fence then
      doc.code[n] = true
      if f and f:sub(1, 1) == fence:sub(1, 1) and #f >= #fence and line:match("^%s*[`~]+%s*$") then
        fence = nil
      end
    else
      if not first_content and line:match("%S") then first_content = n end
      if f then
        fence = f
        doc.code[n] = true
      else
        local h = parse_heading(line)
        if h then
          h.lnum = n
          h.is_title = n == first_content and h.level == 1
          if h.is_title then doc.title = h end
          table.insert(doc.headings, h)
          doc.by_lnum[n] = h
        elseif line:find(NOTOC) then
          doc.notoc = true
        elseif not doc.toc_start and line:match(TOC_OPEN) then
          doc.toc_start = n
          doc.toc_depth = tonumber(line:match(TOC_OPEN):match("depth%s*=%s*(%d)"))
        elseif doc.toc_start and not doc.toc_end and line:match(TOC_CLOSE) then
          doc.toc_end = n
        end
      end
    end
  end
  return doc
end

-- headings that carry a section number
local function numbered(h)
  return not h.is_title and not h.nonum
end

-- rebuild a link, keeping whatever label text follows the number
local function relink(num, tail, slug)
  return "[§" .. num .. (tail or "") .. "](#" .. slug .. ")"
end

local function make_link(num, slug, title)
  return relink(num, title and title ~= "" and " " .. title or "", slug)
end

-- floating report; any key closes
local function show_report(title, body)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local padded, width = {}, 30
  for i, l in ipairs(body) do
    padded[i] = " " .. l
    width = math.max(width, vim.fn.strdisplaywidth(padded[i]) + 1)
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, padded)
  width = math.min(width, math.floor(vim.o.columns * 0.8))
  local height = math.min(#padded, math.floor(vim.o.lines * 0.8))
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " " .. title .. " ",
    title_pos = "center",
  })
  vim.cmd("redraw")
  pcall(vim.fn.getchar)
  if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
end

local function renumber_headings()
  local bufnr = vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local doc = scan(lines)
  local warns, changes, refs, dangling = {}, {}, {}, {}

  local start = 1
  for _, h in ipairs(doc.headings) do
    if numbered(h) and h.level == 1 then
      if h.num == "0" then start = 0 end
      break
    end
  end

  -- assign new numbers; old number -> heading
  local counters = { start - 1, 0, 0, 0, 0, 0 }
  local last, map = 0, {}
  for _, h in ipairs(doc.headings) do
    if numbered(h) then
      if h.level > last + 1 then
        table.insert(warns, ("L%d  skipped heading level (H%d after H%d)"):format(h.lnum, h.level, last))
      end
      counters[h.level] = counters[h.level] + 1
      for k = h.level + 1, 6 do counters[k] = 0 end
      local parts = {}
      for k = 1, h.level do parts[k] = tostring(math.max(counters[k], 0)) end
      h.new = table.concat(parts, ".")
      last = h.level
      if h.num then
        if map[h.num] then
          table.insert(warns, ("L%d  duplicate §%s; refs go to L%d"):format(h.lnum, h.num, map[h.num].lnum))
        else
          map[h.num] = h
        end
      end
      if not h.num then
        table.insert(changes, ("  + %s  %s"):format(h.new, h.title))
      elseif h.num ~= h.new then
        table.insert(changes, ("%s → %s  %s"):format(h.num, h.new, h.title))
      end
    end
  end

  -- slugs as they stood before the rewrite, to match links by target
  local by_old_slug = {}
  local old_texts = {}
  for i, h in ipairs(doc.headings) do old_texts[i] = h.text end
  for i, slug in ipairs(assign_slugs(old_texts)) do
    local h = doc.headings[i]
    if numbered(h) and not by_old_slug[slug] then by_old_slug[slug] = h end
  end

  local texts = {}
  for i, h in ipairs(doc.headings) do
    texts[i] = h.new and (h.title ~= "" and h.new .. " " .. h.title or h.new) or h.text
  end
  for i, slug in ipairs(assign_slugs(texts)) do doc.headings[i].slug = slug end

  local function toc_block()
    local depth = doc.toc_depth or TOC_DEPTH
    local block = {}
    for _, h in ipairs(doc.headings) do
      if h.new and h.level <= depth then
        local label = h.title ~= "" and h.new .. " " .. h.title or h.new
        table.insert(block, string.rep("  ", h.level - 1) .. "- [§" .. label .. "](#" .. h.slug .. ")")
      end
    end
    return block
  end

  local function rewrite_refs(line, lnum)
    return (line:gsub(REF, function(n, tail, slug)
      local key = n:gsub("%.$", "")
      local h, by_slug = map[key], false
      if not h then
        h = by_old_slug[slug]
        by_slug = h ~= nil
      end
      if not h then
        table.insert(dangling, { lnum = lnum, num = n })
        return nil
      end
      if by_slug then
        table.insert(refs, ("L%d  §%s → §%s  (matched by slug)"):format(lnum, n, h.new))
      elseif h.new ~= key then
        table.insert(refs, ("L%d  §%s → §%s"):format(lnum, n, h.new))
      elseif slug ~= h.slug then
        table.insert(refs, ("L%d  §%s  slug → %s"):format(lnum, n, h.slug))
      end
      return relink(h.new, tail, h.slug)
    end))
  end

  local toc_ok = not doc.notoc
  if toc_ok and doc.toc_start and not doc.toc_end then
    table.insert(warns, ("L%d  toc marker has no closing <!-- /toc -->"):format(doc.toc_start))
    toc_ok = false
  end
  local toc_after = toc_ok and not doc.toc_start and (doc.title and doc.title.lnum or doc.fm_end) or nil

  local out = {}
  local function emit_new_toc()
    table.insert(out, "")
    table.insert(out, "<!-- toc -->")
    vim.list_extend(out, toc_block())
    table.insert(out, "<!-- /toc -->")
  end
  if toc_after == 0 then
    emit_new_toc()
    table.insert(out, "")
  end
  for i, line in ipairs(lines) do
    local in_toc = toc_ok and doc.toc_start and i > doc.toc_start and i < doc.toc_end
    if not in_toc then
      local h = doc.by_lnum[i]
      if toc_ok and i == doc.toc_start then
        table.insert(out, line)
        vim.list_extend(out, toc_block())
      elseif h and h.new then
        local text = h.title ~= "" and h.new .. " " .. h.title or h.new
        table.insert(out, string.rep("#", h.level) .. " " .. text)
      elseif doc.code[i] then
        table.insert(out, line)
      else
        table.insert(out, rewrite_refs(line, i))
      end
      if toc_after and toc_after > 0 and i == toc_after then
        emit_new_toc()
        if lines[i + 1] and lines[i + 1]:match("%S") then table.insert(out, "") end
      end
    end
  end

  local changed = not vim.deep_equal(out, lines)
  if changed then
    local win = vim.api.nvim_get_current_win()
    local row, col = unpack(vim.api.nvim_win_get_cursor(win))
    if toc_after and row > toc_after then row = row + (#out - #lines) end
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, out)
    row = math.max(1, math.min(row, #out))
    vim.api.nvim_win_set_cursor(win, { row, math.min(col, math.max(#out[row] - 1, 0)) })
  end

  if #dangling > 0 then
    local qf = {}
    for _, d in ipairs(dangling) do
      table.insert(qf, { bufnr = bufnr, lnum = d.lnum, text = "§" .. d.num .. " not found" })
    end
    vim.fn.setqflist(qf, "r")
    vim.fn.setqflist({}, "a", { title = "Dangling § refs" })
  end

  local body = {}
  local function section(name, items)
    if #items == 0 then return end
    if #body > 0 then table.insert(body, "") end
    table.insert(body, name)
    for _, s in ipairs(items) do table.insert(body, "  " .. s) end
  end
  section("Headings", changes)
  section("References", refs)
  if #dangling > 0 then
    local d = {}
    for _, x in ipairs(dangling) do table.insert(d, ("L%d  §%s not found"):format(x.lnum, x.num)) end
    table.insert(d, "(sent to quickfix)")
    section("Dangling", d)
  end
  section("Warnings", warns)
  if toc_after then section("TOC", { "inserted" }) end

  if #body == 0 then
    vim.notify(changed and "Links / TOC refreshed." or "Headings already in order.")
    return
  end
  show_report("Renumber", body)
end

-- telescope picker over currently numbered headings
local function pick_heading(on_pick)
  local bufnr = vim.api.nvim_get_current_buf()
  local doc = scan(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false))
  local texts = {}
  for i, h in ipairs(doc.headings) do texts[i] = h.text end
  local slugs = assign_slugs(texts)

  local entries = {}
  for i, h in ipairs(doc.headings) do
    if numbered(h) and h.num then
      table.insert(entries, { num = h.num, title = h.title, level = h.level, lnum = h.lnum, slug = slugs[i] })
    end
  end
  if #entries == 0 then
    vim.notify("No numbered headings.", vim.log.levels.WARN)
    return
  end

  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local fname = vim.api.nvim_buf_get_name(bufnr)

  pickers.new({}, {
    prompt_title = "Section",
    sorting_strategy = "ascending",
    finder = finders.new_table({
      results = entries,
      entry_maker = function(e)
        return {
          value = e,
          display = string.rep("  ", e.level - 1) .. "§" .. e.num .. "  " .. e.title,
          ordinal = e.num .. " " .. e.title,
          filename = fname ~= "" and fname or nil,
          bufnr = bufnr,
          lnum = e.lnum,
        }
      end,
    }),
    sorter = conf.generic_sorter({}),
    previewer = fname ~= "" and conf.grep_previewer({}) or nil,
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local sel = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if sel then vim.schedule(function() on_pick(sel.value) end) end
      end)
      return true
    end,
  }):find()
end

-- start, end (1-based, inclusive), number, label tail and slug of the § link covering 0-based col
local function ref_at(line, col)
  local init = 1
  while true do
    local s, e, num, tail, slug = line:find(REF, init)
    if not s then return nil end
    if col + 1 >= s and col + 1 <= e then return s, e, num, tail, slug end
    init = e + 1
  end
end

-- after an edit, put cursor at end_col (0-based, exclusive) and restore mode
local function place_cursor(win, row, end_col, insert)
  vim.api.nvim_set_current_win(win)
  local len = #vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1]
  if insert then
    if end_col >= len then
      vim.api.nvim_win_set_cursor(win, { row, len })
      vim.cmd("startinsert!")
    else
      vim.api.nvim_win_set_cursor(win, { row, end_col })
      vim.cmd("startinsert")
    end
  else
    vim.cmd("stopinsert")
    vim.api.nvim_win_set_cursor(win, { row, math.max(end_col - 1, 0) })
  end
end

local function insert_link(from_insert, labeled)
  local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  local row, col = unpack(vim.api.nvim_win_get_cursor(win))
  pick_heading(function(e)
    local link = make_link(e.num, e.slug, labeled and e.title or nil)
    local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1]
    local at = from_insert and col or math.min(col + 1, #line)
    vim.api.nvim_buf_set_text(buf, row - 1, at, row - 1, at, { link })
    place_cursor(win, row, at + #link, from_insert)
  end)
end

-- false if cursor is not on a § link
local function update_link(from_insert)
  local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  local row, col = unpack(vim.api.nvim_win_get_cursor(win))
  local s, e, _, tail = ref_at(vim.api.nvim_get_current_line(), col)
  if not s then return false end
  pick_heading(function(h)
    local link = relink(h.num, tail, h.slug)
    vim.api.nvim_buf_set_text(buf, row - 1, s - 1, row - 1, e, { link })
    place_cursor(win, row, s - 1 + #link, from_insert)
  end)
  return true
end

local function goto_ref()
  local col = vim.api.nvim_win_get_cursor(0)[2]
  local s, _, n = ref_at(vim.api.nvim_get_current_line(), col)
  if not s then
    vim.cmd("Telescope lsp_definitions")
    return
  end
  for _, h in ipairs(scan(vim.api.nvim_buf_get_lines(0, 0, -1, false)).headings) do
    if numbered(h) and h.num == n then
      vim.cmd("normal! m'")
      vim.api.nvim_win_set_cursor(0, { h.lnum, 0 })
      return
    end
  end
  vim.notify("§" .. n .. " not found.", vim.log.levels.WARN)
end

vim.api.nvim_create_user_command("MdRenumberHeadings", renumber_headings, { desc = "Renumber headings, § links, TOC" })

vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  group = vim.api.nvim_create_augroup("tsr_mdtools", { clear = true }),
  callback = function(ev)
    local function map(mode, lhs, fn, desc)
      vim.keymap.set(mode, lhs, fn, { buffer = ev.buf, desc = desc })
    end
    map("n", "<leader>lR", renumber_headings, "Renumber headings")
    map("n", "<leader>ln", renumber_list, "Renumber ordered list")
    map("n", "<leader>li", function() insert_link(false, true) end, "Insert labeled § link")
    map("n", "<leader>lI", function() insert_link(false, false) end, "Insert bare § link")
    map("n", "<leader>lu", function()
      if not update_link(false) then vim.notify("No § link under cursor.", vim.log.levels.WARN) end
    end, "Update § link")
    map("i", "<C-g>", function()
      if not update_link(true) then insert_link(true, true) end
    end, "Insert / update § link")
    map("n", "<leader>cd", goto_ref, "Go to § section")
  end,
})

-- LspAttach (after/plugin/lsp.lua) sets <leader>cd later; reclaim it for markdown
vim.api.nvim_create_autocmd("LspAttach", {
  group = "tsr_mdtools",
  callback = function(ev)
    if vim.bo[ev.buf].filetype ~= "markdown" then return end
    vim.schedule(function()
      if vim.api.nvim_buf_is_valid(ev.buf) then
        vim.keymap.set("n", "<leader>cd", goto_ref, { buffer = ev.buf, desc = "Go to § section" })
      end
    end)
  end,
})

-- obsidian-style link to the heading above the cursor, e.g. [[SomeFile#2.5 Title]]
local function yank_section_link()
  if vim.bo.filetype ~= "markdown" then
    vim.notify("not a markdown file.", vim.log.levels.WARN)
    return
  end
  local name = vim.fn.expand("%:t:r")
  if name == "" then
    vim.notify("No file in current buffer", vim.log.levels.WARN)
    return
  end

  local row = vim.api.nvim_win_get_cursor(0)[1]
  local doc = scan(vim.api.nvim_buf_get_lines(0, 0, -1, false))
  local heading
  for _, h in ipairs(doc.headings) do
    if h.lnum > row then break end
    heading = h
  end

  local link = "[[" .. name .. (heading and ("#" .. heading.text) or "") .. "]]"
  vim.fn.setreg("+", link)
  vim.notify("yanked " .. link)
end

-- Body of the fenced code block under the cursor, or nil. Treesitter where a
-- markdown parser is attached (handles info strings and blockquote nesting),
-- fence scanning otherwise.
local function code_block_body(row)
  local ok, node = pcall(vim.treesitter.get_node, { pos = { row - 1, 0 } })
  if ok and node then
    while node and node:type() ~= "fenced_code_block" do
      node = node:parent()
    end
    if node then
      for child in node:iter_children() do
        if child:type() == "code_fence_content" then
          local text = vim.treesitter.get_node_text(child, 0)
          local body = vim.split(text, "\n")
          while #body > 0 and body[#body] == "" do
            table.remove(body)
          end
          return body
        end
      end
      return {}
    end
  end

  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local open, found = nil, nil
  for i, line in ipairs(lines) do
    local fence = line:match("^%s*([`~][`~][`~]+)")
    if fence then
      if open == nil then
        open = { char = fence:sub(1, 1), len = #fence, lnum = i }
      elseif fence:sub(1, 1) == open.char and #fence >= open.len then
        if row >= open.lnum and row <= i then
          found = { open.lnum, i }
          break
        end
        open = nil
      end
    end
  end
  -- unterminated block runs to end of buffer
  if not found and open and row >= open.lnum then
    found = { open.lnum, #lines + 1 }
  end
  if not found then return nil end

  return vim.api.nvim_buf_get_lines(0, found[1], found[2] - 1, false)
end

-- Removes the shared leading whitespace, so a block nested in a list item
-- yanks as valid code
local function strip_common_indent(body)
  local least
  for _, line in ipairs(body) do
    if line:match("%S") then
      local n = #line:match("^%s*")
      if least == nil or n < least then least = n end
    end
  end
  if not least or least == 0 then return body end

  local out = {}
  for i, line in ipairs(body) do
    out[i] = line:sub(least + 1)
  end
  return out
end

local function yank_code_block(reg)
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local body = code_block_body(row)

  if not body then
    vim.notify("Not in Markdown code block", vim.log.levels.WARN)
    return
  end
  if #body == 0 then
    vim.notify("Code block is empty", vim.log.levels.WARN)
    return
  end

  body = strip_common_indent(body)
  vim.fn.setreg(reg, body, "l")
  vim.notify(#body .. " lines yanked" .. (reg == "+" and " to clipboard" or ""))
end

return {
  yank_section_link = yank_section_link,
  yank_code_block = yank_code_block,
}
