# Shared helpers for the bootstrap scripts. Source it, don't run it:
#   source "${0:A:h}/lib.sh"
#
# Features and profiles
#   Every optional piece of the setup belongs to a named feature (astronomer,
#   streamdeck, ...). A profile is a file in profiles/ listing the features a
#   kind of Mac gets, one per line. Each Mac names its profile in
#   ~/.config/dotfiles/profile (one word, outside the repo). `core` is always
#   on. A Mac with no profile file gets every feature.
#
#     enabled astronomer && ...
#
# Skip list
#   ~/.config/dotfiles/skip is the escape hatch for one-off exceptions: a path
#   listed there (relative to $HOME) is left alone on that Mac, and so is
#   everything under it.
#
#     skipped "$HOME/Documents/git/openstl" && continue

BOOTSTRAP_REPO="${${(%):-%x}:A:h:h}"
DOTFILES_CONFIG="${DOTFILES_CONFIG:-$HOME/.config/dotfiles}"

# Lines of a list file, without comments, blanks or surrounding whitespace.
_list_lines() {
  [[ -r "$1" ]] || return 0
  sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$1" | grep -v '^$' || true
}

# The profile this Mac names, or nothing if it names none.
profile_name() {
  _list_lines "$DOTFILES_CONFIG/profile" | head -1
}

typeset -ga FEATURES=() SKIP=()
typeset -g FEATURES_ALL=0

() {
  local name="$(profile_name)"
  if [[ -z "$name" ]]; then
    FEATURES_ALL=1
  elif [[ -r "$BOOTSTRAP_REPO/profiles/$name" ]]; then
    FEATURES=("${(@f)$(_list_lines "$BOOTSTRAP_REPO/profiles/$name")}")
  else
    print "No profile '$name' in $BOOTSTRAP_REPO/profiles (named in $DOTFILES_CONFIG/profile)." >&2
    print "Profiles: ${(j:, :)${(@f)$(ls "$BOOTSTRAP_REPO/profiles" 2>/dev/null)}}" >&2
    exit 1
  fi
  SKIP=("${(@f)$(_list_lines "$DOTFILES_CONFIG/skip")}")
}

# enabled <feature>: is this feature part of this Mac's profile?
enabled() {
  [[ "$1" == core ]] || (( FEATURES_ALL )) || (( ${FEATURES[(Ie)$1]} ))
}

# skipped <path>: is this path (absolute, or relative to $HOME), or a folder
# above it, listed in the skip file?
skipped() {
  local rel="${1#$HOME/}" s
  for s in $SKIP; do
    [[ -n "$s" && ( "$rel" == "$s" || "$rel" == "$s"/* ) ]] && return 0
  done
  return 1
}
