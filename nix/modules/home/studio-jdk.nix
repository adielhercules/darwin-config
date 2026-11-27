# Boot Android Studio on a Nix-provided JDK instead of its bundled JBR
# (Contents/jbr), so no non-Nix Java needs to stay on the machine.
#
# Studio's native launcher (Contents/MacOS/studio) resolves its runtime in
# this order: [1] product-specific env var (`<envVarBaseName>_JDK`, i.e.
# STUDIO_JDK — envVarBaseName comes from Contents/Resources/product-info.json),
# [2] `studio.jdk` in the per-version config dir, [3] the bundled Contents/jbr,
# [4] JDK_HOME. The env var wins over everything, and unlike studio.jdk it
# does not depend on the version-suffixed config dir (AndroidStudio2026.2.2),
# which changes every release.
#
# Why zulu and not `pkgs.jetbrains.jdk` (the real JBR): nixpkgs marks the JBR
# `broken` on Darwin (pkgs/development/compilers/jetbrains-jdk/common.nix),
# so it neither substitutes nor builds there. Plain OpenJDK lacks JCEF and
# the JBR patches, so embedded-browser panels may not work.
#
# Layout: on macOS the launcher appends `Contents/Home` to STUDIO_JDK and
# requires `Contents/Home/bin/java` there (a flat JDK home fails and silently
# falls back to the bundled JBR). `bundle` below wraps any JDK in that shape.
#
# Store-path stability: the JDK's store path embeds a hash that changes on
# every update, so everything points at a fixed symlink instead, re-pointed
# by home-manager on each deploy.
{
  config,
  lib,
  pkgs,
  lcars,
  ...
}:
let
  cfg = lcars.studioJdk;
  bundle =
    name: jdk:
    pkgs.runCommandLocal "${name}-bundle" { } ''
      mkdir -p $out/Contents
      ln -s ${jdk} $out/Contents/Home
    '';
  jdkHome = "${config.home.homeDirectory}/.local/share/jdk/studio";
in
lib.mkIf cfg.enable {
  home = {
    # Studio's own runtime, plus the Gradle JDKs (same bundle layout). The
    # Gradle JDKs are only symlinks: no env var, no PATH entry.
    file = {
      ".local/share/jdk/studio".source = bundle "studio-jdk" cfg.package;
    }
    // lib.mapAttrs' (
      name: jdk:
      lib.nameValuePair ".local/share/jdk/gradle-${name}" {
        source = bundle "gradle-jdk-${name}" jdk;
      }
    ) cfg.gradleJdks;

    # Shell launches (fish/bash/zsh), e.g. the devenv `studio` scripts.
    sessionVariables.STUDIO_JDK = jdkHome;
  };

  # GUI launches (Finder/Dock/Spotlight/Toolbox) don't see shell env; they
  # inherit launchd's per-user environment. RunAtLoad covers every login and
  # the initial load on deploy.
  launchd.agents.studio-jdk-env = {
    enable = true;
    config = {
      ProgramArguments = [
        "/bin/launchctl"
        "setenv"
        "STUDIO_JDK"
        jdkHome
      ];
      RunAtLoad = true;
    };
  };
}
