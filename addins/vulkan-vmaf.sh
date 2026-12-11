#!/bin/bash
# Build libvmaf from the Xaymar/vmaf fork, which adds Vulkan feature extractors
# (see scripts.d/45-vmaf.sh). Off by default at run time: set VMAF_VULKAN=auto
# (or a Vulkan device index) to compute VMAF on the GPU, CPU otherwise.
