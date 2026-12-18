#!/bin/bash

load_kj7_repos() {
    local branch mtk_branch

    select_branch "https://github.com/RapStuff/android_device_tecno_kj7.git" "Shinkai" "android_device_tecno_kj7"
    branch="$SELECTED_BRANCH"
    select_branch "https://github.com/LineageOS/android_hardware_mediatek.git" "lineage-24.0" "android_hardware_mediatek"
    mtk_branch="$SELECTED_BRANCH"

    REPOS=(
        "https://github.com/RapStuff/android_device_tecno_kj7.git|${branch}|device/tecno/kj7"
        "https://github.com/RapStuff/android_vendor_tecno_kj7.git|lineage-24.0|vendor/tecno/kj7"
        "https://github.com/RapStuff/android_device_tecno_kj7-kernel.git|lineage-24.0|device/tecno/kj7-kernel"
        "https://github.com/RapStuff/android_device_leica_kj7.git|main|vendor/tecno/leicacamera"
        "https://github.com/RapStuff/android_device_dts_kj7.git|main|packages/apps/DtsSound"
        "https://github.com/LineageOS/android_hardware_mediatek.git|${mtk_branch}|hardware/mediatek"
        "https://github.com/LineageOS/android_device_mediatek_sepolicy_vndr.git|lineage-24.0|device/mediatek/sepolicy_vndr"
        "https://github.com/RapStuff/android_vendor_private_keys.git|lineage|vendor/lineage-priv/keys|optional"
        "https://github.com/RapStuff/shinkai_packages_apps_GameSpace.git|heptakaideka|packages/apps/GameSpace"
    )
}

if [[ "${BASH_SOURCE[0]:-$0}" == "$0" ]]; then
    set -uo pipefail

    if [ -f "${BASH_SOURCE[0]:-}" ]; then
        script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
        if [ -f "$script_dir/sync.sh" ]; then
            exec bash "$script_dir/sync.sh" kj7 "$@"
        fi
    fi

    curl -fsSL "https://raw.githubusercontent.com/RapStuff/local_manifest/refs/heads/main/sync.sh" | bash -s -- kj7 "$@"
fi
