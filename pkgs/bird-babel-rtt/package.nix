{
  lib,
  stdenv,
  fetchFromGitHub,
  autoreconfHook,
  flex,
  bison,
  readline,
  libssh,
}:

stdenv.mkDerivation {
  pname = "bird-babel-rtt";

  version = "3.3.3-unstable-2026-11-30";

  src = fetchFromGitHub {
    owner = "NickCao";
    repo = "bird";
    rev = "db62d3aed1184177266fb25f4c1173c330f6e089";
    fetchSubmodules = false;
    hash = "sha256-tqcikcwmVhyM4ywCwEh7PpHCiUd1BYHVIisbasR+DHo=";
  };

  nativeBuildInputs = [
    autoreconfHook
    flex
    bison
  ];
  buildInputs = [
    readline
    libssh
  ];

  patches = [
    ./dont-create-sysconfdir-2.patch
  ];

  CPP = "${stdenv.cc.targetPrefix}cpp -E";

  configureFlags = [
    "--localstatedir=/var"
    "--runstatedir=/run/bird"
  ];

  meta = with lib; {
    description = "BIRD Internet Routing Daemon";
    homepage = "http://bird.network.cz";
    license = licenses.gpl2Plus;
    platforms = platforms.linux;
  };
}
