{ config, pkgs, lib, ... }:
let
  nixfilesNvim = pkgs.vimUtils.buildVimPlugin {
    pname = "nixfiles-nvim";
    version = "2026-05-28";
    src = ./nvim;
    doCheck = false;
  };

  # Not in nixpkgs, unlike codediff.nvim which it builds on. review.nvim tracks
  # codediff's API closely, so run :checkhealth review after a nixpkgs bump.
  reviewNvim = pkgs.vimUtils.buildVimPlugin rec {
    pname = "review.nvim";
    version = "1.12.0";
    src = pkgs.fetchFromGitHub {
      owner = "georgeguimaraes";
      repo = "review.nvim";
      rev = "v${version}";
      sha256 = "1gnh426wch00mm03nzmmwdhmnarkdg975v1xv31z4jybkrr9nfj6";
    };
    # Reaches nvim transitively through codediff today; state it where it is required.
    dependencies = [ pkgs.vimPlugins.nui-nvim ];
    doCheck = false;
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
    terraform-ls
    tflint

    ansible-lint
    basedpyright
    dockerfile-language-server
    gopls
    jinja-lsp
    lua-language-server
    marksman
    nil
    ruff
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
    yamllint
  ];

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    # All configured plugins are pure Lua; the Ruby/Python remote-plugin hosts
    # only add a Ruby 3.4 + pynvim stack to the closure.
    withRuby = false;
    withPython3 = false;

    initLua = lib.mkBefore ''
      vim.cmd("packloadall")
    '';

    plugins = [
      {
        plugin = nixfilesNvim;
        type = "lua";
        config = luaRequire "nixfiles.options";
      }

      pkgs.vimPlugins.nvim-web-devicons

      {
        plugin = pkgs.vimPlugins.snacks-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.snacks";
      }

      {
        plugin = pkgs.vimPlugins.tokyonight-nvim;
        type = "lua";
        config = ''
          -- The palette crosses the nix->lua boundary here; modules/lib/colors.nix
          -- stays the single source.
          vim.g.nixfiles_colors = vim.json.decode([[${builtins.toJSON (import ../lib/colors.nix)}]])
          require('nixfiles.plugins.theme')
        '';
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
        plugin = pkgs.vimPlugins.gitsigns-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.gitsigns";
      }

      {
        plugin = pkgs.vimPlugins.codediff-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.codediff";
      }

      {
        plugin = reviewNvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.review";
      }

      {
        plugin = pkgs.vimPlugins.neogit;
        type = "lua";
        config = luaRequire "nixfiles.plugins.neogit";
      }

      {
        plugin = pkgs.vimPlugins.oil-nvim;
        type = "lua";
        config = luaRequire "nixfiles.plugins.oil";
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
        config = luaRequire "nixfiles.plugins.lsp";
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
