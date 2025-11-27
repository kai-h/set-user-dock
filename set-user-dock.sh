#!/bin/zsh
# set-user-dock.sh
# Outset login-once script to standardise the Dock for the first login
# Kai Howells, Automatica. kai@automatica.com.au

set -euo pipefail

# Try to locate dockutil
DOCKUTIL_BIN=""
for candidate in \
  "/usr/local/bin/dockutil" \
  "/opt/local/bin/dockutil" \
  "$(command -v dockutil 2>/dev/null || true)"
do
  if [[ -n "${candidate}" && -x "${candidate}" ]]; then
    DOCKUTIL_BIN="${candidate}"
    break
  fi
done

if [[ -z "${DOCKUTIL_BIN}" ]]; then
  echo "dockutil not found. Please install dockutil before running this script."
  exit 1
fi

# Convenience: add a single, resolved path
dockadd() {
  local target="$1"
  if [[ -e "${target}" ]]; then
    "${DOCKUTIL_BIN}" --add "${target}" --no-restart
  else
    echo "Skipping missing Dock item: ${target}"
  fi
}

# Convenience: return first existing path from a list
resolve_first_existing() {
  local p
  for p in "$@"; do
    if [[ -e "${p}" ]]; then
      echo "${p}"
      return 0
    fi
  done
  return 1
}

echo "Configuring Dock for user: ${USER:-unknown}"

# Clear existing Dock items
"${DOCKUTIL_BIN}" --remove all --no-restart

# Let macOS catch up after clearing the Dock
sleep 2

############################################################
# Apple system apps (handle multiple possible locations)
############################################################

# Safari can be in several locations depending on OS / Cryptex
if safari_path=$(resolve_first_existing \
  "/Applications/Safari.app" \
  "/System/Applications/Safari.app" \
  "/System/Cryptexes/App/System/Applications/Safari.app" \
); then
  dockadd "${safari_path}"
else
  echo "Safari not found in any known location."
fi

# Mail
if mail_path=$(resolve_first_existing \
  "/Applications/Mail.app" \
  "/System/Applications/Mail.app" \
); then
  dockadd "${mail_path}"
else
  echo "Mail not found in /Applications or /System/Applications."
fi

# Calendar
if calendar_path=$(resolve_first_existing \
  "/Applications/Calendar.app" \
  "/System/Applications/Calendar.app" \
); then
  dockadd "${calendar_path}"
else
  echo "Calendar not found in /Applications or /System/Applications."
fi

# Contacts
if contacts_path=$(resolve_first_existing \
  "/Applications/Contacts.app" \
  "/System/Applications/Contacts.app" \
); then
  dockadd "${contacts_path}"
else
  echo "Contacts not found in /Applications or /System/Applications."
fi

############################################################
# Third-party / Microsoft apps (fixed locations)
############################################################

APPS=(
  "/Applications/Microsoft Edge.app"
  "/Applications/Google Chrome.app"
  "/Applications/Microsoft Teams.app"
  "/Applications/Microsoft Outlook.app"
  "/Applications/Microsoft Word.app"
  "/Applications/Microsoft Excel.app"
  "/Applications/Microsoft PowerPoint.app"
)

for app in "${APPS[@]}"; do
  dockadd "${app}"
done

############################################################
# Adobe apps (versioned, add newest available in this order)
############################################################

typeset -a ADOBE_BASE_APPS=(
  "Adobe Acrobat"
  "Adobe Photoshop"
  "Adobe Illustrator"
  "Adobe InDesign"
  "Adobe Bridge"
)

# Prefer newest version first
typeset -a ADOBE_YEARS=(
  "2026"
  "2025"
  "2024"
  "2023"
  "2022"
  ""       # fallback to non-year suffix, e.g. "Adobe Acrobat.app"
)

for base in "${ADOBE_BASE_APPS[@]}"; do
  added=0
  for year in "${ADOBE_YEARS[@]}"; do
    if [[ -n "${year}" ]]; then
      app_path="/Applications/${base} ${year}.app"
    else
      app_path="/Applications/${base}.app"
    fi
    if [[ -d "${app_path}" ]]; then
      echo "Adding Adobe app to Dock: ${app_path}"
      dockadd "${app_path}"
      added=1
      break
    fi
  done

  if [[ "${added}" -eq 0 ]]; then
    echo "No installed versions found for Adobe app: ${base}"
  fi
done

############################################################
# Downloads stack (fan, sort by date added)
############################################################

# Pause before restarting the Dock to let Dock changes settle
sleep 2

# Finally add the Downloads folder, and let the Dock restart after adding it.
DOWNLOADS="${HOME}/Downloads"

if [[ -d "${DOWNLOADS}" ]]; then
  "${DOCKUTIL_BIN}" \
    --add "${DOWNLOADS}" \
    --view fan \
    --display folder \
    --sort dateadded
else
  echo "Downloads folder not found at ${DOWNLOADS}, skipping."
fi

echo "Dock configuration complete."
