# PAM module that accepts a password OR a fingerprint at the same prompt.
# Fork of fprintd's pam_fprintd: https://gitlab.com/mishakmak/pam-fprint-grosshack
{
  lib,
  stdenv,
  fetchFromGitLab,
  meson,
  ninja,
  pkg-config,
  python3,
  gettext,
  glib,
  libfprint,
  polkit,
  systemd,
  pam,
  dbus,
}:
stdenv.mkDerivation {
  pname = "pam-fprint-grosshack";
  version = "0.3.0";

  src = fetchFromGitLab {
    owner = "mishakmak";
    repo = "pam-fprint-grosshack";
    rev = "45b42524fb5783e1e555067743d7e0f70d27888a"; # v0.3.0
    hash = "sha256-obczZbf/oH4xGaVvp3y3ZyDdYhZnxlCWvL0irgEYIi0=";
  };

  # pam_wrapper is only needed for the (disabled) test suite and isn't in nixpkgs
  postPatch = ''
    substituteInPlace meson.build \
      --replace-fail "dependency('pam_wrapper', required: get_option('pam'))" \
                     "dependency('pam_wrapper', required: false)"
  '';

  nativeBuildInputs = [meson ninja pkg-config python3 gettext];
  buildInputs = [glib libfprint polkit systemd pam dbus];

  mesonFlags = [
    "-Dpam_modules_dir=${placeholder "out"}/lib/security"
    "-Dsystemd_system_unit_dir=${placeholder "out"}/lib/systemd/system"
    "-Ddbus_service_dir=${placeholder "out"}/share/dbus-1/system-services"
  ];

  meta = {
    description = "PAM module for simultaneous password and fingerprint authentication";
    homepage = "https://gitlab.com/mishakmak/pam-fprint-grosshack";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
  };
}
