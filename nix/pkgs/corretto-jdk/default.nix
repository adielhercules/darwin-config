# Amazon Corretto, prebuilt macOS aarch64 JDK from Amazon's release host.
#
# Why this exists instead of `pkgs.corretto*`: nixpkgs builds Corretto from
# source and lags far behind (17.0.17 / 21.0.9 / 25.0.1 when Java4Shell,
# CVE-2026-114938, was fixed in 17.0.21.1.2 / 21.0.13.1.2 / 25.0.5.1.2), and
# nixpkgs Zulu/Temurin had no fixed build yet. Drop this once nixpkgs ships a
# fixed Zulu and go back to `pkgs.zuluNN`.
#
# The result is a flat JDK home (bin/java at the top), the same shape as
# `pkgs.zuluNN`, so modules/home/studio-jdk.nix wraps it unchanged.
#
# Bumping: set the new `version` (from corretto.aws/downloads/resources/<v>/)
# and refresh `hash`:
#   nix store prefetch-file --json --unpack \
#     https://corretto.aws/downloads/resources/<v>/amazon-corretto-<v>-macosx-aarch64.tar.gz
{
  lib,
  fetchzip,
  runCommandLocal,
}:
{ version, hash }:
let
  src = fetchzip {
    url = "https://corretto.aws/downloads/resources/${version}/amazon-corretto-${version}-macosx-aarch64.tar.gz";
    inherit hash;
  };
in
runCommandLocal "corretto-jdk-${version}"
  {
    inherit version;
    meta = {
      description = "Amazon Corretto JDK (prebuilt, macOS aarch64)";
      platforms = [ "aarch64-darwin" ];
      license = lib.licenses.gpl2Only;
    };
  }
  ''
    ln -s ${src}/Contents/Home $out
  ''
