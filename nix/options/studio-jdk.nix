{ lib, pkgs, ... }:
{
  options.lcars.studioJdk = lib.mkOption {
    type = lib.types.submodule {
      options = {
        enable = lib.mkEnableOption "Run Android Studio on a Nix-provided JDK";
        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.zulu25;
          description = "JDK package Android Studio boots on (must be JDK 21+; flat JDK home, bin/java at top).";
        };
        gradleJdks = lib.mkOption {
          type = lib.types.attrsOf lib.types.package;
          default = { };
          example = lib.literalExpression ''{ "17" = pkgs.zulu17; }'';
          description = ''
            JDKs for Studio's per-project "Gradle JDK" setting. Each entry
            `<name> = <pkg>` is exposed at ~/.local/share/jdk/gradle-<name>
            (macOS bundle layout; JAVA_HOME is `<that path>/Contents/Home`).
            Never exported globally or added to PATH.
          '';
        };
      };
    };
    default = {
      enable = false;
      package = pkgs.zulu25;
      gradleJdks = { };
    };
    description = "Android Studio boot-runtime override options for LCARS.";
  };
}
