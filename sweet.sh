#!/bin/bash

load_sweet_repos() {
    local branch

    select_branch "https://github.com/RapStuff/device_xiaomi_sweet.git" "16-AviumUI" "device_xiaomi_sweet"
    branch="$SELECTED_BRANCH"
    REPOS=(
        "https://github.com/RapStuff/device_xiaomi_sweet.git|${branch}|device/xiaomi/sweet"
        "https://github.com/RapStuff/device_xiaomi_sm6150-common.git|16|device/xiaomi/sm6150-common"
        "https://github.com/RapStuff/device_xiaomi_miuicamera-sweet.git|16|device/xiaomi/miuicamera-sweet"
        "https://github.com/RapStuff/vendor_xiaomi_sweet.git|16|vendor/xiaomi/sweet"
        "https://github.com/RapStuff/vendor_xiaomi_sm6150-common.git|16|vendor/xiaomi/sm6150-common"
        "https://github.com/RapStuff/vendor_xiaomi_miuicamera-sweet.git|16|vendor/xiaomi/miuicamera-sweet"
        "https://github.com/RapStuff/kernel_xiaomi_sweet.git|16.0|kernel/xiaomi/sm6150"
        "https://github.com/RapStuff/android_hardware_xiaomi.git|lineage-23.1|hardware/xiaomi"
        "https://github.com/Cilok-LAB/android_hardware_dolby.git|lineage-23.1|hardware/dolby"
        "https://github.com/SoulEye-sweet/packages_apps_ViPER4AndroidFX.git|bq2|packages/apps/ViPER4AndroidFX"
    )
}

setup_ksu_sweet() {
    local kernel_dir="kernel/xiaomi/sm6150"
    local ksu_confirm

    echo -e "\n${CYAN}--- KernelSU Integration ---${NC}"
    if [ ! -d "$kernel_dir" ]; then
        echo -e "${RED}[!] Kernel directory ($kernel_dir) not found. Skipping KernelSU-Next integration.${NC}"
        return
    fi

    echo -n -e "${YELLOW}Do you want to integrate KernelSU-Next (hookless)? (y/n): ${NC}"
    read -n 1 -r ksu_confirm < /dev/tty
    echo -e "\n"

    if [[ "$ksu_confirm" =~ ^[Yy]$ ]]; then
        echo -e "${GREEN}[+] Integrating KernelSU-Next into $kernel_dir...${NC}"
        if (
            cd "$kernel_dir" &&
            curl -LSs "https://raw.githubusercontent.com/Sorayukii/KernelSU-Next/stable/kernel/setup.sh" | bash -s hookless
        ); then
            echo -e "${GREEN}[+] KernelSU-Next integration complete.${NC}"
        else
            echo -e "${RED}[!] KernelSU-Next integration failed.${NC}"
            exit 1
        fi
    else
        echo -e "${YELLOW}[i] KernelSU-Next integration skipped.${NC}"
    fi
}

if [[ "${BASH_SOURCE[0]:-$0}" == "$0" ]]; then
    set -uo pipefail

    if [ -f "${BASH_SOURCE[0]:-}" ]; then
        script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
        if [ -f "$script_dir/sync.sh" ]; then
            exec bash "$script_dir/sync.sh" sweet "$@"
        fi
    fi

    curl -fsSL "https://raw.githubusercontent.com/RapStuff/local_manifest/refs/heads/main/sync.sh" | bash -s -- sweet "$@"
fi
