vim.api.nvim_create_augroup('pencil', { clear = true })

vim.api.nvim_create_autocmd({ 'FileType', 'BufEnter' }, {
  group = 'pencil',
  pattern = { 'markdown', 'mkd', 'text', 'skald' },
  callback = function()
    -- BufEnter matches the pattern against the buffer NAME, not filetype, so a
    -- mini.files buffer for a folder named "text" would wrongly trip pencil and
    -- set concealcursor=c (breaking mini.files' concealed path prefix). Gate on ft.
    local prose = { markdown = true, mkd = true, text = true, skald = true }
    if not prose[vim.bo.filetype] then
      return
    end
    vim.fn['pencil#init']({ wrap = "soft" })

    -- pencil strips '_' from iskeyword for prose; keep it for skald identifiers
    if vim.bo.filetype == 'skald' then
      vim.api.nvim_create_autocmd('BufEnter', {
        group = 'pencil',
        buffer = 0,
        callback = function()
          vim.opt_local.iskeyword:append('_')
        end,
      })
      vim.opt_local.iskeyword:append('_')
    end

    local yellow = '#fff1ad'
    local borderYellow = '#020202'

    -- Markdown styling
    vim.api.nvim_set_hl(0, '@markup.italic', { italic = true })
    vim.api.nvim_set_hl(0, '@markup.raw.block.markdown', { fg = yellow, italic = true })
    vim.api.nvim_set_hl(0, '@markup.raw.markdown_inline', { fg = yellow, italic = true })
    vim.api.nvim_set_hl(0, 'RenderMarkdownCode', { bg = borderYellow })
  end,
})

vim.keymap.set('n', '<leader>sp', '<cmd>SoftPencil<CR>')
vim.keymap.set('n', '<leader>sn', '<cmd>PencilOff <CR>')
