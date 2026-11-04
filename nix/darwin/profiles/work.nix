# Work-only additions. Appends to profiles/defaults.nix — never repeats
# shared entries.
#
# Also conditionally imports an external, non-committed secrets file for
# corporate certificates / proxy / VPN settings. See work.nix.example for
# the expected shape, and the comment below for the auto-discovery
# convention.
{ lib, username, ... }:
let
  # Derived from the dynamically resolved `username` (see darwin/default.nix)
  # rather than a hardcoded literal, so this works for any user/machine.
  secretsDir = "/Users/${username}/.config/darwin-secrets";
  secretsFile = "${secretsDir}/work.nix";
  hasSecrets = builtins.pathExists secretsFile;

  # Auto-discover any .crt/.pem files dropped into the same directory and
  # feed them into security.pki.certificateFiles — no per-file registration
  # needed in this repo, just place the file and rebuild.
  #
  # To add secrets/certs:
  #   1. mkdir -p ~/.config/darwin-secrets
  #   2. Copy your real work.nix (see work.nix.example for the shape) into
  #      that directory.
  #   3. Drop any corporate .crt/.pem certificate files into the same
  #      directory — they are picked up automatically, no Nix changes needed.
  #   4. Re-run `darwin-rebuild switch --flake ".#work" --impure`.
  certFiles =
    if builtins.pathExists secretsDir then
      map (name: "${secretsDir}/${name}") (
        builtins.attrNames (
          lib.filterAttrs (
            name: type: type == "regular" && (lib.hasSuffix ".crt" name || lib.hasSuffix ".pem" name)
          ) (builtins.readDir secretsDir)
        )
      )
    else
      [ ];

  caBundle = "/etc/ssl/certs/ca-certificates.crt";
in
{
  homebrew.casks = [
    "visual-studio-code"
    "git-credential-manager"
  ];

  imports = lib.optional hasSecrets secretsFile;

  security.pki.certificateFiles = certFiles;

  # Point CA-bundle-aware tools at the system bundle that nix-darwin
  # generates from `security.pki.certificateFiles` (above), so the corporate
  # TLS-inspection root is trusted by tools that ignore the macOS keychain.
  # `environment.variables` lands in nix-darwin's set-environment, which is
  # sourced by both bash (/etc/bashrc) and fish (/etc/fish/nixos-env-preinit.fish),
  # so no per-shell config is needed.
  #   - NODE_EXTRA_CA_CERTS: node (nodejs_22, profiles/defaults.nix)
  #   - AWS_CA_BUNDLE: aws cli (installed at /usr/local/bin/aws, outside Nix)
  #   - REQUESTS_CA_BUNDLE: python `requests` (uv tools such as headroom-ai,
  #     pyenv-managed interpreters)
  environment.variables = {
    NODE_EXTRA_CA_CERTS = caBundle;
    AWS_CA_BUNDLE = caBundle;
    REQUESTS_CA_BUNDLE = caBundle;
  };

  warnings = lib.optional (!hasSecrets) ''
    profile=work but no secrets file found at ${secretsFile} — corporate certs/proxy config will be missing.
    See nix/darwin/profiles/work.nix.example for the expected shape, and drop the real file (plus any
    .crt/.pem certificates) into ${secretsDir}/.
  '';
}
