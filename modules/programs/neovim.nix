{ config, pkgs, pkgsUnstable, lib, ... }:
let
  nixfilesNvim = pkgs.vimUtils.buildVimPlugin {
    pname = "nixfiles-nvim";
    version = "2026-05-28";
    src = ./nvim;
    doCheck = false;
  };

  codexNvimSrc = pkgs.fetchFromGitHub {
    owner = "ishiooon";
    repo = "codex.nvim";
    rev = "939598b8eee9efa050d0c0767c2991388b0324bd";
    sha256 = "1rqjy6l9s7wdkhcnx34297szhwdym8sjyzpy5n2l6fk9csv4jgvw";
  };

  codexNvim = pkgs.vimUtils.buildVimPlugin {
    pname = "codex.nvim";
    version = "2026-05-13";

    src = pkgs.lib.cleanSourceWith {
      src = codexNvimSrc;
      filter = path: _:
        let
          rel = pkgs.lib.removePrefix "${codexNvimSrc}/" (toString path);
        in
          !(pkgs.lib.hasPrefix "fixtures/" rel || pkgs.lib.hasPrefix "tests/" rel);
    };
  };

  # nixpkgs currently fetches this revision from Codeberg, which returns 403.
  # The GitHub repository is an official mirror with the same Git objects.
  nvimLint = pkgs.vimPlugins.nvim-lint.overrideAttrs (old: {
    src = old.src.override {
      url = "https://github.com/mfussenegger/nvim-lint.git";
    };
  });

  luaRequire = module: ''
    require('${module}')
  '';
in
{
  home.packages = with pkgs; [
    opentofu
    terraform-ls
    tflint
    tfsec

    ansible-language-server
    ansible-lint
    basedpyright
    dockerfile-language-server
    gopls
    jinja-lsp
    ltex-ls
    lua-language-server
    marksman
    nil
    ruff
    rust-analyzer
    taplo
    typescript-language-server
    yaml-language-server

    hadolint
    markdownlint-cli2
    nixpkgs-fmt
    prettierd
    shellcheck
    shfmt
    stylua
    tree-sitter
    yamllint
  ];

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withRuby = true;
    withPython3 = true;
    extraPackages = [ pkgs.tree-sitter ];

    initLua = lib.mkBefore ''
      vim.opt.packpath:prepend(vim.fn.stdpath("data") .. "/site")
      vim.cmd("packloadall")
    '';

    plugins = [
      {
        plugin = nixfilesNvim;
        type = "lua";
        config = luaRequire "nixfiles.options";
      }

      pkgs.vimPlugins.nvim-web-devicons
      pkgs.vimPlugins.mini-icons
      pkgs.vimPlugins.plenary-nvim

      {
        plugin = pkgs.vimPlugins.snacks-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.snacks";
      }

      {
        plugin = pkgs.vimPlugins.tokyonight-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.theme";
      }

      {
        plugin = pkgs.vimPlugins.lualine-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.lualine";
      }

      {
        plugin = pkgs.vimPlugins.nvim-treesitter.withPlugins (treesitter: with treesitter; [
          bash
          css
          dockerfile
          gitignore
          go
          gomod
          html
          ini
          javascript
          jinja
          json
          lua
          markdown
          markdown_inline
          nix
          python
          rust
          terraform
          toml
          tsx
          typescript
          vim
          yaml
        ]);
        type = "lua";
        config = luaRequire "nixfiles.plugins.treesitter";
      }

      {
        plugin = pkgs.vimPlugins.rainbow-delimiters-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.rainbow";
      }

      {
        plugin = pkgs.vimPlugins.gitsigns-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.gitsigns";
      }

      {
        plugin = pkgs.vimPlugins.diffview-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.diffview";
      }

      {
        plugin = pkgs.vimPlugins.neogit;
        type = "lua";
        config = luaRequire "nixfiles.plugins.neogit";
      }

      {
        plugin = pkgs.vimPlugins.flash-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.flash";
      }

      {
        plugin = pkgs.vimPlugins.oil-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.oil";
      }

      {
        plugin = pkgs.vimPlugins.comment-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.comment";
      }

      {
        plugin = pkgs.vimPlugins.which-key-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.which-key";
      }

      {
        plugin = pkgs.vimPlugins.trouble-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.trouble";
      }

      {
        plugin = pkgs.vimPlugins.todo-comments-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.todo-comments";
      }

      {
        plugin = pkgs.vimPlugins.render-markdown-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.render-markdown";
      }

      {
        plugin = pkgs.vimPlugins.blink-cmp;
        type = "lua";
        config = luaRequire "nixfiles.plugins.completion";
      }

      pkgs.vimPlugins.SchemaStore-nvim

      {
        plugin = pkgs.vimPlugins.nvim-lspconfig;
        type = "lua";
        config = ''
          vim.g.nixfiles_ltex_cmd = '${pkgs.ltex-ls}/bin/ltex-ls'
          require('nixfiles.plugins.lsp')
        '';
      }

      {
        plugin = pkgs.vimPlugins.conform-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.format";
      }

      {
        plugin = nvimLint;
        type = "lua";
        config = luaRequire "nixfiles.plugins.lint";
      }

      {
        plugin = codexNvim;
        type = "lua";
        config = ''
          vim.g.nixfiles_codex_cmd = '${pkgsUnstable.codex}/bin/codex'
          require('nixfiles.plugins.codex')
        '';
      }

      {
        plugin = pkgs.vimPlugins.claudecode-nvim;
        type = "lua";
        config = ''
          vim.g.nixfiles_claude_cmd = '${config.programs.claude-code.finalPackage}/bin/claude'
          require('nixfiles.plugins.claudecode')
        '';
      }
    ];
  };
}
