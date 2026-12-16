# Regenerate the Vulkan and Direct3D helper procedures

Use the [Odin checkout](https://github.com/sachahjkl/Odin) at
`746fb85303f7740eb4116af35a994712043fc0e1`. Its `vendor/vulkan/_gen/create_vulkan_odin_wrapper.py` generates
`vendor/vulkan/core.odin` from the Khronos headers. Use the checked-in Odin output to keep the Vulkan header version.
The Direct3D inputs are the `vendor/directx/d3d11` and `vendor/directx/d3d12` folders in the same checkout.

From the Trame root, set `odin_root` to that checkout. Set `scratch` to an empty working directory.
Extract the original translator, apply the conversion patch and build it with the Odin compiler.

```sh
translator=odin2fm
git archive 3574a35bf166d99c647e6bf5984cd9202cc86c50 "tools/$translator" | tar -x -C "$scratch"
git -C "$scratch" apply --unidiff-zero "$PWD/tools/vendor_bindings/odin2fm.patch"
"$odin_root/odin" build "$scratch/tools/$translator" -out:"$scratch/$translator" -thread-count:2
```

Convert each input module into the working directory.

```sh
for module in vulkan directx/d3d11 directx/d3d12; do
    "$scratch/$translator" convert "$odin_root/vendor/$module" -out:"$scratch/vendor/$module" \
        -collection:vendor="$odin_root/vendor" -import-map:tools/vendor_bindings/imports.txt -skip-tests
done
```

Compare `vulkan/core.fm`, `directx/d3d11/d3d11.fm` and `directx/d3d12/d3d12.fm` against their copies in Trame's `vendor/`.
Copy those three outputs to Trame. The other files are outside this conversion.
