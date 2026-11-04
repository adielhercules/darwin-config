{
  lib,
  buildNpmPackage,
  fetchNpmDeps,
  fetchFromGitHub,
  makeWrapper,
  nodejs_22,
  callPackage,
  # Mirror map for the npm tarball fetch, e.g.
  # { "registry.npmjs.org" = "https://mirror.example/npm"; }. Only changes
  # where bytes come from, not the pinned hash.
  npmRegistryOverrides ? { },
}:

# iOS simulator MCP server (https://github.com/InditexTech/mcp-server-simulator-ios-idb).
# Build-time deps (typescript, jest, ...) stay inside this derivation; only
# node and idb are on the wrapper's PATH at runtime. idb_companion comes from
# Homebrew (meta/fb tap, declared in darwin/profiles/defaults.nix).
let
  fb-idb = callPackage ./fb-idb.nix { };

  src = fetchFromGitHub {
    owner = "InditexTech";
    repo = "mcp-server-simulator-ios-idb";
    rev = "79682e6805635055641c89b3595e8ac560dcdce2";
    hash = "sha256-MqLqySXSljWTS4r4dd39n01dMiL8ibDRiifMTxA/eGg=";
  };
in
buildNpmPackage {
  pname = "mcp-server-simulator-ios-idb";
  version = "1.0.1";
  inherit src;

  nodejs = nodejs_22;
  npmDeps = fetchNpmDeps {
    inherit src;
    name = "mcp-server-simulator-ios-idb-npm-deps";
    hash = "sha256-n8llsKJ+RDQCSyqmxEjht7A5cYWI7I60BLmRQxC2I1k=";
    npmRegistryOverridesString = builtins.toJSON npmRegistryOverrides;
  };

  # The upstream postinstall runs brew/pip imperatively.
  npmFlags = [ "--ignore-scripts" ];

  # Upstream never registers tools/list (or resources/list), so clients get
  # JSON-RPC -32601 "Method not found" and treat the server as failed.
  postPatch = ''
    substituteInPlace src/mcp/mcp-server.ts \
      --replace-fail '  CallToolRequestSchema,' \
      '  CallToolRequestSchema,
      ListToolsRequestSchema,
      ListResourcesRequestSchema,
      ListResourceTemplatesRequestSchema,' \
      --replace-fail '  private registerTools() {' \
      '  private registerTools() {
        this.server.setRequestHandler(ListToolsRequestSchema, async () => ({
          tools: [
            {
              name: "process-instruction",
              description:
                "Control an iOS simulator with a natural language instruction (e.g. boot a device, install/launch an app, tap, swipe, type, take a screenshot).",
              inputSchema: {
                type: "object",
                properties: {
                  instruction: {
                    type: "string",
                    description: "Natural language instruction to execute",
                  },
                },
                required: ["instruction"],
              },
            },
          ],
        }));
        this.server.setRequestHandler(ListResourcesRequestSchema, async () => ({
          resources: [],
        }));
        this.server.setRequestHandler(
          ListResourceTemplatesRequestSchema,
          async () => ({ resourceTemplates: [] }),
        );
        '
  '';

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/mcp-server-simulator-ios-idb
    cp -r dist package.json $out/lib/mcp-server-simulator-ios-idb/
    npm prune --omit=dev --ignore-scripts
    cp -r node_modules $out/lib/mcp-server-simulator-ios-idb/
    # The server writes logs next to dist/, which is read-only in the store.
    ln -s /private/tmp/mcp-ios-simulator-logs \
      $out/lib/mcp-server-simulator-ios-idb/logs
    makeWrapper ${nodejs_22}/bin/node $out/bin/mcp-server-simulator-ios-idb \
      --run 'mkdir -p /private/tmp/mcp-ios-simulator-logs' \
      --add-flags $out/lib/mcp-server-simulator-ios-idb/dist/index.js \
      --prefix PATH : ${lib.makeBinPath [ fb-idb ]}:/opt/homebrew/bin
    runHook postInstall
  '';

  meta = {
    description = "MCP server for iOS simulator automation via IDB";
    homepage = "https://github.com/InditexTech/mcp-server-simulator-ios-idb";
    license = lib.licenses.asl20;
    mainProgram = "mcp-server-simulator-ios-idb";
    platforms = lib.platforms.darwin;
  };
}
