{
  lib,
  config,
  pkgs,
  self,
  ...
}:
let
  inherit (lib.modules) mkIf mkForce;
  inherit (lib.generators) mkLuaInline;
  inherit (self.lib) lazyConfig lazyPlugin;
in
{
  config = mkIf config.garden.profiles.workstation.enable {
    home = {
      sessionVariables = {
        FZF_DEFAULT_OPTS = "--cycle --border --height=90% --preview-window=wrap --marker=\"*\"";
        MANPAGER = "nvim +Man!";
      };

      # vim.loader trusts mtime+size, and every store path has mtime 1 and a
      # same-length hash, so a switch leaves stale bytecode pointing at gone
      # plugin dirs; drop the cache so specs are re-read
      activation.clearNeovimLuacCache = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run rm -rf "${config.xdg.cacheHome}/nvim/luac"
      '';
    };

    programs = {
      claude-code.enable = true;
      neovim.withPython3 = mkForce false;

      lazyvim = {
        enable = true;
        installCoreDependencies = false;

        extras = {
          ai = {
            claudecode = {
              enable = true;
              config = lazyConfig {
                plugin = "coder/claudecode.nvim";
                dependencies = [ "folke/snacks.nvim" ];
                config = true;
                cmd = [
                  "ClaudeCode"
                  "ClaudeCodeFocus"
                  "ClaudeCodeSelectModel"
                  "ClaudeCodeAdd"
                  "ClaudeCodeSend"
                  "ClaudeCodeTreeAdd"
                  "ClaudeCodeStatus"
                  "ClaudeCodeStart"
                  "ClaudeCodeStop"
                  "ClaudeCodeOpen"
                  "ClaudeCodeClose"
                  "ClaudeCodeDiffAccept"
                  "ClaudeCodeDiffDeny"
                  "ClaudeCodeCloseAllDiffs"
                ];
                keys = mkLuaInline ''
                  {
                    { "<leader>a", nil, desc = "AI/Claude Code" },
                    { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
                    { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
                    { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
                    { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
                    { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
                    { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
                    { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
                    {
                      "<leader>as",
                      "<cmd>ClaudeCodeTreeAdd<cr>",
                      desc = "Add file",
                      ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw", "snacks_picker_list" },
                    },
                    -- Diff management
                    { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
                    { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
                  }
                '';
              };
            };
            copilot.enable = true;
          };
          coding = {
            blink.enable = true;
            yanky.enable = true;
          };
          dap.core.enable = true;
          editor.inc-rename.enable = true;
          formatting.prettier.enable = true;
          lang = {
            ansible.enable = true;
            clangd.enable = true;
            cmake.enable = true;
            docker.enable = true;
            git.enable = true;
            go.enable = true;
            helm.enable = true;
            json.enable = true;
            markdown.enable = true;
            nix.enable = true;
            python.enable = true;
            sql.enable = true;
            terraform.enable = true;
            typescript.enable = true;
            yaml.enable = true;
          };
          util = {
            project.enable = true;
            rest.enable = true;
            mini-hipatterns.enable = true;
          };
        };

        config = {
          options = ''
            function _G.current_tab()
              local home = vim.fn.expand("$HOME")
              local path = vim.fn.expand("%:p")
              if path:find("term://", 1, true) then
                path = path:gsub("term://(.-)//.*", "term://%1")
              end
              if path:find(home, 1, true) then
                path = path:gsub(home, "~"):gsub("([^/])[^/]+/", "%1/")
              end
              return path
            end

            vim.lsp.semantic_tokens.enable(false)

            vim.opt.mouse = ""
            vim.opt.clipboard = "unnamed"
            vim.opt.title = true
            vim.opt.titlestring = "nvim:%{luaeval('current_tab()')}"

            vim.g.lazyvim_json = vim.fn.stdpath("data") .. "/lazyvim.json"
            vim.g.root_spec = { ".git" }
            vim.g.loaded_perl_provider = 0
            vim.g.loaded_ruby_provider = 0

            -- lazyvim-nix generates the lazy.nvim setup, so the old
            -- performance.rtp.disabled_plugins list cannot be passed there;
            -- its upstream starter already skips gzip/tar/zip/tohtml/tutor
            vim.g.loaded_netrw = 1
            vim.g.loaded_netrwPlugin = 1
            vim.g.loaded_matchit = 1
            vim.g.loaded_matchparen = 1
            vim.g.loaded_remote_plugins = 1
            vim.g.loaded_spellfile_plugin = 1
          '';

          keymaps = ''
            vim.keymap.set({ "n", "v" }, "y", [["+y]], { desc = "Yank to clipboard" })
            vim.keymap.set({ "n", "v" }, "d", [["_d]], { desc = "Delete w/o yank" })
          '';
        };

        plugins = {
          colorscheme = lazyConfig [
            {
              plugin = "LazyVim/LazyVim";
            }
            {
              plugin = "folke/tokyonight.nvim";
              opts = {
                transparent = true;
                styles = {
                  sidebars = "transparent";
                  floats = "transparent";
                };
              };
            }
          ];

          editor = lazyConfig [
            {
              plugin = "MeanderingProgrammer/render-markdown.nvim";
              opts.latex.enabled = false;
            }
            {
              plugin = "snacks.nvim";
              opts.image.enabled = false;
            }
            {
              plugin = "neovim/nvim-lspconfig";
              dependencies = [ ];
            }
          ];

          completion = lazyConfig {
            plugin = "saghen/blink.cmp";
            dependencies = [
              (mkLuaInline (lazyPlugin {
                plugin = "Kaiser-Yang/blink-cmp-avante";
                dir = "${pkgs.vimPlugins.blink-cmp-avante}";
              }))
            ];
            opts.sources = {
              default = [
                "avante"
                "orgmode"
              ];
              per_filetype.org = [ "orgmode" ];
              providers = {
                orgmode = {
                  name = "Orgmode";
                  module = "orgmode.org.autocompletion.blink";
                  fallbacks = [ "buffer" ];
                };
                avante = {
                  module = "blink-cmp-avante";
                  name = "Avante";
                };
              };
            };
          };

          # `dir` takes the plugin from nixpkgs instead of lazy.nvim cloning it at runtime
          orgmode = lazyConfig {
            plugin = "nvim-orgmode/orgmode";
            dir = "${pkgs.vimPlugins.orgmode}";
            event = "VeryLazy";
            ft = [ "org" ];
            opts = {
              org_agenda_files = "~/orgmode/**/*";
              org_default_notes_file = "~/orgmode/refile.org";
              win_split_mode = "float";
              mappings.org.org_toggle_checkbox = "<Leader>oic";
            };
          };

          presence = lazyConfig {
            plugin = "andweeb/presence.nvim";
            dir = "${pkgs.vimPlugins.presence-nvim}";
            opts = {
              auto_update = true;
              neovim_image_text = "uмoр пoʎ ʇǝl ɐuuoƃ ɹǝлǝu 'dп пoʎ ǝлıƃ ɐuuoƃ ɹǝлǝu";
              main_image = "neovim";
              debounce_timeout = 10;
              enable_line_number = false;
              blacklist = [ ];
              buttons = false;
              file_assets = [ ];
              show_time = true;

              editing_text = "Editing %s";
              file_explorer_text = "Browsing %s";
              git_commit_text = "Committing changes";
              plugin_manager_text = "Managing plugins";
              reading_text = "Reading %s";
              workspace_text = "Working on %s";
              line_number_text = "Line %s out of %s";
            };
          };

          nixpkgs = lazyConfig [
            {
              plugin = "fang2hou/blink-copilot";
              dir = "${pkgs.vimPlugins.blink-copilot}";
            }
            {
              plugin = "gbprod/yanky.nvim";
              dir = "${pkgs.vimPlugins.yanky-nvim}";
            }
            {
              plugin = "leoluz/nvim-dap-go";
              dir = "${pkgs.vimPlugins.nvim-dap-go}";
            }
            {
              plugin = "mfussenegger/nvim-dap-python";
              dir = "${pkgs.vimPlugins.nvim-dap-python}";
            }
            {
              plugin = "mistweaverco/kulala.nvim";
              dir = "${pkgs.vimPlugins.kulala-nvim}";
            }
            {
              plugin = "nvim-neotest/nvim-nio";
              dir = "${pkgs.vimPlugins.nvim-nio}";
            }
            {
              plugin = "rafamadriz/friendly-snippets";
              dir = "${pkgs.vimPlugins.friendly-snippets}";
            }
            {
              plugin = "theHamsta/nvim-dap-virtual-text";
              dir = "${pkgs.vimPlugins.nvim-dap-virtual-text}";
            }
          ];
        };

        treesitterParsers = with pkgs.vimPlugins.nvim-treesitter-parsers; [
          fish
          graphql
          http
        ];

        extraPackages = with pkgs; [
          # ansible-language-server
          gopls
          helm-ls
          marksman-bin
          nil
          dockerfile-language-server
          pyright
          ruff
          statix
          lua-language-server
          terraform-ls
          vscode-langservers-extracted
          vtsls
          yaml-language-server

          # tools
          uv
          fd
          fzf
          gitMinimal
          lazygit
          lua51Packages.lua
          lua51Packages.luarocks
          nodejs
          ripgrep
          tree-sitter

          # linters
          gofumpt
          hadolint-bin
          markdownlint-cli2
          nixfmt
          prettier
          shfmt
          stylua
        ];
      };
    };
  };
}

# {
#   lib,
#   config,
#   pkgs,
#   ...
# }:
# let
#   inherit (lib.modules) mkIf;
# in
# {
#   config = mkIf config.garden.profiles.workstation.enable {
#     home = {
#       sessionVariables = {
#         FZF_DEFAULT_OPTS = "--cycle --border --height=90% --preview-window=wrap --marker=\"*\"";
#         MANPAGER = "nvim +Man!";
#       };
#     };
#
#     programs = {
#       claude-code.enable = true;
#       neovim = {
#         enable = true;
#         withRuby = false;
#         withPython3 = false;
#         extraPackages = with pkgs; [
#           # ansible-language-server
#           gopls
#           helm-ls
#           marksman-bin
#           nil
#           dockerfile-language-server
#           pyright
#           ruff
#           statix
#           lua-language-server
#           terraform-ls
#           vscode-langservers-extracted
#           vtsls
#           yaml-language-server
#
#           # tools
#           uv
#           fd
#           fzf
#           gitMinimal
#           lazygit
#           lua51Packages.lua
#           lua51Packages.luarocks
#           nodejs
#           ripgrep
#           tree-sitter
#
#           # linters
#           gofumpt
#           hadolint-bin
#           markdownlint-cli2
#           nixfmt
#           prettier
#           shfmt
#           stylua
#         ];
#       };
#     };
#
#     xdg.configFile = {
#       "nvim/init.lua".text = ''
#         require("config.lazy")
#       '';
#       "nvim/neoconf.json".text = ''
#         {
#           "neodev": {
#             "library": {
#               "enabled": true,
#               "plugins": true
#             }
#           },
#           "neoconf": {
#             "plugins": {
#               "lua_ls": {
#                 "enabled": true
#               }
#             }
#           }
#         }
#       '';
#       "nvim/lua/config/keymaps.lua".text = ''
#         vim.keymap.set({ "n", "v" }, "y", [["+y]], { desc = "Yank to clipboard" })
#         vim.keymap.set({ "n", "v" }, "d", [["_d]], { desc = "Delete w/o yank" })
#       '';
#       "nvim/lua/config/lazy.lua".text = ''
#         vim.g.lazyvim_json = vim.fn.stdpath("data") .. "/lazyvim.json"
#         local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
#         if not (vim.uv or vim.loop).fs_stat(lazypath) then
#           local lazyrepo = "https://github.com/folke/lazy.nvim.git"
#           local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
#           if vim.v.shell_error ~= 0 then
#             vim.api.nvim_echo({
#               { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
#               { out, "WarningMsg" },
#               { "\nPress any key to exit..." },
#             }, true, {})
#             vim.fn.getchar()
#             os.exit(1)
#           end
#         end
#         vim.opt.rtp:prepend(lazypath)
#
#         require("lazy").setup({
#           spec = {
#             { "LazyVim/LazyVim", import = "lazyvim.plugins" },
#             { import = "lazyvim.plugins.extras.ai.claudecode" },
#             { import = "lazyvim.plugins.extras.ai.copilot" },
#             { import = "lazyvim.plugins.extras.lang.typescript" },
#             { import = "lazyvim.plugins.extras.coding.blink" },
#             { import = "lazyvim.plugins.extras.coding.yanky" },
#             { import = "lazyvim.plugins.extras.dap.core" },
#             { import = "lazyvim.plugins.extras.editor.inc-rename" },
#             { import = "lazyvim.plugins.extras.formatting.prettier" },
#             { import = "lazyvim.plugins.extras.util.project" },
#             { import = "lazyvim.plugins.extras.util.rest" },
#             { import = "lazyvim.plugins.extras.lang.ansible" },
#             { import = "lazyvim.plugins.extras.lang.docker" },
#             { import = "lazyvim.plugins.extras.lang.git" },
#             { import = "lazyvim.plugins.extras.lang.go" },
#             { import = "lazyvim.plugins.extras.lang.helm" },
#             { import = "lazyvim.plugins.extras.lang.json" },
#             { import = "lazyvim.plugins.extras.lang.markdown" },
#             { import = "lazyvim.plugins.extras.lang.nix" },
#             { import = "lazyvim.plugins.extras.lang.python" },
#             { import = "lazyvim.plugins.extras.lang.terraform" },
#             { import = "lazyvim.plugins.extras.lang.typescript" },
#             { import = "lazyvim.plugins.extras.lang.yaml" },
#             { import = "plugins" },
#           },
#           lockfile = vim.fn.stdpath("data") .. "/lazy-lock.json",
#           defaults = {
#             lazy = false,
#             version = false, -- always use the latest git commit
#           },
#           install = { colorscheme = { "catppuccin" } },
#           checker = {
#             enabled = true, -- check for plugin updates periodically
#             notify = false, -- notify on update
#           }, -- automatically check for plugin updates
#           performance = {
#             rtp = {
#               disabled_plugins = {
#                 "2html_plugin",
#                 "bugreport",
#                 "compiler",
#                 "ftplugin",
#                 "fzf",
#                 "getscript",
#                 "getscriptPlugin",
#                 "gzip",
#                 "logipat",
#                 "matchit",
#                 "matchparen",
#                 "netrw",
#                 "netrwFileHandlers",
#                 "netrwPlugin",
#                 "netrwSettings",
#                 "optwin",
#                 "rplugin",
#                 "rrhelper",
#                 "spellfile_plugin",
#                 "synmenu",
#                 "syntax",
#                 "tar",
#                 "tarPlugin",
#                 "tohtml",
#                 "tutor",
#                 "vimball",
#                 "vimballPlugin",
#                 "zip",
#                 "zipPlugin",
#               },
#             },
#           },
#         })
#       '';
#       "nvim/lua/config/options.lua".text = ''
#         function _G.current_tab()
#           local home = vim.fn.expand("$HOME")
#           local path = vim.fn.expand("%:p")
#           if path:find("term://", 1, true) then
#             path = path:gsub("term://(.-)//.*", "term://%1")
#           end
#           if path:find(home, 1, true) then
#             path = path:gsub(home, "~"):gsub("([^/])[^/]+/", "%1/")
#           end
#           return path
#         end
#
#         vim.opt.mouse = ""
#         vim.opt.clipboard = "unnamed"
#         vim.g.root_spec = { ".git" }
#         vim.opt.title = true
#         vim.opt.titlestring = "nvim:%{luaeval('current_tab()')}"
#         vim.lsp.semantic_tokens.enable(false)
#
#         vim.g.loaded_perl_provider = 0
#         vim.g.loaded_ruby_provider = 0
#       '';
#       "nvim/lua/plugins/extra.lua".text = ''
#         -- https://github.com/rose-pine/neovim/blob/main/lua/rose-pine/palette.lua
#         local rose_pine = {
#           main = {
#             nc = "#16141f",
#             base = "#191724",
#             surface = "#1f1d2e",
#             overlay = "#26233a",
#             muted = "#6e6a86",
#             subtle = "#908caa",
#             text = "#e0def4",
#             love = "#eb6f92",
#             gold = "#f6c177",
#             rose = "#ebbcba",
#             pine = "#31748f",
#             foam = "#9ccfd8",
#             iris = "#c4a7e7",
#             leaf = "#95b1ac",
#             highlight_low = "#21202e",
#             highlight_med = "#403d52",
#             highlight_high = "#524f67",
#           },
#           moon = {
#             nc = "#1f1d30",
#             base = "#232136",
#             surface = "#2a273f",
#             overlay = "#393552",
#             muted = "#6e6a86",
#             subtle = "#908caa",
#             text = "#e0def4",
#             love = "#eb6f92",
#             gold = "#f6c177",
#             rose = "#ea9a97",
#             pine = "#3e8fb0",
#             foam = "#9ccfd8",
#             iris = "#c4a7e7",
#             leaf = "#95b1ac",
#             highlight_low = "#2a283e",
#             highlight_med = "#44415a",
#             highlight_high = "#56526e",
#           },
#           dawn = {
#             nc = "#f8f0e7",
#             base = "#faf4ed",
#             surface = "#fffaf3",
#             overlay = "#f2e9e1",
#             muted = "#9893a5",
#             subtle = "#797593",
#             text = "#464261",
#             love = "#b4637a",
#             gold = "#ea9d34",
#             rose = "#d7827e",
#             pine = "#286983",
#             foam = "#56949f",
#             iris = "#907aa9",
#             leaf = "#6d8f89",
#             highlight_low = "#f4ede8",
#             highlight_med = "#dfdad9",
#             highlight_high = "#cecacd",
#           },
#         }
#
#         -- Put Rose Pine colors into catppuccin palette slots, closest hue/role wins
#         local function to_catppuccin(p)
#           return {
#             rosewater = p.rose,
#             flamingo = p.rose,
#             pink = p.rose,
#             mauve = p.iris,
#             lavender = p.iris,
#             red = p.love,
#             maroon = p.love,
#             peach = p.gold,
#             yellow = p.gold,
#             green = p.leaf,
#             teal = p.foam,
#             sky = p.foam,
#             sapphire = p.foam,
#             blue = p.pine,
#             text = p.text,
#             subtext1 = p.subtle,
#             subtext0 = p.subtle,
#             overlay2 = p.subtle,
#             overlay1 = p.muted,
#             overlay0 = p.muted,
#             surface2 = p.highlight_high,
#             surface1 = p.highlight_med,
#             surface0 = p.overlay,
#             base = p.base,
#             mantle = p.surface,
#             crust = p.nc,
#           }
#         end
#
#         -- Catppuccin and Rose Pine assign colors to syntax differently, so remap syntax
#         -- groups to Rose Pine roles. Slots here: blue=pine, teal=foam, rosewater=rose,
#         -- yellow=gold, mauve=iris, red=love, overlay2=subtle, overlay1=muted
#         local function rose_pine_highlights(c)
#           local s = require("catppuccin").options.styles
#           return {
#             Keyword = { fg = c.blue, style = s.keywords },
#             Statement = { fg = c.blue, style = s.keywords },
#             Exception = { fg = c.blue, style = s.keywords },
#             Include = { fg = c.blue, style = s.keywords },
#             Conditional = { fg = c.blue, style = s.conditionals },
#             Repeat = { fg = c.blue, style = s.loops },
#             ["@keyword.function"] = { fg = c.blue, style = s.keywords },
#             ["@keyword.return"] = { fg = c.blue, style = s.keywords },
#             ["@keyword.export"] = { fg = c.blue, style = s.keywords },
#             ["@keyword.operator"] = { fg = c.overlay2, style = s.keywords },
#
#             Function = { fg = c.rosewater, style = s.functions },
#             ["@function.builtin"] = { fg = c.rosewater, style = s.functions },
#
#             String = { fg = c.yellow, style = s.strings },
#             ["@string.regexp"] = { fg = c.mauve, style = s.strings },
#             ["@string.escape"] = { fg = c.blue, style = s.strings },
#
#             Type = { fg = c.teal, style = s.types },
#             StorageClass = { fg = c.teal },
#             Structure = { fg = c.teal },
#             ["@type.builtin"] = { fg = c.teal, style = { "bold" } },
#             ["@constructor"] = { fg = c.teal },
#
#             Constant = { fg = c.yellow },
#             Number = { fg = c.yellow, style = s.numbers },
#             Boolean = { fg = c.rosewater, style = s.booleans },
#             ["@constant.builtin"] = { fg = c.yellow, style = { "bold" } },
#
#             Operator = { fg = c.overlay2, style = s.operators },
#             Identifier = { fg = c.text, style = s.variables },
#             ["@variable.parameter"] = { fg = c.mauve, style = { "italic" } },
#             ["@variable.member"] = { fg = c.teal },
#             ["@property"] = { fg = c.teal, style = s.properties },
#             ["@module"] = { fg = c.text },
#             ["@lsp.type.enumMember"] = { fg = c.mauve },
#
#             Special = { fg = c.teal },
#             Tag = { fg = c.teal },
#             ["@tag"] = { fg = c.teal },
#             Directory = { fg = c.teal, style = { "bold" } },
#             Title = { fg = c.teal, style = { "bold" } },
#             LineNr = { fg = c.overlay1 },
#             CursorLineNr = { fg = c.text, style = { "bold" } },
#
#             Added = { fg = c.teal },
#             Changed = { fg = c.rosewater },
#             GitSignsAdd = { fg = c.teal },
#             GitSignsChange = { fg = c.rosewater },
#             GitSignsDelete = { fg = c.red },
#           }
#         end
#
#         return {
#           { "mason-org/mason-lspconfig.nvim", enabled = false },
#           { "mason-org/mason.nvim", enabled = false },
#           { "jay-babu/mason-nvim-dap.nvim", enabled = false },
#           {
#             "coder/claudecode.nvim",
#             dependencies = { "folke/snacks.nvim" },
#             config = true,
#             -- `cmd` lets lazy.nvim create command stubs that load the plugin on first use,
#             -- so `:ClaudeCode` and friends work on a fresh start. Without it, a keys-only
#             -- spec defers loading until a <leader>a* mapping is pressed and the commands
#             -- would not exist yet.
#             cmd = {
#               "ClaudeCode",
#               "ClaudeCodeFocus",
#               "ClaudeCodeSelectModel",
#               "ClaudeCodeAdd",
#               "ClaudeCodeSend",
#               "ClaudeCodeTreeAdd",
#               "ClaudeCodeStatus",
#               "ClaudeCodeStart",
#               "ClaudeCodeStop",
#               "ClaudeCodeOpen",
#               "ClaudeCodeClose",
#               "ClaudeCodeDiffAccept",
#               "ClaudeCodeDiffDeny",
#               "ClaudeCodeCloseAllDiffs",
#             },
#             keys = {
#               { "<leader>a", nil, desc = "AI/Claude Code" },
#               { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
#               { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
#               { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
#               { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
#               { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
#               { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
#               { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
#               {
#                 "<leader>as",
#                 "<cmd>ClaudeCodeTreeAdd<cr>",
#                 desc = "Add file",
#                 ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw", "snacks_picker_list" },
#               },
#               -- Diff management
#               { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
#               { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
#             },
#           },
#           {
#             "MeanderingProgrammer/render-markdown.nvim",
#             opts = {
#               latex = {
#                 enabled = false,
#               },
#             },
#           },
#           {
#             "snacks.nvim",
#             opts = {
#               image = { enabled = false },
#             },
#           },
#           {
#             "saghen/blink.cmp",
#             dependencies = {
#               "Kaiser-Yang/blink-cmp-avante",
#             },
#             opts = {
#               sources = {
#                 default = { "avante", "orgmode" },
#                 per_filetype = {
#                   org = { "orgmode" },
#                 },
#                 providers = {
#                   orgmode = {
#                     name = "Orgmode",
#                     module = "orgmode.org.autocompletion.blink",
#                     fallbacks = { "buffer" },
#                   },
#                   avante = {
#                     module = "blink-cmp-avante",
#                     name = "Avante",
#                   },
#                 },
#               },
#             },
#           },
#           {
#             "nvim-orgmode/orgmode",
#             event = "VeryLazy",
#             ft = { "org" },
#             config = function()
#               require("orgmode").setup({
#                 org_agenda_files = "~/orgmode/**/*",
#                 org_default_notes_file = "~/orgmode/refile.org",
#                 win_split_mode = "float",
#                 mappings = {
#                   org = {
#                     org_toggle_checkbox = "<Leader>oic",
#                   },
#                 },
#               })
#             end,
#           },
#           {
#             "andweeb/presence.nvim",
#             opts = {
#               auto_update = true,
#               neovim_image_text = "uмoр пoʎ ʇǝl ɐuuoƃ ɹǝлǝu 'dп пoʎ ǝлıƃ ɐuuoƃ ɹǝлǝu",
#               main_image = "neovim",
#               log_level = nil,
#               debounce_timeout = 10,
#               enable_line_number = false,
#               blacklist = {},
#               buttons = false,
#               file_assets = {},
#               show_time = true,
#
#               editing_text = "Editing %s",
#               file_explorer_text = "Browsing %s",
#               git_commit_text = "Committing changes",
#               plugin_manager_text = "Managing plugins",
#               reading_text = "Reading %s",
#               workspace_text = "Working on %s",
#               line_number_text = "Line %s out of %s",
#             },
#           },
#           { "neovim/nvim-lspconfig", dependencies = {} },
#           {
#             "LazyVim/LazyVim",
#             opts = {
#               colorscheme = "catppuccin-nvim",
#             },
#           },
#           {
#             "catppuccin/nvim",
#             name = "catppuccin",
#             opts = {
#               flavour = "mocha",
#               background = { light = "latte", dark = "mocha" },
#               dim_inactive = {
#                 enabled = false,
#                 shade = "dark",
#                 percentage = 0.15,
#               },
#               float = {
#                 transparent = true,
#                 solid = false,
#               },
#               transparent_background = true,
#               term_colors = true,
#               compile_path = vim.fn.stdpath("cache") .. "/catppuccin",
#               color_overrides = {
#                 mocha = to_catppuccin(rose_pine.main),
#                 macchiato = to_catppuccin(rose_pine.moon),
#                 latte = to_catppuccin(rose_pine.dawn),
#               },
#               highlight_overrides = {
#                 all = rose_pine_highlights,
#               },
#               styles = {
#                 comments = { "italic" },
#                 properties = { "italic" },
#                 functions = { "italic", "bold" },
#                 keywords = { "italic" },
#                 operators = { "bold" },
#                 conditionals = { "bold" },
#                 loops = { "bold" },
#                 booleans = { "bold", "italic" },
#                 numbers = {},
#                 types = {},
#                 strings = {},
#                 variables = {},
#               },
#               auto_integrations = true,
#               integrations = {
#                 cmp = true,
#                 dap = { enabled = true, enable_ui = true },
#                 gitsigns = true,
#                 mini = true,
#                 native_lsp = {
#                   enabled = true,
#                   virtual_text = {
#                     errors = { "italic" },
#                     hints = { "italic" },
#                     warnings = { "italic" },
#                     information = { "italic" },
#                   },
#                   underlines = {
#                     errors = { "underline" },
#                     hints = { "underline" },
#                     warnings = { "underline" },
#                     information = { "underline" },
#                   },
#                 },
#                 navic = { enabled = true },
#                 noice = true,
#                 notify = true,
#                 semantic_tokens = false,
#                 snacks = {
#                   enabled = true,
#                 },
#                 symbols_outline = true,
#                 telescope = true,
#                 treesitter = true,
#                 which_key = true,
#               },
#             },
#           },
#           {
#             "nvim-treesitter/nvim-treesitter",
#             opts = function(_, opts)
#               vim.list_extend(opts.ensure_installed, {
#                 "bash",
#                 "cmake",
#                 "cpp",
#                 "dockerfile",
#                 "fish",
#                 "go",
#                 "gomod",
#                 "html",
#                 "javascript",
#                 "json",
#                 "lua",
#                 "markdown",
#                 "markdown_inline",
#                 "nix",
#                 "python",
#                 "regex",
#                 "sql",
#                 "tsx",
#                 "typescript",
#                 "vim",
#                 "yaml",
#               })
#             end,
#           },
#         }
#       '';
#     };
#   };
# }
