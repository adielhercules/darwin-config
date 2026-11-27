# Lix requires experimental features to be explicitly enabled
nix_flags := "--extra-experimental-features 'nix-command flakes'"
darwin_rebuild := "/nix/var/nix/profiles/system/sw/bin/darwin-rebuild"

# Flake target — profile selection is automatic, based on the machine's
# hostname (see `hostProfiles` in nix/darwin/default.nix). No per-profile
# suffix is needed; darwin-rebuild resolves the matching
# darwinConfigurations attribute for the current hostname.
flake_target := "./nix"

# List all commands
[private]
default:
    @just --list --unsorted

#
# NixOS specific
#

# Standard deploy
[group('build')]
deploy:
    sudo {{ darwin_rebuild }} switch --flake {{ flake_target }} --impure

# Standard deploy with extended debug enabled
[group('build')]
verbose:
    sudo {{ darwin_rebuild }} switch --flake {{ flake_target }} --impure --show-trace --verbose

# Dry run. Makes it easy to catch errors without generating a new profile
[group('build')]
check:
    sudo {{ darwin_rebuild }} check --flake {{ flake_target }} --impure

# List all current available generations
[group('info')]
list:
    sudo /nix/var/nix/profiles/system/sw/bin/darwin-rebuild --list-generations

# Update brew. Remember to redeploy
[group('maintenance')]
update-brew:
    nix {{ nix_flags }} flake update homebrew-bundle --flake ./nix
    nix {{ nix_flags }} flake update homebrew-cask --flake ./nix
    nix {{ nix_flags }} flake update homebrew-core --flake ./nix
    nix {{ nix_flags }} flake update homebrew-xcodesorg --flake ./nix

# All steps for full sanitization - as far as Darwin allows
[group('cleanup')]
sanitize-all: check-git-status keep5 gc deploy
#
# Universal commands
#

# Loads up the current flake in the repl
[group('debug')]
repl:
    nix {{ nix_flags }} repl -f flake:nixpkgs

# Update flake lock file. Remember to redeploy
[group('maintenance')]
up:
    nix {{ nix_flags }} flake update --flake ./nix

# Update flake lock file, fixing unstable to the specified commit. Remember to redeploy. Look at: https://status.nixos.org/ for the current build status
[group('maintenance')]
up-unstable-to hash:
    nix {{ nix_flags }} flake lock --update-input nixpkgs-unstable --override-input nixpkgs-unstable github:nixos/nixpkgs/{{ hash }}?shallow=1 ./nix

# Check if git status is clean before deploying
[private]
check-git-status:
    #!/usr/bin/env bash
    changes=$(git status --porcelain | wc -l)
    if [ 0 -eq $changes ]; then
      exit 0
    else
      echo "Git status is not clean. Please commit or stash your changes before deploying."
      exit 1
    fi

# Commit after updating
[private]
update-commit:
    git add .
    git commit -m "chore: update dependencies"

# Update flake lock file, commit changes and redeploy
[group('maintenance')]
update: check-git-status up update-commit deploy update-comma

# Update comma index information
[group('maintenance')]
update-comma:
    #!/usr/bin/env bash
    filename="index-$(uname -m | sed 's/^arm64$/aarch64/')-$(uname | tr A-Z a-z)"
    mkdir -p ~/.cache/nix-index && cd ~/.cache/nix-index
    wget -q -N https://github.com/nix-community/nix-index-database/releases/latest/download/$filename
    ln -f $filename files

# Update Spaceman in place (pauses it first so parked windows return). For when Zscaler blocks Sparkle's *.r2.dev feed
[group('maintenance')]
update-spaceman:
    #!/usr/bin/env bash
    set -euo pipefail
    app=/Applications/Spaceman.app
    cli="$app/Contents/MacOS/spaceman"
    url=https://anoma.ly/spaceman/download/macos-arm64
    parked="$HOME/Library/Application Support/Spaceman/parked-windows.json"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    version() {
      /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$1/Contents/Info.plist"
      /usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$1/Contents/Info.plist"
    }

    # 1. Fetch, verify and unpack into a temp dir; nothing is touched yet.
    curl -fL "$url" -o "$tmp/Spaceman.zip"
    curl -fL "$url.sha256" -o "$tmp/Spaceman.zip.sha256"
    (cd "$tmp" && shasum -a 256 -c Spaceman.zip.sha256)
    ditto -x -k "$tmp/Spaceman.zip" "$tmp/new"
    codesign --verify --deep --strict "$tmp/new/Spaceman.app"

    if [ -d "$app" ] && [ "$(version "$app")" = "$(version "$tmp/new/Spaceman.app")" ]; then
      echo "Spaceman already up to date ($(version "$app" | head -1))."
      exit 0
    fi
    # --- apply ---

    # 2. Pause (restores parked windows) and confirm none are left before quitting.
    if pgrep -x spaceman-agent >/dev/null; then
      "$cli" ctl pause
      if [ -e "$parked" ] && [ "$(tr -d '[:space:]' < "$parked")" != "[]" ]; then
        "$cli" ctl resume
        echo "Windows still parked after pause; aborting. See $parked" >&2
        exit 1
      fi
      "$cli" ctl quit
      for _ in $(seq 1 20); do
        pgrep -x spaceman-agent >/dev/null || break
        sleep 0.5
      done
      if pgrep -x spaceman-agent >/dev/null; then
        echo "Spaceman did not quit; bundle left untouched." >&2
        exit 1
      fi
    fi

    # 3. Replace the bundle (rm + mv: ditto would merge into the old one).
    rm -rf "$app"
    mv "$tmp/new/Spaceman.app" "$app"
    open "$app"
    sleep 3
    "$app/Contents/MacOS/spaceman" ctl status || true
    echo "Updated to $(version "$app" | head -1). macOS may ask for Accessibility again."

# Optimises store usage
[group('maintenance')]
optimise:
    nix {{ nix_flags }} store optimise

# Shows a searcheable dependency tree
[group('info')]
tree:
    nix-tree

# Keep only 5 generations
[group('cleanup')]
keep5:
    sudo -H nix-env --profile /nix/var/nix/profiles/system --delete-generations +5

# Remove all generations older than 7 days
[group('cleanup')]
clean:
    sudo nix {{ nix_flags }} profile wipe-history --profile /nix/var/nix/profiles/system  --older-than 7d

# Reclaim unused space after removing older generations. This one is slow to run
[group('cleanup')]
gc:
    sudo nix {{ nix_flags }} store gc
    nix {{ nix_flags }} store gc
    @printf "\nRemember to run \"deploy\" again to remove old entries from the boot menu\n"

# Prune all other generations and reclaim their space
[confirm("This will remove all other generations. Are you sure?")]
[group('cleanup')]
prune:
    # garbage collect all unused nix store generations
    sudo nix-collect-garbage --delete-old
