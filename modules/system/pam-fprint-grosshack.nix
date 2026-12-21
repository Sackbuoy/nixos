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

  # pam_wrapper is only needed for the (disabled) test suite and isn't in nixpkgs.
  #
  # The timeout= parser only accepts 2 digits (max 99s), and timeout=-1
  # ("infinite") is broken: ULONG_MAX - now() overflows the int64 wait time
  # and verification ends immediately. Allow up to 6 digits instead so a lock
  # screen can keep listening for hours.
  postPatch = ''
    substituteInPlace pam/pam_fprintd.c \
      --replace-fail "strlen (TIMEOUT_MATCH) + 2" "strlen (TIMEOUT_MATCH) + 6"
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
