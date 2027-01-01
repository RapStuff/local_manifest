#!/bin/bash
set -uo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [sweet|xun|kj7|kj7-6.12]

Run from your Android ROM source root directory.
Pass a device codename as an argument, or omit it to pick interactively.
EOF
}

check_dependencies() {
    local missing=()
    local cmd
    for cmd in git curl awk; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            missing+=("$cmd")
        fi
    done

    if [ ${#missing[@]} -gt 0 ]; then
        echo -e "${RED}[!] Missing required command(s): ${missing[*]}${NC}"
        exit 1
    fi
}

select_device() {
    local arg="${1:-}"
    case "$arg" in
        -h|--help)
            print_usage
            exit 0
            ;;
        sweet|xun|kj7)
            DEVICE="$arg"
            return
            ;;
        kj7-6.12|KJ7-6.12)
            DEVICE="kj7-6.12"
            return
            ;;
        "")
            ;;
        *)
            echo -e "${RED}[!] Unknown device: $arg${NC}"
            print_usage
            exit 1
            ;;
    esac

    local devices=("sweet" "xun" "kj7" "kj7-6.12")
    local labels=(
        "sweet    - Xiaomi Redmi Note 10 Pro"
        "xun      - Xiaomi Redmi Pad SE"
        "kj7      - TECNO Spark 20 Pro+ (Linux 5.10)"
        "kj7-6.12 - TECNO Spark 20 Pro+ (Linux 6.12)"
    )
    local choice

    echo -e "${CYAN}Available devices:${NC}"
    for i in "${!labels[@]}"; do
        echo "$((i + 1))) ${labels[$i]}"
    done

    echo -n -e "\n${YELLOW}Select device (1-${#devices[@]}): ${NC}"
    # Read from /dev/tty so interactive prompts work when piped via curl | bash.
    read -r choice < /dev/tty
    echo ""

    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#devices[@]}" ]; then
        DEVICE="${devices[$((choice - 1))]}"
        echo -e "${GREEN}[+] Selected device: $DEVICE${NC}\n"
    else
        echo -e "${RED}[!] Invalid selection.${NC}"
        exit 1
    fi
}

select_branch() {
    local repo_url="$1"
    local default_branch="$2"
    local repo_label="$3"
    local branches=()
    local choice

    echo -e "${YELLOW}[*] Detecting available branches for ${repo_label}...${NC}"
    mapfile -t branches < <(git ls-remote --heads "$repo_url" | awk -F'refs/heads/' '{print $2}')

    if [ ${#branches[@]} -eq 0 ]; then
        echo -e "${RED}[!] Failed to fetch branches. Using default ($default_branch).${NC}\n"
        SELECTED_BRANCH="$default_branch"
        return
    fi

    echo -e "\n${CYAN}Available branches for ${repo_label}:${NC}"
    for i in "${!branches[@]}"; do
        echo "$((i + 1))) ${branches[$i]}"
    done

    echo -n -e "\n${YELLOW}Enter your choice number (1-${#branches[@]}): ${NC}"
    read -r choice < /dev/tty
    echo ""

    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#branches[@]}" ]; then
        SELECTED_BRANCH="${branches[$((choice - 1))]}"
        echo -e "${GREEN}[+] Selected branch: $SELECTED_BRANCH${NC}\n"
    else
        SELECTED_BRANCH="$default_branch"
        echo -e "${RED}[!] Invalid input. Using default branch: $SELECTED_BRANCH${NC}\n"
    fi
}

load_device_config() {
    local script_dir script

    if [ -f "${BASH_SOURCE[0]:-}" ]; then
        script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1
        if [ -f "$script_dir/$DEVICE.sh" ]; then
            source "$script_dir/$DEVICE.sh" || return 1
        else
            echo -e "${RED}[!] Missing $DEVICE configuration: $script_dir/$DEVICE.sh${NC}" >&2
            return 1
        fi
    else
        if ! script="$(curl -fsSL "https://raw.githubusercontent.com/RapStuff/local_manifest/refs/heads/main/$DEVICE.sh")"; then
            echo -e "${RED}[!] Failed to download the $DEVICE configuration.${NC}" >&2
            return 1
        fi
        source /dev/stdin <<< "$script" || return 1
    fi

    local fn_device="${DEVICE//[-.]/_}"
    if ! declare -F "load_${fn_device}_repos" >/dev/null; then
        echo -e "${RED}[!] $DEVICE configuration does not define load_${fn_device}_repos.${NC}" >&2
        return 1
    fi
}

load_device_repos() {
    local fn_device="${DEVICE//[-.]/_}"
    REPOS=()
    load_device_config || return 1
    "load_${fn_device}_repos"
}

handle_existing_dirs() {
    local found_dirs=()
    local entry url branch path dir confirm target

    for entry in "${REPOS[@]}"; do
        IFS="|" read -r url branch path _ <<< "$entry"
        if [ -d "$path" ]; then
            found_dirs+=("$path")
        fi
    done

    if [ ${#found_dirs[@]} -eq 0 ]; then
        return
    fi

    echo -e "${YELLOW}[!] Existing directories found:${NC}"
    for dir in "${found_dirs[@]}"; do
        echo -e "    - $dir"
    done
    echo ""

    echo -n -e "${YELLOW}Wipe all existing directories above? (y/n): ${NC}"
    read -n 1 -r confirm < /dev/tty
    echo -e "\n"

    if [[ "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "${RED}[-] Wiping directories...${NC}"
        for target in "${found_dirs[@]}"; do
            rm -rf "$target"
            echo -e "    Deleted: $target"
        done
        echo -e "${GREEN}[+] Wipe complete.${NC}\n"
    else
        echo -e "${YELLOW}[i] Wipe skipped. Existing folders will not be cloned again.${NC}\n"
    fi
}

clone_repos() {
    local entry url branch path mode
    local failed=0

    echo -e "${CYAN}--- Starting Git Clone ---${NC}"
    for entry in "${REPOS[@]}"; do
        IFS="|" read -r url branch path mode <<< "$entry"

        if [ -d "$path" ]; then
            echo -e "${YELLOW}[*] Skipped: $path already exists.${NC}"
        elif [ "$mode" = "optional" ]; then
            if ! GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code --heads "$url" "$branch" >/dev/null 2>&1; then
                echo -e "${YELLOW}[*] Skipped optional repo: $path (not found or no access).${NC}"
                continue
            fi

            echo -e "\n${GREEN}[+] Cloning optional [$branch] into $path...${NC}"
            if ! GIT_TERMINAL_PROMPT=0 git clone --depth=1 -b "$branch" "$url" "$path"; then
                echo -e "${YELLOW}[!] Skipped optional repo: failed to clone $url ($branch) into $path.${NC}"
            fi
        else
            echo -e "\n${GREEN}[+] Cloning [$branch] into $path...${NC}"
            if ! git clone --depth=1 -b "$branch" "$url" "$path"; then
                echo -e "${RED}[!] Failed to clone $url ($branch) into $path.${NC}"
                failed=1
            fi
        fi
    done

    if [ "$failed" -ne 0 ]; then
        echo -e "\n${RED}[!] One or more repositories failed to clone.${NC}"
        exit 1
    fi
}

run_post_sync() {
    case "$DEVICE" in
        sweet)
            setup_ksu_sweet
            ;;
        xun)
            setup_xun_links
            ;;
    esac
}

main() {
    check_dependencies

    echo -e "${CYAN}--------------------------${NC}"
    echo -e "${CYAN}RapStuff Auto Sync        ${NC}"
    echo -e "${CYAN}--------------------------${NC}\n"

    select_device "${1:-}"
    load_device_repos || exit 1
    handle_existing_dirs
    clone_repos
    run_post_sync

    echo -e "\n${CYAN}--------------------------${NC}"
    echo -e "${GREEN}[+] Sync completed successfully!${NC}"
    echo -e "${CYAN}--------------------------${NC}"
}

main "$@"
