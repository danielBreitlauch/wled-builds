{ pkgs, lib, config, inputs, ... }:
{
  packages = with pkgs; [
    git
    gh
    nodejs # WLED's web UI is generated with npm during the build
  ];

  # Same Python as .github/workflows/build.yml. wled-build installs PlatformIO
  # into this venv, in the version that the WLED release pins.
  languages.python = {
    enable = true;
    version = "3.12";
    venv.enable = true;
  };

  # Keep the toolchains of this repo apart from ~/.platformio
  env.PLATFORMIO_CORE_DIR = "${config.devenv.state}/platformio";

  # Local counterpart of the "Build all environments" step in build.yml
  scripts.wled-build = {
    description = "wled-build [tag] [env...]: build the firmware (default: latest stable, all envs)";
    exec = ''
      set -euo pipefail
      cd "$DEVENV_ROOT"
      url=https://github.com/wled/WLED.git
      tag="''${1:-}"
      if [ -z "$tag" ]; then
        tag=$(git ls-remote --tags --refs "$url" | sed 's|.*refs/tags/||' \
          | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
      fi
      envs=()
      for e in "''${@:2}"; do envs+=(-e "$e"); done

      [ -d .wled/.git ] || git init -q .wled
      git -C .wled fetch -q --depth 1 "$url" "refs/tags/$tag:refs/tags/$tag"
      git -C .wled checkout -qf "$tag"
      git -C .wled clean -fdq usermods # drop usermods copied by an earlier run
      cp platformio_override.ini .wled/
      if [ -d usermods ]; then cp -R usermods/. .wled/usermods/; fi

      # WLED reports this repo to Home Assistant as its update source
      git -C .wled remote remove origin 2>/dev/null || true
      if repo=$(git remote get-url origin 2>/dev/null); then
        git -C .wled remote add origin "$repo"
      else
        echo "Warning: this repo has no 'origin' yet, so the firmware won't name it as its update source." >&2
      fi

      cd .wled
      # WLED copies a firmware to build_output/release only when it builds it. Drop
      # the old ones and the build cache (WLED's default is ~/.buildcache), or
      # unchanged environments would be missing there.
      export PLATFORMIO_BUILD_CACHE_DIR="$PWD/.pio/cache"
      rm -rf build_output/release .pio/build/*/firmware.bin "$PLATFORMIO_BUILD_CACHE_DIR"
      npm ci
      pip install -q -r requirements.txt
      echo "Building WLED $tag"
      pio run "''${envs[@]}"
      ls -l "$PWD"/build_output/release
    '';
  };
}
