#!/usr/bin/env bash
#
# ~/.agents/skills/vikunja/scripts/vikunja.sh — CLI wrapper for Vikunja API
# Supports read-only querying of self-hosted Vikunja with on-the-fly SOPS decryption.
#
# Commands:
#   vikunja.sh projects
#   vikunja.sh tasks [PROJECT_NAME_OR_ID]
#   vikunja.sh search <QUERY> [PROJECT_NAME_OR_ID]
#   vikunja.sh get <TASK_ID>

set -euo pipefail

VIKUNJA_URL="${VIKUNJA_URL:-https://track.porchettos.space}"
DEFAULT_PROJECT="${DEFAULT_PROJECT:-Homelab}"

get_token() {
    if [[ -n "${VIKUNJA_TOKEN:-}" ]]; then
        echo "$VIKUNJA_TOKEN"
        return
    fi

    # 1. SOPS-encrypted candidate files (decrypted in-memory on the fly)
    local candidate_enc=(
        "$HOME/.config/vikunja/bot-agy.token.enc"
        "$HOME/.config/vikunja/bot.token.enc"
        "$HOME/.config/vikunja/bot-pi.token.enc"
        "$HOME/homelab/secrets/agy/vikunja_bot_token.txt.enc"
        "$HOME/homelab/secrets/pi/vikunja_bot_token.txt.enc"
        "$HOME/homelab/secrets/hermes/vikunja_bot_token.txt.enc"
    )

    if command -v sops >/dev/null 2>&1; then
        for f in "${candidate_enc[@]}"; do
            if [[ -f "$f" ]]; then
                local tok
                tok="$(sops -d "$f" 2>/dev/null | tr -d '\r\n' || true)"
                if [[ -n "$tok" ]]; then
                    echo "$tok"
                    return
                fi
            fi
        done
    fi

    # 2. Local plaintext files fallback (chmod 0600)
    local candidate_plain=(
        "$HOME/.config/vikunja/bot-agy.token"
        "$HOME/.config/vikunja/bot-pi.token"
        "$HOME/.config/vikunja/bot.token"
    )
    for f in "${candidate_plain[@]}"; do
        if [[ -f "$f" ]]; then
            cat "$f" | tr -d '\r\n'
            return
        fi
    done

    echo ""
}

TOKEN="$(get_token)"
if [[ -z "$TOKEN" ]]; then
    echo "ERROR: Vikunja bot token not found." >&2
    echo "Provide an encrypted SOPS token in one of:" >&2
    echo "  ~/.config/vikunja/bot-agy.token.enc" >&2
    echo "  ~/homelab/secrets/agy/vikunja_bot_token.txt.enc" >&2
    echo "  ~/homelab/secrets/pi/vikunja_bot_token.txt.enc" >&2
    echo "or plaintext in ~/.config/vikunja/bot-agy.token (0600)" >&2
    exit 1
fi

api_get() {
    local path="$1"
    curl -sS -m 30 -H "Authorization: Bearer $TOKEN" \
         -H "Accept: application/json" \
         "${VIKUNJA_URL}${path}"
}

resolve_project_id() {
    local target="${1:-$DEFAULT_PROJECT}"
    # If already numeric ID
    if [[ "$target" =~ ^[0-9]+$ ]]; then
        echo "$target"
        return
    fi
    local projects_json
    projects_json="$(api_get "/api/v1/projects?per_page=250")"
    local id
    id="$(echo "$projects_json" | jq -r --arg t "$target" '.[] | select(.title==$t or .identifier==$t) | .id' | head -n 1)"
    if [[ -z "$id" || "$id" == "null" ]]; then
        echo "ERROR: Project '$target' not found." >&2
        exit 1
    fi
    echo "$id"
}

cmd_projects() {
    local res
    res="$(api_get "/api/v1/projects?per_page=250")"
    if echo "$res" | jq -e '.code' >/dev/null 2>&1; then
        echo "API Error: $(echo "$res" | jq -r '.message // .')" >&2
        exit 1
    fi
    echo "$res" | jq -r '.[] | "[\(.id)] \(.title)\(if .description != "" then " - " + .description else "" end)"'
}

cmd_tasks() {
    local project_input="${1:-$DEFAULT_PROJECT}"
    local project_id
    project_id="$(resolve_project_id "$project_input")"
    local res
    res="$(api_get "/api/v1/tasks?project_id=${project_id}&per_page=100")"
    if echo "$res" | jq -e '.code' >/dev/null 2>&1; then
        echo "API Error: $(echo "$res" | jq -r '.message // .')" >&2
        exit 1
    fi
    if [[ "$(echo "$res" | jq 'length')" -eq 0 ]]; then
        echo "No tasks found in project '$project_input' (ID: $project_id)."
        return
    fi
    echo "$res" | jq -r '.[] | "[\(if .done then "x" else " " end)] #\(.id) \(.title)\(if .due_date and .due_date != "0001-01-01T00:00:00Z" then " (Due: " + .due_date[:10] + ")" else "" end)"'
}

cmd_search() {
    local query="${1:?Query required}"
    local project_input="${2:-}"
    local path="/api/v1/tasks?s=$(jq -rn --arg q "$query" '$q|@uri')&per_page=100"
    if [[ -n "$project_input" ]]; then
        local project_id
        project_id="$(resolve_project_id "$project_input")"
        path="${path}&project_id=${project_id}"
    fi
    local res
    res="$(api_get "$path")"
    if echo "$res" | jq -e '.code' >/dev/null 2>&1; then
        echo "API Error: $(echo "$res" | jq -r '.message // .')" >&2
        exit 1
    fi
    if [[ "$(echo "$res" | jq 'length')" -eq 0 ]]; then
        echo "No tasks matched query '$query'."
        return
    fi
    echo "$res" | jq -r '.[] | "[\(if .done then "x" else " " end)] #\(.id) \(.title) (Project: \(.project_id))"'
}

cmd_get() {
    local task_id="${1:?Task ID required}"
    local res
    res="$(api_get "/api/v1/tasks/${task_id}")"
    if echo "$res" | jq -e '.code' >/dev/null 2>&1; then
        echo "API Error: $(echo "$res" | jq -r '.message // .')" >&2
        exit 1
    fi
    echo "$res" | jq -r '
      "Task #\(.id): \(.title)",
      "Status: \(if .done then "Done" else "Todo" end)",
      "Project ID: \(.project_id)",
      "Priority: \(.priority)",
      (if .due_date and .due_date != "0001-01-01T00:00:00Z" then "Due Date: " + .due_date[:10] else empty end),
      (if .description and .description != "" then "\nDescription:\n" + .description else empty end)
    '
}

usage() {
    echo "Usage: $0 <projects|tasks|search|get> [arguments...]"
    echo ""
    echo "Commands:"
    echo "  projects                       List all accessible projects"
    echo "  tasks [project]                List tasks in project (default: Homelab)"
    echo "  search <query> [project]       Search tasks matching query"
    echo "  get <task_id>                  Get full details for a task"
    exit 1
}

case "${1:-}" in
    projects) cmd_projects ;;
    tasks) shift; cmd_tasks "$@" ;;
    search) shift; cmd_search "$@" ;;
    get) shift; cmd_get "$@" ;;
    *) usage ;;
esac
