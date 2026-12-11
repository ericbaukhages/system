{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.4.78";

  # Upstream publishes one signed tarball per OS/arch, with a shared
  # checksums.txt at https://cdn.getmoshi.app/hook/<version>/checksums.txt.
  # Hashes below are copied from that file for the pinned version.
  targets = {
    x86_64-linux = {
      os = "Linux";
      arch = "x86_64";
      hash = "sha256-2JvXfp1A75A+6WA7tz5FS9twlPWxh+NJYtNu55FK4vQ=";
    };
    aarch64-darwin = {
      os = "Darwin";
      arch = "arm64";
      hash = "sha256-F+NyyH9h9MfQM2iwUMVDrhRtSObt0Py2kSJSFT69fE8=";
    };
  };

  hostSystem = stdenv.hostPlatform.system;
  target = targets.${hostSystem} or (throw "moshi-hook: unsupported system ${hostSystem}");
in
stdenv.mkDerivation {
  pname = "moshi-hook";
  inherit version;

  src = fetchurl {
    url = "https://cdn.getmoshi.app/hook/v${version}/moshi-hook_${target.os}_${target.arch}.tar.gz";
    hash = target.hash;
  };

  # The archive has several top-level entries; don't let mkDerivation pick
  # `docs` as the source root.
  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 moshi-hook $out/bin/moshi-hook
    ln -s moshi-hook $out/bin/moshi
    runHook postInstall
  '';

  meta = {
    description = "Companion daemon for the Moshi phone terminal and coding-agent hooks";
    homepage = "https://getmoshi.app/";
    license = lib.licenses.unfree;
    mainProgram = "moshi-hook";
    platforms = lib.attrNames targets;
  };
}
