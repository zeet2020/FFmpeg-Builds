#!/bin/bash

SCRIPT_REPO="https://github.com/Netflix/vmaf.git"
SCRIPT_COMMIT="cf677baaa039723876fff8c2677164f25102e684"

# Vulkan fork of libvmaf, built instead of the above with the `vulkan-vmaf` addin.
SCRIPT_REPO2="https://github.com/Xaymar/vmaf.git"
SCRIPT_COMMIT2="3916040a5cfc481590cbb98ca85bbf05b13265f1"

vulkan_vmaf() {
    [[ $ADDINS_STR == *vulkan-vmaf* ]]
}

ffbuild_enabled() {
    return 0
}

ffbuild_depends() {
    echo base
    if vulkan_vmaf; then
        # headers & glslc for the Vulkan feature extractors
        echo vulkan
    fi
}

ffbuild_dockerdl() {
    default_dl netflix
    echo "git-mini-clone \"$SCRIPT_REPO2\" \"$SCRIPT_COMMIT2\" xaymar"
}

ffbuild_dockerbuild() {
    if vulkan_vmaf; then
        cd xaymar
    else
        cd netflix
    fi

    # Kill build of unused and broken tools
    echo > libvmaf/tools/meson.build

    mkdir build && cd build

    local myconf=(
        --prefix="$FFBUILD_PREFIX"
        --buildtype=release
        --default-library=static
        -Dbuilt_in_models=true
        -Denable_tests=false
        -Denable_docs=false
        -Denable_float=true
    )

    if vulkan_vmaf; then
        myconf+=( -Denable_vulkan=true )
    fi

    if [[ $TARGET == *32 ]]; then
        myconf+=(
            -Denable_avx512=false
            -Denable_asm=false
        )
    else
        myconf+=(
            -Denable_avx512=true
            -Denable_asm=true
        )
    fi

    if [[ $TARGET == win* || $TARGET == linux* ]]; then
        myconf+=(
            --cross-file=/cross.meson
        )
    else
        echo "Unknown target"
        return -1
    fi

    meson "${myconf[@]}" ../libvmaf || cat meson-logs/meson-log.txt
    ninja -j"$(nproc)"
    DESTDIR="$FFBUILD_DESTDIR" ninja install

    sed -i 's/Libs.private:/Libs.private: -lstdc++/; t; $ a Libs.private: -lstdc++' "$FFBUILD_DESTPREFIX"/lib/pkgconfig/libvmaf.pc
}

ffbuild_configure() {
    (( $(ffbuild_ffver) >= 501 )) || return 0
    echo --enable-libvmaf
}

ffbuild_unconfigure() {
    echo --disable-libvmaf
}
