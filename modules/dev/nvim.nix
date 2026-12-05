#| # Neovim on both hosts
#|
#| I use native Lua so both hosts share editing habits without putting a Nix DSL
#| between me and Neovim. `my.nvim.full` gates the tools and Lua imports together: the
#| server doesn’t bootstrap plugins it can’t run, and the laptop gets the parsers,
#| formatters, and IDE extras.
#| I keep swap and backups under Neovim’s state directory so they don’t litter
#| repositories. Markdown folds use a synchronous heading scan and don’t wait for
#| Tree-sitter or Markview; Markdown options stay scoped to the buffer or window.
#|
#| - [ ] Rework the config using this
#|   [native Neovim configuration guide](https://robinwobin.dev/blog/neovim-native-configuration/)
#|   as a reference.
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

        # explicitly don't use any of the advertised DSLs or nix configs
        # I want less moving parts, and lua isn't really a problem
        xdg.configFile = {
          "nvim" = {
            source = ./nvim;
            recursive = true;
          };
          #| **Embedded payload** (L1 is the first line after the opening delimiter):
          #| - **L1:** Export `{ full = true|false }` as a real Lua boolean.
          #| This checks whether or not I ask for the full neovim config
          "nvim/lua/host.lua".text = ''
            return { full = ${lib.boolToString config.my.nvim.full} }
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

      #| **Embedded payload** (L1 is the first line after the opening delimiter):
      #| - **L1:** Open top-level Nickel record.
      #| - **L2:** Open `languages` table.
      #| - **L3:** Open `nu` language block.
      #| - **L4:** Match `.nu` files.
      #| - **L5:** Pinned `tree-sitter-nu` shared library.
      #| - **L6:** Pinned upstream Nushell formatting query.
      #| - **L7:** Close `nu` block.
      #| - **L8:** Open `html` language block.
      #| - **L9:** Match `.html` and `.htm` files.
      #| - **L10:** Two-space indentation.
      #| - **L11:** Compiled HTML parser from `topiary-html`.
      #| - **L12:** Open HTML `queries` table.
      #| - **L13:** Outer HTML formatting query.
      #| - **L14:** HTML injection query dispatching embedded CSS/JS/Flow/JSON blocks.
      #| - **L15:** Close HTML `queries` table.
      #| - **L16:** Close `html` block.
      #| - **L17:** Open standalone `css` block.
      #| - **L18:** Match `.css` files.
      #| - **L19:** Two-space indentation.
      #| - **L20:** Compiled CSS parser.
      #| - **L21:** Standalone CSS formatting query.
      #| - **L22:** Close `css` block.
      #| - **L23:** Open injection-only `"embedded-css"` block.
      #| - **L24:** No file extensions (invoked solely via HTML injections).
      #| - **L25:** Two-space indentation.
      #| - **L26:** Open grammar record for explicit symbol override.
      #| - **L27:** Reuse the compiled CSS parser.
      #| - **L28:** Explicit `tree_sitter_css` symbol (doesn't match `"embedded-css"`).
      #| - **L29:** Close grammar record.
      #| - **L30:** Embedded-CSS formatting query.
      #| - **L31:** Close `"embedded-css"` block.
      #| - **L32:** Open `javascript` block.
      #| - **L33:** Match `.js`, `.mjs`, and `.cjs` files.
      #| - **L34:** Two-space indentation.
      #| - **L35:** Compiled JavaScript parser.
      #| - **L36:** JavaScript formatting query.
      #| - **L37:** Close `javascript` block.
      #| - **L38:** Open injection-only `flow` block.
      #| - **L39:** No file extensions (invoked via injections).
      #| - **L40:** Two-space indentation.
      #| - **L41:** Open grammar record for explicit symbol override.
      #| - **L42:** Compiled Flow parser.
      #| - **L43:** Explicit `tree_sitter_tsx` symbol exported by this grammar.
      #| - **L44:** Close grammar record.
      #| - **L45:** Flow formatting query.
      #| - **L46:** Close `flow` block.
      #| - **L47:** Open `json` block.
      #| - **L48:** Match `.json` files.
      #| - **L49:** Two-space indentation.
      #| - **L50:** Compiled JSON parser.
      #| - **L51:** JSON formatting query.
      #| - **L52:** Close `json` block.
      #| - **L53:** Close `languages` table.
      #| - **L54:** Close top-level Nickel record.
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
