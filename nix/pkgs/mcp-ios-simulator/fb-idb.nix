{
  lib,
  fetchFromGitHub,
  python3Packages,
}:

# idb Python client (the `idb` CLI). Not in nixpkgs; built from the GitHub tag
# because the sdist on files.pythonhosted.org is blocked behind Zscaler.
# The gRPC stubs are generated at build time from proto/idb.proto.
python3Packages.buildPythonApplication rec {
  pname = "fb-idb";
  version = "1.6.9";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "facebook";
    repo = "idb";
    rev = "v${version}";
    hash = "sha256-9O5HTAxk6+1KeoexD5mPos37QvNIYmblcefnPdU73vc=";
  };

  env.FB_IDB_VERSION = version;

  build-system = with python3Packages; [
    setuptools
    grpcio-tools
    grpclib
  ];

  dependencies = with python3Packages; [
    aiofiles
    grpclib
    protobuf
  ];

  # Upstream pins protobuf >= 7.35.1 to match its generated stubs; the stubs
  # here are generated against nixpkgs' protobuf, so the bound doesn't apply.
  pythonRelaxDeps = [ "protobuf" ];

  doCheck = false;
  pythonImportsCheck = [ "idb.cli.main" ];

  meta = {
    description = "iOS Debug Bridge client";
    homepage = "https://github.com/facebook/idb";
    license = lib.licenses.mit;
    mainProgram = "idb";
    platforms = lib.platforms.darwin;
  };
}
