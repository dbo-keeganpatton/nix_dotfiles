---------------------------------------------------------------------------------
-- [Section A]                   Basic Configs                                 --
---------------------------------------------------------------------------------

-- A.1 Core Configs 
---------------------------
vim.cmd("let g:netrw_liststyle = 3")
vim.opt.clipboard:append("unnamedplus") 
vim.g.loaded_netrw                          = 1
vim.g.loaded_netrwPlugin                    = 1
local opt                                   = vim.opt
opt.relativenumber                          = true
opt.number                                  = true
opt.tabstop                                 = 2 
opt.shiftwidth                              = 2 
opt.expandtab                               = true 
opt.autoindent                              = true 
opt.wrap                                    = false
opt.ignorecase                              = true 
opt.smartcase                               = true 
opt.cursorline                              = true
opt.termguicolors                           = true
opt.background                              = "dark" 
opt.signcolumn                              = "yes" 
opt.backspace                               = "indent,eol,start" 
opt.splitright                              = true 
opt.splitbelow                              = true 
opt.swapfile                                = false



---------------------------------------------------------------------------------
-- [Section B]                   Key Binds                                  --
---------------------------------------------------------------------------------

-- B.1 Leader and Globals
---------------------------
vim.g.mapleader = " "
local keymap = vim.keymap


-- B.2 NvimTree 
---------------------------
keymap.set("n", "<leader>j", "<cmd>NvimTreeToggle<CR>", {desc = "Toggle NvimTree File Explorer"})


-- B.3 Telescope 
---------------------------
keymap.set("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "Fuzzy find files in cwd" })
keymap.set("n", "<leader>fr", "<cmd>Telescope oldfiles<cr>", { desc = "Fuzzy find recent files" })
keymap.set("n", "<leader>fs", "<cmd>Telescope live_grep<cr>", { desc = "Find string in cwd" })
keymap.set("n", "<leader>fc", "<cmd>Telescope grep_string<cr>", { desc = "Find string under cursor in cwd" })
keymap.set("n", "<leader>ft", "<cmd>TodoTelescope<cr>", { desc = "Find todos" })
keymap.set("n", "<leader>fk", "<cmd>Telescope keymaps<cr>", { desc = "Find todos" })


-- B.4 Trouble 
---------------------------
keymap.set("n", "<leader>xw", "<cmd>Trouble diagnostics toggle<cr>", { desc = "Diagnostics (Trouble)" })
keymap.set("n", "<leader>xd", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", { desc = "Buffer Diagnostics (Trouble)" })
keymap.set("n", "<leader>xq", "<cmd>Trouble qflist toggle<cr>", { desc = "Quickfix (Trouble)" })
keymap.set("n", "<leader>xt", "<cmd>Trouble todo toggle<cr>", { desc = "Todo (Trouble)" })


-- B.5 Multicursor 
---------------------------
keymap.set({"n", "x"}, "<up>", function() require("multicursor-nvim").lineAddCursor(-1) end)
keymap.set({"n", "x"}, "<down>", function() require("multicursor-nvim").lineAddCursor(1) end)
keymap.set(
  {"n"},
  "<esc>",
  function()
    if not require("multicursor-nvim").cursorsEnabled() 
      then require("multicursor-nvim").enableCursors()
    else require("multicursor-nvim").clearCursors()
    end
  end
)


---------------------------------------------------------------------------------
-- [Section C]                      Plugins                                    --
---------------------------------------------------------------------------------

-- C.1  Plugin Source
---------------------------
vim.pack.add({
  -->> Colorschemes
  -->> {src = "https://github.com/0xstepit/flow.nvim"},
  {src = "https://github.com/ellisonleao/gruvbox.nvim.git"},

  -->> Netrw Directory Tree navigation
  {src = "https://github.com/nvim-tree/nvim-tree.lua.git"},

  -->> Telescope Grep Wizardry
  {src = "https://github.com/nvim-telescope/telescope.nvim.git"},
  {src = "https://github.com/nvim-lua/plenary.nvim.git"},
  {src = "https://github.com/nvim-tree/nvim-web-devicons.git"},

  -->> TODO Comments
  {src = "https://github.com/folke/todo-comments.nvim.git"},

  -->> Texas Tank Notetaking
  {src = "https://github.com/crcrist/notes-dashboard.nvim.git"},

  -->> Neoscroll Buffer Scrolling Animation
  {src = "https://github.com/karb94/neoscroll.nvim.git"},

  -->> LSP Configs Plugins
  {src = "https://github.com/nvim-treesitter/nvim-treesitter.git"},
  {src = "https://github.com/mason-org/mason.nvim.git"},
  {src = "https://github.com/mason-org/mason-lspconfig.nvim.git"},
  {src = "https://github.com/neovim/nvim-lspconfig"},
  {src = "https://github.com/hrsh7th/nvim-cmp.git"},
  {src = "https://github.com/hrsh7th/cmp-nvim-lsp.git"},
  {src = "https://github.com/hrsh7th/cmp-buffer.git"},
  {src = "https://github.com/hrsh7th/cmp-path.git"},

  -->> Quality of Life
  {src = "https://github.com/windwp/nvim-autopairs.git"},
  {src = "https://github.com/windwp/nvim-ts-autotag.git"},
  {src = "https://github.com/jake-stewart/multicursor.nvim.git"},
  {src = "https://github.com/MeanderingProgrammer/render-markdown.nvim.git"},
  {src = "https://github.com/nvim-lualine/lualine.nvim.git"},
  {src = "https://github.com/lewis6991/gitsigns.nvim.git"},
  {src = "https://github.com/MunifTanjim/nui.nvim.git"},
  {src = "https://github.com/goolord/alpha-nvim.git"},

  -->> Debugging
  {src = "https://github.com/folke/trouble.nvim.git"},

  -->> Useless
  {src = "https://github.com/giusgad/pets.nvim.git"},
  {src = "https://github.com/edluffy/hologram.nvim.git"},

})


-- C.2  Nvim-Tree
---------------------------
require("nvim-tree").setup({
  view = {relativenumber = true, width = 40} 
})


-- C.3  Colorscheme
---------------------------
-- require("flow").setup({
--   theme = {
--     contrast = "high",
--     transparent = true,
--   },
--   colors = {
--     fluo = "green",
--     custom = {saturation = "90"},
--   },
--   ui = {
--     borders = "fluo",
--     aggressive_spell = false,
--   }
-- })
-- vim.cmd("colorscheme flow")
-- vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
-- vim.api.nvim_set_hl(0, "NormalFloat", { bg = "none" })
-- vim.api.nvim_set_hl(0, "LineNr", { bg = "none" })       
-- vim.api.nvim_set_hl(0, "CursorLineNr", { bg = "none" }) 
-- vim.api.nvim_set_hl(0, "SignColumn", { bg = "none" })   
-- vim.api.nvim_set_hl(0, "FoldColumn", { bg = "none" })   

require("gruvbox").setup({
  terminal_colors = true,
  transparent_mode = true, -- Enables transparency
  -- Palette aligned with the current wallpaper (minimal christmas: teal night, mint glow, gold)
  palette_overrides = {
    dark0 = "#0B1A20", dark1 = "#12292E", dark2 = "#17383B", dark3 = "#1E4A4A", dark4 = "#2F7F78",
    light0 = "#D8F2EA", light1 = "#D8F2EA", light2 = "#B6E8D8", light3 = "#9FD8E8", light4 = "#6FA39C",
    bright_red = "#FF6B7A", bright_green = "#7FD99A", bright_yellow = "#F2D77A",
    bright_blue = "#5FA0D8", bright_purple = "#E0A0C8", bright_aqua = "#8CF5D0", bright_orange = "#D9A94A",
    neutral_red = "#E8788A", neutral_green = "#5FC98F", neutral_yellow = "#D9B04A",
    neutral_blue = "#4F8FC0", neutral_purple = "#C890B8", neutral_aqua = "#60B8A0", neutral_orange = "#C89A40",
    gray = "#5E8A88",
  },
})

vim.cmd("colorscheme gruvbox")

-- Transparency overrides
vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
vim.api.nvim_set_hl(0, "NormalFloat", { bg = "none" })
vim.api.nvim_set_hl(0, "LineNr", { bg = "none" })
vim.api.nvim_set_hl(0, "CursorLineNr", { bg = "none" })
vim.api.nvim_set_hl(0, "SignColumn", { bg = "none" })
vim.api.nvim_set_hl(0, "FoldColumn", { bg = "none" })

-- C.4  NeoScroll 
---------------------------
require("neoscroll").setup({
  mappings = {
    "<C-u>", "<C-d>",
    "<C-b>", "<C-f>",
    "<C-y>", "<C-e>",
    "zt", "zz", "zb"
  },
  hide_cursor = true,
  stop_eof = true,
  easing = "linear"
})


-- C.5  LSP  
---------------------------
require("mason").setup()
require("nvim-treesitter").setup({})
require("nvim-treesitter").install({
  "c",
  "cpp",
  "lua",
  "vim",
  "css",
  "html",
  "python",
  "vimdoc",
  "javascript",
  "typescript"
})

local capabilities = require('cmp_nvim_lsp').default_capabilities()
vim.lsp.enable({
  "tailwindcss",
  "ts_ls",
  "clangd",
  "lua-language-server",
  "vim-language-server",
  "eslint-lsp",
  "html",
  "pyright",
  "cssls"
}, {capabilities = capabilities})

--> Auto Completions and dropdown
--> documentation
local cmp = require("cmp")
cmp.setup({

  snippet = {
    expand = function(args)
      vim.snippet.expand(args.body)
    end,
  },

  window = {
    completion = cmp.config.window.bordered(),
    documentation = cmp.config.window.bordered(),
  },

  --> Auto Complete Menu Navigation Binds
  mapping = cmp.mapping.preset.insert({
    ["<Tab>"] = cmp.mapping.scroll_docs(-4),
    ["<S-Tab>"] = cmp.mapping.scroll_docs(4),
    ["<C-Space>"] = cmp.mapping.complete(),
    ["<C-e>"] = cmp.mapping.abort(),
    ["<CR>"] = cmp.mapping.confirm({ select = true }), 
    ["<C-j>"] = cmp.mapping.select_next_item(),
    ["<C-k>"] = cmp.mapping.select_prev_item(),
  }),

  sources = cmp.config.sources({
    { name = "nvim_lsp" }, 
    { name = "path" },
  }, {{ name = "buffer" },}),

})


-- C.6  Formatting  
---------------------------
require("nvim-autopairs").setup({})
local cmp_autopairs = require("nvim-autopairs.completion.cmp")
require("nvim-ts-autotag").setup({})


-- C.7  Debugging
---------------------------
require("trouble").setup({})
require("todo-comments").setup({})
require("gitsigns").setup({})


-- C.8  Quality of Life 
---------------------------
require("multicursor-nvim").setup({})
require("render-markdown").setup({})
require("lualine").setup({
  options = {
    theme = "gruvbox_dark",
    icons_enabled = false,
  },
  sections = {
    lualine_a = {'mode'},
    lualine_b = {},
    lualine_c = {'filename'},
    lualine_x = {},
    lualine_y = {},
    lualine_z = {}
  },
})

local alpha = require("alpha")
local dashboard = require("alpha.themes.dashboard")
dashboard.section.header.val = [[
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡌⢻⣧⠹⣿⣿⢸⣿⣸⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡌⢿⣧⡘⣿⠈⣿⡇⠿⠿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⠿⠛⠋⠉⠉⠋⠉⠁⠀⠀⠀⠀⠉⠉⠈⢿⣷⣌⠃⠟⡱⢰⣿⡦⣙⣛⠿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠟⠉⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢻⡽⢲⠾⢣⣿⡿⢡⣿⣿⢧⢸⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⡿⠋⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠴⣣⢺⢲⣼⢡⣿⡿⢃⣚⣆⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⠟⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢠⣴⣦⡶⢃⠰⠏⢈⢻⢡⣶⣾⣿⣆⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⠟⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠸⣿⣯⠀⣝⠸⠂⠸⢀⠘⣿⣿⣿⣿⣆⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⠃⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⣧⡁⢩⣷⣿⣄⠻⡆⣿⣿⣿⣿⣿⣆⢹⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⠇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⠿⣿⣿⣿⣿⣷⣅⢹⣿⣿⣿⣿⣿⣦⣦⣍⣛⡿⠿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⡏⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢰⡀⠀⠀⠀⠀⠀⠀⠈⠙⠻⣿⣿⣿⣦⡿⠿⠟⣿⣿⣿⣿⣿⣿⣿⣷⣶⣮⣭⣙⡛⠻⠿
⣿⣿⢡⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢘⣩⣄⡀⠀⠀⠀⠀⠀⠀⠀⠀⠉⠙⠛⠻⢿⣦⣴⣟⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⠀⠀⠀⠀⠀⠀⠀⢀⣿⠿⠿⣦⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣶⣭⣙⡻⠿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣬⠀⠀⠀⠀⠀⠀⠀⠸⢠⣶⠶⠒⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⣿⣿⣿⣿⣶⣮⣝⡛⠿⣿⣿⣿⣿⣿⣿
⣿⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⠛⠀⠀⠀⠀⠀⠀⠀⣤⠋⠀⢀⣈⣿⡄⠳⠖⠀⠀⠀⠀⠀⠀⠀⠀⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣶⣬⣝⡛⠿⣿
⣿⣿⡄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠼⠿⠿⠄⠀⠀⠀⠀⠀⣼⣿⣾⣁⣠⣡⣤⣦⣼⡆⠀⠀⠀⠀⠀⢠⠀⢀⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣷⣶
⣿⣿⡇⠠⠀⠀⠀⠀⠀⠀⠀⠀⢀⡄⢰⡆⣲⠀⠀⠀⠀⢠⣾⣿⣿⣿⣿⣿⣹⣿⣿⣿⠁⠀⠀⠀⠀⠀⠈⡄⢸⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣷⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⠓⠈⣡⣴⠆⠀⠀⢠⣾⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠀⠀⠀⠀⠀⠀⢸⠇⢸⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⡄⡄⠀⠀⠀⠀⠀⠀⠀⢰⣶⢿⣿⣿⠀⠀⠀⣿⣿⡿⢿⣛⣿⣿⣿⣿⣿⣿⡏⠀⠀⠀⠀⠀⠸⢀⠄⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣧⠀⠀⠀⠀⠀⠀⠀⠀⢸⢻⢸⣽⣿⠀⠀⢸⣿⣿⣿⣾⡿⠿⠿⠿⣿⣿⣿⣿⠀⠀⠀⠀⠀⠀⠈⣼⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣆⠀⠀⠀⠀⠀⠀⠀⠀⢾⣿⣿⣿⠀⠀⣿⣿⡏⡅⠒⠈⠀⠀⠀⢸⣿⣿⣿⠄⠀⠀⠀⠀⠀⠀⢸⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⡄⠀⠀⠀⠀⠀⠀⠀⢈⠻⣿⣿⠀⠀⣿⣿⡇⠀⣴⣶⣶⣿⡆⢸⣿⣿⡟⢀⠀⠀⠀⠀⠀⠀⣸⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣄⠀⠀⠀⠀⠀⠀⠈⢤⡙⢿⣇⠀⠸⣿⣿⣄⠻⣿⣿⡿⠇⣼⣿⢋⡀⣠⠂⠀⠀⠀⠀⣰⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿
⣿⣿⣿⣿⣿⣿⣿⡀⠠⡀⠀⠀⠀⠀⠈⠻⣦⣌⠓⠦⣙⣿⣿⣷⣤⣭⣶⣾⣿⣿⠏⣰⡏⠀⠀⠀⠀⠘⣿⡿⠟⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠿⠟⣋⣥⣾
⣿⣿⣿⣿⣿⣿⣿⣷⡀⢻⣆⡀⠀⠀⠀⠠⣈⡉⢀⡀⣮⣍⣛⠿⢿⣿⣿⡿⢟⣡⣾⣿⡤⠆⠀⠀⠀⢀⣀⣠⣶⣿⣿⣿⡿⠟⣋⣩⣭⣵⣶⣶⣾⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣦⣙⠃⢀⣷⣄⠀⢬⣳⣿⣧⠸⣿⣿⣿⣶⣶⣶⡶⠿⠛⠛⠉⠀⠀⠀⠀⠀⣤⣉⣉⣭⣿⠟⣡⣶⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⢁⣼⣿⣿⣷⣶⣾⣿⠐⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣠⠀⠀⠀⠻⠿⣛⠛⣥⡾⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⠋⠀⡀⠀⢠⣀⣀⣀⣀⣀⣠⣤⣴⣶⣾⣿⣿⣴⡄⠘⣿⠱⠊⣾⣿⣷⣿⣿⣿⣿⣿⣿⣿⡟⣹⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠇⠀⠈⠀⣠⣸⣿⣿⣿⣿⣿⣿⣿⣿⡏⣿⣿⣿⣿⠿⡀⠀⢶⣾⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⢱⣿⣿⣿⣿⣿⣿
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⠿⢟⣋⣡⡤⠀⢠⣿⣿⣿⣿⣷⡹⣿⣿⣿⣿⣿⠀⠿⢟⣩⣴⣿⣿⡀⠈⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⢡⣿⣿⣿⣿⣿⣿⠿
⣿⣿⣿⠿⠟⣛⣋⣭⣭⣵⣖⣠⣜⣛⠿⠿⠁⠀⠿⠿⠿⣿⣟⠿⣷⠘⣿⣿⣿⠃⢀⣾⣿⣿⣿⣿⣿⣷⡀⠀⠻⣿⣿⣿⣿⣿⣿⣿⠣⣿⣿⣿⣿⡿⡋⣴⣿
⡿⢋⣴⣾⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⠃⢀⣾⣿⣿⣿⣿⣿⣷⣦⣤⣾⣿⣿⣾⣿⣿⣿⣿⣿⣿⣿⣿⣧⠀⠀⠹⣿⣿⣿⣿⣿⣿⢸⣿⣿⣿⢋⣼⢠⣿⣿
⢡⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠃⠀⣼⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣇⠀⠀⠹⣿⣿⣿⣿⣿⣿⣿⡿⢓⣰⠃⣿⣿⣿]]
alpha.setup(dashboard.config)



-- C.9 Completely Useless
---------------------------
require("pets").setup({
  row = 1,                      -- the row (height) to display the pet at (higher row means the pet is lower on the screen), must be 1<=row<=10
  col = 0,                      -- the column to display the pet at (set to high number to have it stay still on the right side)
  speed_multiplier = 1,         -- you can make your pet move faster/slower. If slower the animation will have lower fps.
  default_pet = "dog",          -- the pet to use for the PetNew command
  default_style = "brown",      -- the style of the pet to use for the PetNew command
  random = false,               -- whether to use a random pet for the PetNew command, overrides default_pet and default_style
  death_animation = true,       -- animate the pet's death, set to false to feel less guilt -- currently no animations are available
  popup = {                     -- popup options, try changing these if you see a rectangle around the pets
    width = "30%",              -- can be a string with percentage like "45%" or a number of columns like 45
    winblend = 100,             -- winblend value - see :h 'winblend' - only used if avoid_statusline is false
    hl = { Normal = "Normal" }, -- hl is only set if avoid_statusline is true, you can put any hl group instead of "Normal"
    avoid_statusline = false,   -- if winblend is 100 then the popup is invisible and covers the statusline, if that
                                -- doesn't work for you then set this to true and the popup will use hl and will be spawned above the statusline (hopefully)
  }
})


