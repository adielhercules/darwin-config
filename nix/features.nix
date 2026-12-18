# `profile` ("personal" | "work") is passed by nix/darwin/default.nix both when
# this file is imported directly (lcars specialArgs) and as a darwin module, so
# a flag can be shared here yet enabled per profile.
{ pkgs, profile, ... }:
{
  lcars = {
    shell.fish = {
      enable = true;
      pkg = pkgs.fish; # Omit or override if needed
    };
    # "yabai" | "aerospace" | "spaceman" | "none". Spaceman is installed by
    # hand (Nix manages no WM for it); yabai and AeroSpace are disabled.
    wm.active = "spaceman";
    # Status-bar feature flags. `height` is the single source of truth shared
    # between sketchybar's drawn bar (nix/modules/home/sketchybar/
    # sketchybarrc.sh, via the BAR_HEIGHT env var) and yabai's top-of-screen
    # `external_bar` reservation (nix/modules/darwin/yabai/default.nix) —
    # changing it here updates both.
    bar = {
      sketchybar.enable = false; # false restores the native macOS menu bar
      height = 28;
    };
    # OpenCode v2, installed via the Homebrew tap anomalyco/tap/opencode-v2
    # instead of v1's `opencode` formula (the two share a binary name and
    # are mutually exclusive). See nix/options/opencode.nix.
    opencode2.enable = true;
    # herdr terminal session/agent-state manager + Copilot/OpenCode
    # integrations. See nix/options/herdr.nix and nix/modules/home/herdr.nix.
    herdr.enable = true;
    # omp (Oh My Pi) coding agent via Homebrew. See nix/options/omp.nix and
    # nix/modules/home/omp.nix.
    omp.enable = true;
    # Spoken "agent done / needs attention" notifications. Disabled for now.
    omp.voiceNotify.enable = false;
    # Rex init.lua with the `ask_user` action (agents ask questions in the Rex
    # app). See nix/options/rex.nix and nix/modules/home/rex.nix. Also gates
    # the leaf install (Homebrew, nix/darwin/profiles/defaults.nix).
    rex.enable = true;
    # Android Studio boots on a Nix JDK (STUDIO_JDK) instead of its bundled
    # JBR. See nix/options/studio-jdk.nix and nix/modules/home/studio-jdk.nix.
    # `package` must be JDK 21+ and must be set here because home modules read
    # this file directly (specialArgs).
    #
    # Enabled per profile (work only for now). The config below is shared; flip
    # the `personal` entry to deploy it there too.
    #
    # Corretto (prebuilt, nix/pkgs/corretto-jdk) instead of pkgs.zuluNN: the
    # Java4Shell fix (CVE-2026-114938) shipped 2026-11-17 in Corretto
    # 17.0.21.1.2 / 21.0.13.1.2 / 25.0.5.1.2, but nixpkgs Zulu is still on
    # 17.0.19 / 21.0.11 / 25.0.3. Switch back to pkgs.zuluNN once nixpkgs
    # ships fixed Zulu; until then bump the versions/hashes below by hand
    # (see the header of nix/pkgs/corretto-jdk/default.nix).
    studioJdk =
      let
        corretto = pkgs.callPackage ./pkgs/corretto-jdk { };
      in
      {
        enable =
          {
            work = true;
            personal = false;
          }
          .${profile};
        package = corretto {
          version = "25.0.5.1.2";
          hash = "sha256-uHETuhduasUsfosDCTccCI9+r24nZjwbNY7QBnmO0gk=";
        };
        # Gradle JDKs for per-project settings (.idea/gradle.xml). Stable
        # paths: ~/.local/share/jdk/gradle-<name>/Contents/Home. Not on PATH,
        # no global JAVA_HOME; devenv shells provide their own java.
        gradleJdks = {
          "17" = corretto {
            version = "17.0.21.1.2";
            hash = "sha256-2s+8Un4iwnpI9cWcPVvsCQi4LFrzLAeJSPJ+ZxuZDB4=";
          };
          "21" = corretto {
            version = "21.0.13.1.2";
            hash = "sha256-zpcO5ngrc7n7g62vHfaj2SYBB4ya3KHJBufVfJhNZwQ=";
          };
        };
      };
  };
}
