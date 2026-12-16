{
  inputs,
  ...
}:
{
  imports = [
    inputs.devshell.flakeModule
    inputs.treefmt-nix.flakeModule
  ];

  perSystem =
    { pkgs, lib, ... }:
    let
      pythonEnv = pkgs.python3.withPackages (ps: [ ps.pytest ]);
    in
    {
      # What the harness runs: the Python package, pytest, and the gh CLI.
      devshells.default = {
        name = "nix-github-actions-cache-bench";
        packages = [
          pkgs.gh
          pythonEnv
        ];
        # One tool, `cache_bench.bench`, runs on the working tree, so it reads
        # the checkout's workflows/ and fixtures/ and writes build/, logs/
        # and results/ there.
        commands = [
          # bench
          {
            category = "bench";
            name = "bench";
            help = "render, publish, run lanes, salt, purge, measure and score (bench --help)";
            command = ''PYTHONPATH="$PRJ_ROOT/src''${PYTHONPATH:+:$PYTHONPATH}" exec python3 -m cache_bench.bench "$@"'';
          }
        ];
      };

      # The package's unit tests (tests/, run under pytest). They read
      # the workflow templates and round 1's results, and need no
      # network, gh or nix.
      checks.tests =
        pkgs.runCommand "nix-github-actions-cache-bench-tests"
          {
            src = lib.fileset.toSource {
              root = ../.;
              fileset = lib.fileset.unions [
                ../pyproject.toml
                ../src
                ../scripts
                ../tests
                ../workflows
                ../results
              ];
            };
            nativeBuildInputs = [ pythonEnv ];
          }
          ''
            cd "$src"
            PYTHONDONTWRITEBYTECODE=1 pytest -p no:cacheprovider
            touch "$out"
          '';

      # `nix fmt` formats, and `nix flake check` fails on unformatted
      # files. The workflow templates carry `@...@` placeholders and
      # `#@section` markers no YAML formatter keeps, and results/ is data.
      treefmt = {
        projectRootFile = "flake.nix";
        programs.nixfmt.enable = true;
        programs.ruff-format.enable = true;
        programs.shfmt.enable = true;
        settings.global.excludes = [
          "workflows/*"
          "results/*"
        ];
      };
    };
}
