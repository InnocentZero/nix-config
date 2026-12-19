#| # Neovim on both hosts
#|
#| Use native Lua so both hosts share editing habits without putting a Nix DSL
#| between me and Neovim. `my.nvim.full` gates the tools and Lua imports together: the
#| server doesn’t bootstrap plugins it can’t run, and the laptop gets the parsers,
#| formatters, and IDE extras.
#| I keep swap and backups under Neovim’s state directory so they don’t litter
#| repositories. Markdown folds use a synchronous heading scan and don’t wait for
#| Tree-sitter or Markview; Markdown options stay scoped to the buffer or window.
#|
#| - [ ] Rework the config using this
#|   [native Neovim configuration guide](https://robinwobin.dev/blog/neovim-native-configuration/)
#|   as a reference. (maybe not tbh, don't get much)
#|
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  #| ## Nushell formatting
  #| Build a matching Tree-sitter grammar with nixpkgs and load pinned upstream
  #| queries from the store. Update and test the pair together: mismatched queries
  #| can reference missing nodes, and evaluation should not need to build anything.
  #|
  topiaryNuSrc = pkgs.fetchFromGitHub {
    owner = "blindFS";
    repo = "topiary-nushell";
    rev = "b187defff76caaea7c95614047c1779a675df0f6";
    hash = "sha256-a9yWF75XPll2EYGE0LEDByFCcLUC+DmgfRToqTUNi60=";
  };

  nuGrammar = pkgs.tree-sitter.buildGrammar {
    language = "nu";
    version = "d694570aa26b53d0d642460a0430e8aa07dcbea0";
    src = pkgs.fetchFromGitHub {
      owner = "nushell";
      repo = "tree-sitter-nu";
      rev = "d694570aa26b53d0d642460a0430e8aa07dcbea0";
      hash = "sha256-eWHAcV8bPCnL9y4PtPn6cJRylGQ2KMxCUoUGwDVigkg=";
    };
  };

  #| ## Web formatting
  #| Pin parser C sources and queries together. The explicit injection names let
  #| embedded CSS reuse its parser and Flow use the TSX parser. Test standalone files
  #| and mixed HTML before updating the pin.
  #|
  topiaryHtmlRev = "7d91dfe21a46cb30405d9cbf913a8c3ca138fa45";
  topiaryHtmlSrc = pkgs.fetchFromGitHub {
    owner = "InnocentZero";
    repo = "topiary-html";
    rev = topiaryHtmlRev;
    hash = "sha256-w7fxENKp+ZHC5f3vONAa7WTUldfPtzx8+b2ur/MkRoQ=";
  };

  mkTopiaryHtmlGrammar =
    language: location:
    pkgs.tree-sitter.buildGrammar {
      inherit language location;
      version = topiaryHtmlRev;
      src = topiaryHtmlSrc;
    };

  htmlGrammar = mkTopiaryHtmlGrammar "html" "parser";
  cssGrammar = mkTopiaryHtmlGrammar "css" "parser/css";
  jsGrammar = mkTopiaryHtmlGrammar "javascript" "parser/javascript";
  flowGrammar = mkTopiaryHtmlGrammar "flow" "parser/flow";
  jsonGrammar = mkTopiaryHtmlGrammar "json" "parser/json";
in
{
  #| Keep Lua imports and runtime packages on the same side of this toggle.
  options.my.nvim.full = lib.mkEnableOption "full Neovim IDE features";

  config = lib.mkMerge [
    {
      environment.systemPackages = [ pkgs.neovim ];

      userconfig = {
        home.sessionVariables.EDITOR = "nvim";

        #| explicitly don't use any of the advertised DSLs or nix configs
        #| I want less moving parts, and lua isn't really a problem
        xdg.configFile = {
          "nvim" = {
            source = ./nvim;
            recursive = true;
          };
          "nvim/lua/host.lua".text = ''
            vim.g.nvim_full = ${lib.boolToString config.my.nvim.full}
          '';
        };
      };
    }

    (lib.mkIf config.my.nvim.full {
      environment.systemPackages = with pkgs; [
        stylua
        stdenv.cc
        tree-sitter
        topiary
        #| Reuse the host package set instead of evaluating another nixpkgs.
        (inputs.topiary-markdown.lib.mkPackage pkgs)
        nixfmt
      ];

      userconfig.xdg.configFile."topiary/languages.ncl".text = ''
        {
          languages = {
            nu = {
              extensions = ["nu"],
              grammar.source.path = "${nuGrammar}/parser",
              queries.formatting.source.path = "${topiaryNuSrc}/queries/nu.scm",
            },
            html = {
              extensions = ["html", "htm"],
              indent = "  ",
              grammar.source.path = "${htmlGrammar}/parser",
              queries = {
                formatting.source.path = "${topiaryHtmlSrc}/queries/html/formatting.scm",
                injections.source.path = "${topiaryHtmlSrc}/queries/html/injections.scm",
              },
            },
            css = {
              extensions = ["css"],
              indent = "  ",
              grammar.source.path = "${cssGrammar}/parser",
              queries.formatting.source.path = "${topiaryHtmlSrc}/queries/css/formatting.scm",
            },
            "embedded-css" = {
              extensions = [],
              indent = "  ",
              grammar = {
                source.path = "${cssGrammar}/parser",
                symbol = "tree_sitter_css",
              },
              queries.formatting.source.path = "${topiaryHtmlSrc}/queries/embedded-css/formatting.scm",
            },
            javascript = {
              extensions = ["js", "mjs", "cjs"],
              indent = "  ",
              grammar.source.path = "${jsGrammar}/parser",
              queries.formatting.source.path = "${topiaryHtmlSrc}/queries/javascript/formatting.scm",
            },
            flow = {
              extensions = [],
              indent = "  ",
              grammar = {
                source.path = "${flowGrammar}/parser",
                symbol = "tree_sitter_tsx",
              },
              queries.formatting.source.path = "${topiaryHtmlSrc}/queries/flow/formatting.scm",
            },
            json = {
              extensions = ["json"],
              indent = "  ",
              grammar.source.path = "${jsonGrammar}/parser",
              queries.formatting.source.path = "${topiaryHtmlSrc}/queries/json/formatting.scm",
            },
          },
        }
      '';
    })
  ];
}
