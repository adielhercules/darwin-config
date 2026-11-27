# Spaceman (https://anoma.ly/spaceman/): not packaged in nixpkgs or Homebrew,
# so when it is the active WM (nix/options/wm.nix) this installs the latest
# signed build into /Applications on activation if it is missing. An existing
# install is never touched: Spaceman updates itself via Sparkle.
#
# The download is checked against the .sha256 published next to it. It is not
# pinned, so the build is not reproducible: whatever the site serves at
# activation time is installed. A failure (offline, checksum mismatch, no write
# access to /Applications) warns and carries on rather than failing the whole
# switch; the next activation retries.
#
# The app is not launched here. First run needs the setup tour and an
# Accessibility grant (System Settings > Privacy & Security), so open it once
# by hand. Disable yabai/AeroSpace before starting it (nix/options/wm.nix).
{
  lib,
  lcars,
  pkgs,
  ...
}:
lib.mkIf (lcars.wm.active == "spaceman") {
  home.activation.installSpaceman = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    SPACEMAN_APP="/Applications/Spaceman.app"
    SPACEMAN_URL="https://anoma.ly/spaceman/download/macos-arm64"

    if [ ! -d "$SPACEMAN_APP" ]; then
      SPACEMAN_TMP="$(/usr/bin/mktemp -d)"
      if ${pkgs.curl}/bin/curl -fsSL "$SPACEMAN_URL" -o "$SPACEMAN_TMP/Spaceman.zip" \
        && ${pkgs.curl}/bin/curl -fsSL "$SPACEMAN_URL.sha256" -o "$SPACEMAN_TMP/Spaceman.sha256" \
        && [ "$(/usr/bin/shasum -a 256 "$SPACEMAN_TMP/Spaceman.zip" | /usr/bin/cut -d' ' -f1)" \
             = "$(/usr/bin/cut -d' ' -f1 "$SPACEMAN_TMP/Spaceman.sha256")" ]; then
        run /usr/bin/ditto -x -k "$SPACEMAN_TMP/Spaceman.zip" /Applications \
          || warnEcho "Spaceman: could not extract into /Applications"
      else
        warnEcho "Spaceman: download or checksum verification failed; not installed"
      fi
      /bin/rm -rf "$SPACEMAN_TMP"
    fi
  '';
}
