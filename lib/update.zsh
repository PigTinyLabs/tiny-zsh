# =============================================================================
# LIB/UPDATE.ZSH — Kiểm tra cập nhật framework
# =============================================================================

zmodload zsh/datetime

PIGTINYLABS_UPDATE_INTERVAL="${PIGTINYLABS_UPDATE_INTERVAL:-604800}"

_pigtinylabs_git() {
    git -C "$PIGTINYLABS" "$@" 2>/dev/null
}

_pigtinylabs_commits_behind() {
    local upstream
    upstream=$(_pigtinylabs_git rev-parse --abbrev-ref '@{upstream}') || return 1
    _pigtinylabs_git rev-list --count "HEAD..$upstream"
}

_pigtinylabs_has_update() {
    local behind
    behind=$(_pigtinylabs_commits_behind) || return 1
    (( behind > 0 ))
}

_pigtinylabs_fetch_quietly() {
    local ssh_command="${GIT_SSH_COMMAND:-$(_pigtinylabs_git config core.sshCommand)}"
    GIT_TERMINAL_PROMPT=0 \
    GIT_SSH_COMMAND="${ssh_command:-ssh} -o BatchMode=yes -o ConnectTimeout=10" \
        git -C "$PIGTINYLABS" fetch --quiet </dev/null >/dev/null 2>&1
}

_pigtinylabs_can_ask_user() {
    [[ -o interactive && -t 0 && -t 1 && -z "$ZSH_EXECUTION_STRING" ]]
}

_pigtinylabs_ask_and_update() {
    local flag_file="$1" answer pull_output

    echo ""
    echo "[pigtinylabs] 🌟 Có phiên bản mới của PigTinyLabsZSH!"
    echo -n "[pigtinylabs] Bạn có muốn cập nhật ngay không? [Y/n] "
    read -r answer || answer="n"
    command rm -f "$flag_file"

    if [[ -n "$answer" && "$answer" != [Yy] ]]; then
        echo "[pigtinylabs] Đã bỏ qua cập nhật. Thông báo sẽ xuất hiện lại sau."
    elif pull_output=$(git -C "$PIGTINYLABS" pull --ff-only 2>&1); then
        echo "[pigtinylabs] ✅ Cập nhật thành công! Vui lòng khởi động lại terminal."
    else
        echo "[pigtinylabs] ❌ Cập nhật thất bại:"
        echo "$pull_output"
        echo "[pigtinylabs] Xử lý xong thì chạy: git -C ~/.pigtinylabs pull --ff-only"
    fi
    echo ""
}

pigtinylabs_check_update() {
    [[ -e "$PIGTINYLABS/.git" ]] || return 0

    local time_file="$PIGTINYLABS/.update-time"
    local flag_file="$PIGTINYLABS/.update-available"
    local last_check=0

    [[ -r "$time_file" ]] && last_check=$(<"$time_file")
    [[ "$last_check" == <-> ]] || last_check=0

    if (( EPOCHSECONDS - last_check > PIGTINYLABS_UPDATE_INTERVAL )); then
        echo "$EPOCHSECONDS" >| "$time_file"
        ( _pigtinylabs_fetch_quietly && _pigtinylabs_has_update && touch "$flag_file" ) &!
    fi

    [[ -f "$flag_file" ]] || return 0

    if ! _pigtinylabs_has_update; then
        command rm -f "$flag_file"
        return 0
    fi

    _pigtinylabs_can_ask_user && _pigtinylabs_ask_and_update "$flag_file"
    return 0
}

pigtinylabs_check_update
