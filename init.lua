vim.opt.number = true  -- display absolute line numbers
vim.opt.relativenumber = true  -- display relative line numbers to current line
vim.opt.autoindent = true
vim.opt.cindent = true  -- smart indentation for C
vim.opt.tabstop = 4  -- tab = 4 spaces
vim.opt.shiftwidth = 4  -- 4 spaces indent width
vim.opt.softtabstop = 4  -- 4 spaces soft tab
vim.opt.expandtab = true  -- converts tabs into spaces
vim.opt.cursorline = true  -- Visually highlights the line you are editing
vim.opt.scrolloff = 8  -- keeps 8 lines visible above/below cursor when scrolling
vim.opt.wrap = false  -- no wrapping
vim.opt.ignorecase = true  -- Case-insensitive search...
vim.opt.smartcase = true  -- ...unless you explicitly type a capital letter
vim.opt.hlsearch = false  -- Stops text from staying highlighted after search
vim.opt.mouse = "a"  -- Enable the mouse fully inside tmux
vim.opt.clipboard = "unnamedplus" -- Syncs Vim yank/paste with your system clipboard

-- Right-click to copy visual selection to system clipboard
vim.keymap.set("v", "<RightMouse>", '"+y', { silent = true })

-- Enable Treesitter highlighting automatically for any supported language (c, cpp, h, cuda, python, lua, etc.)
vim.api.nvim_create_autocmd("FileType", {
  pattern = "*",
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})

-- Enforce strict Linux kernel styling (8-wide tabs, no spaces) when inside source tree
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  pattern = { "*.c", "*.h", "Kconfig*", "Makefile" },
  callback = function(args)
    local is_kernel = vim.fs.root(args.buf, function(name, path)
      if name == "Kbuild" then
        return true
      end
      if name == "MAINTAINERS" and vim.fn.filereadable(path .. "/Kconfig") == 1 then
        return true
      end
      return false
    end) ~= nil

    if is_kernel then
      vim.bo[args.buf].tabstop = 8
      vim.bo[args.buf].shiftwidth = 8
      vim.bo[args.buf].softtabstop = 8
      vim.bo[args.buf].expandtab = false
    end
  end,
})

-- Jump to the last known cursor position when opening a file
vim.api.nvim_create_autocmd("BufReadPost", {
  callback = function()
    local mark = vim.api.nvim_buf_get_mark(0, '"')
    local lcount = vim.api.nvim_buf_line_count(0)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- open binaries in readable assembly format
vim.api.nvim_create_autocmd("BufReadPost", {
  pattern = { "*.o", "*.ko", "*.elf", "*.out" },
  callback = function()
    local file = vim.fn.expand("%:p")
    vim.bo.modifiable = true
    vim.cmd("silent %!objdump -x -d -C " .. vim.fn.shellescape(file))
    vim.bo.filetype = "asm"
    vim.bo.buftype = "nofile"
    vim.bo.modifiable = false
  end,
})

vim.lsp.config('clangd', {
  cmd = { 'clangd', '--background-index', '--header-insertion=never' },
  filetypes = { 'c', 'cpp', 'cuda' },
  root_markers = { 'compile_commands.json', '.clangd', '.git' },
  flags = {
    debounce_text_changes = 1200, -- Wait 1.2s afte edits before re-checking errors
  },
})

vim.lsp.enable('clangd')
vim.o.completeopt = 'menuone,noselect,popup' -- autocomplete: show even 1 match, don't auto-insert, show type/doc popup

vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client or not client:supports_method('textDocument/completion') then
      return
    end

    vim.lsp.completion.enable(true, ev.data.client_id, ev.buf, {
      autotrigger = true,
    })

    if not vim.b[ev.buf].lsp_completion_setup then
      vim.b[ev.buf].lsp_completion_setup = true
      local prev_col = 0

      vim.api.nvim_create_autocmd('InsertEnter', {
        buffer = ev.buf,
        callback = function()
          prev_col = vim.api.nvim_win_get_cursor(0)[2]
        end,
      })

      vim.api.nvim_create_autocmd('TextChangedI', {
        buffer = ev.buf,
        callback = function()
          local line = vim.api.nvim_get_current_line()
          local col = vim.api.nvim_win_get_cursor(0)[2]

          if col > prev_col then
            local char_before = line:sub(col, col)
            if char_before:match('[%w_]') then
              vim.lsp.completion.get()
            end
          end

          prev_col = col
        end,
      })
    end
  end,
})

-- <Tab> accepts the suggestion if menu is open, otherwise inserts a real <Tab>
vim.keymap.set('i', '<Tab>', function()
  if vim.fn.pumvisible() == 1 then
    -- If nothing is highlighted yet (because of noselect), select the first item and accept it
    if vim.fn.complete_info({ 'selected' }).selected == -1 then
      return '<C-n><C-y>'
    end
    return '<C-y>'
  end
  return '<Tab>'
end, { expr = true })

vim.diagnostic.config({
  underline = true,
  virtual_lines = true, -- displays error next line
  virtual_text = false,
  severity_sort = true, -- Shows errors before warnings if a line has both
})

vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "*",
  callback = function()
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineError", {
      undercurl = true,
      sp = "#ff5555", -- Bright red squiggle
    })
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineWarn", {
      undercurl = true,
      sp = "#f1fa8c", -- Yellow squiggle
    })
  end,
})

vim.cmd.colorscheme("zaibatsu")
vim.cmd.syntax("on") -- Enable classic, fast, built-in highlighting
vim.cmd.filetype("plugin indent on") -- CRUCIAL: Tells Neovim to detect .c/.h files!
