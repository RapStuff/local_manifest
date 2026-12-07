#!/bin/bash

load_xun_repos() {
    local branch

    select_branch "https://github.com/RapStuff/android_vendor_xiaomi_xun.git" "16.0" "android_vendor_xiaomi_xun"
    branch="$SELECTED_BRANCH"
    REPOS=(
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/android_hardware_qcom-caf_common.git|lineage-23.1|hardware/qcom-caf/common"
        "https://github.com/roms-experimental/android_packages_apps_DolbyAtmos.git|lineage-23.1|packages/apps/DolbyAtmos"
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/android_device_qcom_sepolicy_vndr.git|lineage-23.1-caf-sm6225|device/qcom/sepolicy_vndr/sm6225"
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/android_vendor_qcom_opensource_agm.git|lineage-23.1-caf-sm6225|hardware/qcom-caf/sm6225/audio/agm"
        "https://github.com/LineageOS/android_vendor_qcom_opensource_audioreach-graphservices.git|lineage-23.1-caf-sm8550|hardware/qcom-caf/sm6225/audio/graphservices"
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/android_vendor_qcom_opensource_arpal-lx.git|lineage-23.1-caf-sm6225|hardware/qcom-caf/sm6225/audio/pal"
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/android_hardware_qcom_audio-ar.git|lineage-23.1-caf-sm6225|hardware/qcom-caf/sm6225/audio/primary-hal"
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/android_vendor_qcom_opensource_data-ipa-cfg-mgr.git|lineage-23.1-caf-sm6225|hardware/qcom-caf/sm6225/data-ipa-cfg-mgr"
        "https://github.com/LineageOS/android_vendor_qcom_opensource_dataipa.git|lineage-23.1-caf-sm8550|hardware/qcom-caf/sm6225/dataipa"
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/hardware_qcom_display.git|lineage-23.1-caf-sm6225|hardware/qcom-caf/sm6225/display"
        "https://github.com/Xiaomi-Redmi-Pad-SE-Resources/android_device_xiaomi_sepolicy.git|lineage-22.2|device/xiaomi/sepolicy"
        "https://github.com/roms-experimental/android_hardware_xiaomi.git|lineage-23.1|hardware/xiaomi"
        "https://github.com/RapStuff/android_device_xiaomi_sm6225-common.git|16.0|device/xiaomi/sm6225-common"
        "https://github.com/RapStuff/android_vendor_xiaomi_sm6225-common.git|lineage-22.2|vendor/xiaomi/sm6225-common"
        "https://github.com/RapStuff/android_device_xiaomi_xun.git|16.0|device/xiaomi/xun"
        "https://github.com/RapStuff/android_vendor_xiaomi_xun.git|${branch}|vendor/xiaomi/xun"
        "https://github.com/RapStuff/android_device_xiaomi_xun-kernel.git|16.0|device/xiaomi/xun-kernel"
    )
}

setup_xun_links() {
    # Android QCOM CAF HALs require top-level pickup makefiles linked from qcom-caf/common.
    local links=(
        "os_pickup_aosp.mk|hardware/qcom/Android.mk"
        "os_pickup_sepolicy_vndr.mk|device/qcom/sepolicy_vndr/SEPolicy.mk"
        "os_pickup_qssi.bp|hardware/qcom-caf/msm8953/Android.bp"
        "os_pickup.bp|hardware/qcom-caf/msm8998/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sdm660/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sdm845/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm6225/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm8150/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm8250/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm8350/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm8450/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm8550/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm8650/Android.bp"
        "os_pickup_qssi.bp|hardware/qcom-caf/sm8750/Android.bp"
    )
    local entry src_rel dest_rel src_file dest_file dest_dir

    echo -e "\n${CYAN}--- Creating Linkfiles (Symlinks) ---${NC}"
    for entry in "${links[@]}"; do
        IFS="|" read -r src_rel dest_rel <<< "$entry"
        src_file="$PWD/hardware/qcom-caf/common/$src_rel"
        dest_file="$PWD/$dest_rel"
        dest_dir="$(dirname "$dest_file")"

        if [ -f "$src_file" ]; then
            mkdir -p "$dest_dir"
            ln -sf "$src_file" "$dest_file"
            echo -e "${GREEN}[+] Linked:${NC} $dest_file -> $src_file"
        else
            echo -e "${RED}[!] Source missing:${NC} $src_file"
        fi
    done
}

if [[ "${BASH_SOURCE[0]:-$0}" == "$0" ]]; then
    set -uo pipefail

    if [ -f "${BASH_SOURCE[0]:-}" ]; then
        script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
        if [ -f "$script_dir/sync.sh" ]; then
            exec bash "$script_dir/sync.sh" xun "$@"
        fi
    fi

    curl -fsSL "https://raw.githubusercontent.com/RapStuff/local_manifest/refs/heads/main/sync.sh" | bash -s -- xun "$@"
fi
