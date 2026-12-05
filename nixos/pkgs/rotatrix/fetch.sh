# rotatrix-fetch: download the Rotatrix AppImage into the Nix store.
#
# The download URL contains the license key, which lives only in Bitwarden.
# This script keeps it out of every place something else could read it later:
#   - never printed, logged, or written to disk;
#   - never a command-line argument (those show in `ps` for every user): curl
#     reads the URL from stdin, and printf is a shell builtin, not a process;
#   - the Bitwarden session goes only into the environment of each `bw` call,
#     never into your shell, and the vault is locked again right after.
# Only the AppImage reaches the store; the build then finds it by hash.
#
# ROTATRIX_VERSION, ROTATRIX_URL, ROTATRIX_ITEM and ROTATRIX_HASH are set
# above this text by pkgs/rotatrix/fetch.nix.

# Needs a person at a terminal: you type the master password here. Agents and
# scripts run commands without one, so for them this stops right away.
if [[ ! -t 0 || ! -t 1 || ! -t 2 ]]; then
  echo "rotatrix-fetch: run this yourself in a terminal; it asks for your Bitwarden master password." >&2
  exit 1
fi

unset BW_SESSION # never reuse a session from the calling shell
umask 077
tmp=$(mktemp -d)
session=""
key=""
url=""

lock_vault() {
  if [[ -n $session ]]; then
    BW_SESSION=$session bw lock >/dev/null 2>&1 || true
    session=""
  fi
}
cleanup() {
  key=""
  url=""
  lock_vault
  rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

if [[ $(bw status | jq -r .status) == unauthenticated ]]; then
  echo "rotatrix-fetch: log in to Bitwarden first: bw login" >&2
  exit 1
fi

echo "Unlocking Bitwarden to read \"$ROTATRIX_ITEM\"."
if ! session=$(bw unlock --raw); then
  echo "rotatrix-fetch: unlock failed." >&2
  exit 1
fi
BW_SESSION=$session bw sync >/dev/null
if ! key=$(BW_SESSION=$session bw get password "$ROTATRIX_ITEM"); then
  echo "rotatrix-fetch: couldn't read the password of \"$ROTATRIX_ITEM\"." >&2
  exit 1
fi
lock_vault # the key is in memory now; the vault needn't stay open

# A key with quotes or spaces would break the curl config line below. Don't
# say what it contained.
if [[ ! $key =~ ^[A-Za-z0-9._~-]+$ ]]; then
  echo "rotatrix-fetch: the key has characters other than letters, digits and . _ ~ - ; not using it." >&2
  exit 1
fi

url=${ROTATRIX_URL//@KEY@/$key}
url=${url//@VERSION@/$ROTATRIX_VERSION}
key=""
file="$tmp/rotatrix-$ROTATRIX_VERSION.AppImage"

echo "Downloading Rotatrix $ROTATRIX_VERSION..."
# curl's error messages name the host and status, never the full URL.
printf 'url = "%s"\n' "$url" |
  curl --config - --fail --silent --show-error --location \
    --proto '=https' --proto-redir '=https' --output "$file"
url=""

# A wrong or expired key can come back as an HTML page with status 200.
if [[ $(od -An -tx1 -N4 "$file" | tr -d ' \n') != 7f454c46 ]]; then
  echo "rotatrix-fetch: the download isn't an AppImage (wrong key, or a different URL?)." >&2
  exit 1
fi

hash=$(nix-hash --type sha256 --flat --sri "$file")
path=$(nix-store --add-fixed sha256 "$file")

echo "Added $path"
if [[ $hash == "$ROTATRIX_HASH" ]]; then
  echo "It matches dotfiles.cad.rotatrix.hash; rebuild to install it."
else
  echo "Set this in your host config, then rebuild:"
  echo "  dotfiles.cad.rotatrix.hash = \"$hash\";"
fi
