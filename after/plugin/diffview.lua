require("diffview").setup({})

local function toggle_diffview()
  local lib = require("diffview.lib")
  if lib.get_current_view() then
    vim.cmd("DiffviewClose")
  else
    vim.cmd("DiffviewOpen")
  end
end

vim.keymap.set("n", "<leader>gd", toggle_diffview, { desc = "Toggle Diffview" })
vim.keymap.set("n", "<leader>gh", "<cmd>DiffviewFileHistory<cr>", { desc = "Repo file history" })
vim.keymap.set("n", "<leader>gH", "<cmd>DiffviewFileHistory %<cr>", { desc = "Current file history" })
vim.keymap.set("n", "<leader>gm", "<cmd>DiffviewOpen main...HEAD --imply-local<cr>", { desc = "Diff branch vs main" })
vim.keymap.set("n", "<leader>gM", "<cmd>DiffviewOpen master...HEAD --imply-local<cr>", { desc = "Diff branch vs master" })

-- Runs git in the current file's directory, nil on failure.
local function git(cmd)
  local dir = vim.fn.expand("%:p:h")
  if dir == "" or vim.fn.isdirectory(dir) == 0 then dir = vim.fn.getcwd() end
  local out = vim.fn.systemlist(vim.list_extend({ "git", "-C", dir }, cmd))
  if vim.v.shell_error ~= 0 then return nil end
  return out
end

-- Dumps the first line of each diff hunk into the qflist.
local function diff_to_qf(args, label)
  local root = git({ "rev-parse", "--show-toplevel" })
  if not root or not root[1] then
    vim.notify("Not a git repo", vim.log.levels.WARN)
    return
  end
  root = root[1]

  local cmd = { "diff", "-U0", "--no-color", "--no-ext-diff" }
  vim.list_extend(cmd, args)
  local lines = git(cmd)
  if not lines then
    vim.notify("git diff failed", vim.log.levels.ERROR)
    return
  end

  local qf, file, pending = {}, nil, nil
  for _, line in ipairs(lines) do
    if line:match("^%+%+%+ ") then
      local path = line:match("^%+%+%+ b/(.*)$")
      file = path and (root .. "/" .. path) or nil
      pending = nil
    elseif line:match("^@@ ") then
      local start, count = line:match("^@@ %-%S+ %+(%d+),?(%d*)")
      if file and start then
        start = tonumber(start)
        count = tonumber(count) or 1
        pending = { filename = file, lnum = math.max(start, 1), col = 1, text = "" }
        if count == 0 then pending.text = "(removed) " end
        table.insert(qf, pending)
      else
        pending = nil
      end
    elseif pending and (line:match("^%+") or line:match("^%-")) then
      local text = vim.trim(line:sub(2))
      if text ~= "" then
        pending.text = pending.text .. text
        pending = nil
      end
    end
  end

  vim.fn.setqflist(qf, " ")
  vim.fn.setqflist({}, "a", { title = label })
  if #qf > 0 then
    vim.cmd("copen")
    vim.notify(string.format("%d hunks (%s)", #qf, label))
  else
    vim.notify("No hunks (" .. label .. ")")
  end
end

-- Resolves the trunk branch, main first, then master.
local function trunk()
  for _, name in ipairs({ "main", "master" }) do
    if git({ "rev-parse", "--verify", "--quiet", name }) then return name end
  end
  return nil
end

vim.keymap.set("n", "<leader>gqd", function()
  diff_to_qf({ "HEAD" }, "Uncommitted hunks")
end, { desc = "Qf: uncommitted diff hunks" })

vim.keymap.set("n", "<leader>gqm", function()
  local base = trunk()
  if not base then
    vim.notify("No main/master branch; falling back to HEAD", vim.log.levels.WARN)
    diff_to_qf({ "HEAD" }, "Uncommitted hunks")
    return
  end
  diff_to_qf({ "--merge-base", base }, "Branch hunks vs " .. base)
end, { desc = "Qf: branch diff hunks" })
