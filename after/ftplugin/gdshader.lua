vim.bo.tabstop = 4
vim.bo.expandtab = false
vim.bo.softtabstop = 4
vim.bo.shiftwidth = 4
vim.bo.commentstring = "// %s"
vim.bo.cindent = true        -- C-like braces; no treesitter indents query for gdshader

-- Optional: only attaches if the server binary is installed.
-- brew install armsnyder/tap/gdshader-language-server
if vim.fn.executable('gdshader-language-server') == 1 then
  vim.lsp.enable('gdshader')
end
