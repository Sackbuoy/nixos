#!/usr/bin/env bash
# Set up SSH commit signing for GitHub on this machine:
#   1. generate an ed25519 key if missing
#   2. make sure gh is logged in with the scopes needed to manage keys
#   3. add the key to GitHub as an authentication key and a signing key (skips ones already there)
#   4. report anything still needed locally (allowed signers / git config)
#
# Usage: git-signing-setup [-k KEY_PATH] [-t TITLE]
#   -k  private key path (default: ~/.ssh/id_ed25519)
#   -t  key title on GitHub (default: short hostname)
set -euo pipefail

key="$HOME/.ssh/id_ed25519"
title="$(hostname -s)"

while getopts "k:t:h" opt; do
  case "$opt" in
    k) key="$OPTARG" ;;
    t) title="$OPTARG" ;;
    h) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) exit 1 ;;
  esac
done

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m ✗\033[0m %s\n' "$*" >&2; exit 1; }

for cmd in ssh-keygen gh git; do
  command -v "$cmd" >/dev/null || die "$cmd not found in PATH"
done

email="$(git config --global user.email || true)"
[ -n "$email" ] || die "git user.email is not set globally (should come from the nix git module)"

# --- 1. key ---------------------------------------------------------------
info "Checking SSH key at $key"
if [ ! -f "$key" ]; then
  mkdir -p "$(dirname "$key")" && chmod 700 "$(dirname "$key")"
  ssh-keygen -t ed25519 -C "$email" -f "$key"
  ok "Generated $key"
elif [ ! -f "$key.pub" ]; then
  ssh-keygen -y -f "$key" > "$key.pub"
  ok "Recreated missing $key.pub"
else
  ok "Using existing key"
fi
pubkey="$(cat "$key.pub")"
keybody="$(awk '{print $2}' "$key.pub")"

# --- 2. gh auth -----------------------------------------------------------
info "Checking GitHub CLI auth"
if ! gh auth status -h github.com >/dev/null 2>&1; then
  gh auth login -h github.com -p ssh -s admin:public_key,admin:ssh_signing_key
fi
if ! gh api user/ssh_signing_keys >/dev/null 2>&1 || ! gh api user/keys >/dev/null 2>&1; then
  info "Requesting key-management scopes (a browser prompt will open)"
  gh auth refresh -h github.com -s admin:public_key,admin:ssh_signing_key
fi
gh_user="$(gh api user --jq .login)"
ok "Logged in as $gh_user"

# --- 3. upload ------------------------------------------------------------
add_key() { # $1 = api endpoint, $2 = gh type, $3 = label
  local existing
  existing="$(gh api "$1" --paginate --jq '.[].key' | awk '{print $2}')"
  if grep -qxF "$keybody" <<<"$existing"; then
    ok "Already on GitHub as $3 key"
  else
    gh ssh-key add "$key.pub" --type "$2" --title "$title" >/dev/null
    ok "Added to GitHub as $3 key (\"$title\")"
  fi
}
info "Uploading public key to GitHub"
add_key user/keys authentication authentication
add_key user/ssh_signing_keys signing signing

# --- 4. local checks ------------------------------------------------------
info "Checking local git config"
signingkey="$(git config --global user.signingkey || true)"
if [ "$(git config --global gpg.format || true)" != "ssh" ] || [ "$(git config --global commit.gpgsign || true)" != "true" ]; then
  warn "Signing isn't enabled globally; set myHome.git.signing.enable = true for this host and rebuild"
elif [ "${signingkey/#\~/$HOME}" != "$key.pub" ] && [ "${signingkey/#\~/$HOME}" != "$key" ]; then
  warn "git user.signingkey is '$signingkey', not $key.pub; set myHome.git.signing.key and rebuild"
else
  ok "git signs commits with this key"
fi

allowed="$(git config --global gpg.ssh.allowedSignersFile || true)"
if [ -n "$allowed" ] && grep -qF "$keybody" "${allowed/#\~/$HOME}" 2>/dev/null; then
  ok "Key is in allowed signers (local verification works)"
else
  warn "Key isn't in allowed signers yet, so 'git log --show-signature' can't verify it locally."
  echo "    Add this to myHome.git.signing.allowedSigners in modules/home/git.nix and rebuild:"
  echo "      \"$(awk '{print $1" "$2}' "$key.pub")\""
fi

echo
warn "Reminder: '$email' must be a verified email on GitHub ($gh_user) for commits to show Verified."
echo "    Public key: $pubkey"
