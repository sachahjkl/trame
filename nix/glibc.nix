{pkgs}: let
  # The Debian 10 amd64 package index pins both headers and target libraries.
  deb = path: sha256:
    pkgs.fetchurl {
      url = "https://archive.debian.org/debian/${path}";
      inherit sha256;
    };
  packages = [
    (deb "pool/main/g/glibc/libc6_2.28-10+deb10u1_amd64.deb" "0ee0f0bfcd7b59ffda1dbc76ef58fa79512913204f2a336206467bfbf45bc69f")
    (deb "pool/main/g/glibc/libc6-dev_2.28-10+deb10u1_amd64.deb" "76b8413920d91a9a4289f99839933d0d30095e0ec12b05bb4f1a7f27e5ef4a55")
    (deb "pool/main/l/linux/linux-libc-dev_4.19.249-2_amd64.deb" "c512f30f5abe413464b79ed23b54958df8cc104446c3ae93d83d28e23728a571")
    (deb "pool/main/g/gcc-8/libgcc1_8.3.0-6_amd64.deb" "b1bb7611f3372732889d502cb1d09fe572b5fbb5288a4a8b1ed0363fecc3555a")
    (deb "pool/main/g/gcc-8/libgcc-8-dev_8.3.0-6_amd64.deb" "a52d5216858c7185bc245e52ad95a6ad515d087bc25e8556df06c5626b41a837")
    (deb "pool/main/f/fontconfig/libfontconfig1_2.13.1-2_amd64.deb" "6766d0bcfc615fb15542efb5235d38237ccaec4c219beb84dbd22d1662ccea8f")
    (deb "pool/main/f/freetype/libfreetype6_2.9.1-3+deb10u3_amd64.deb" "62ff9861ddb6c25d4e473238eb5561316adc570cc4836c93f30cf1f441f58239")
    (deb "pool/main/e/expat/libexpat1_2.2.6-2+deb10u4_amd64.deb" "57487f376fd22c3f104355f9febb8ff2f52f3c1b02aaaca63a2248fec68c9a74")
    (deb "pool/main/libp/libpng1.6/libpng16-16_1.6.36-6_amd64.deb" "82a252478465521cde9d5af473df01ed79f16e912effc5971892a574e9113500")
    (deb "pool/main/z/zlib/zlib1g_1.2.11.dfsg-1+deb10u1_amd64.deb" "a14bcffc39528f422625715cb8c05a921b283bc4d37e27c6db8d77106cd7d8a9")
    (deb "pool/main/a/alsa-lib/libasound2_1.1.8-1_amd64.deb" "6cc281b4a6d1faffe4fc6d83ec71365c1af0ee6d7806fa122fef00f85a0dde62")
    (deb "pool/main/o/opus/libopus0_1.3-1_amd64.deb" "78d2d72932f9749012cf356e8699f5f56c4a707eeb1f18c44b59928af7ac5876")
    (deb "pool/main/u/util-linux/libuuid1_2.33.1-0.1_amd64.deb" "90b90bef4593d4f347fb1e74a63c5609daa86d4c5003b14e85f58628d6c118b2")
    (deb "pool/main/b/bzip2/libbz2-1.0_1.0.6-9.2~deb10u1_amd64.deb" "238193cbaa71cc5365ef2aa5ad45de8521ac38dd54f4ab53bafa7de15046fa89")
  ];
  sysroot =
    pkgs.runCommand "froment-glibc-2.28-amd64" {
      nativeBuildInputs = [pkgs.binutils-unwrapped pkgs.xz];
      dontFixup = true;
    } ''
      set -o pipefail
      mkdir -p "$out"
      for package in ${pkgs.lib.escapeShellArgs packages}; do
        ar p "$package" data.tar.xz | tar -xJ -C "$out" --no-same-owner
      done
      cd "$out/usr/lib/x86_64-linux-gnu"
      ln -s libfontconfig.so.1 libfontconfig.so
      ln -s libopus.so.0 libopus.so
      ln -s libasound.so.2 libasound.so
      while IFS= read -r -d "" link; do
        target=$(readlink "$link")
        ln -sfnr "$out$target" "$link"
      done < <(find "$out" -type l -lname '/*' -print0)
      for link in "$out"/usr/lib/gcc/*/*/libgcc_s.so.1 "$out"/lib64/ld-linux-x86-64.so.2; do
        resolved=$(realpath -e "$link")
        case "$resolved" in
          "$out"/*) ;;
          *) echo "Target library resolves outside the sysroot: $link" >&2; exit 1 ;;
        esac
      done
    '';
  cc =
    pkgs.runCommand "froment-cc-glibc-2.28" {
      nativeBuildInputs = [pkgs.makeBinaryWrapper];
      passthru = {inherit sysroot;};
    } ''
      makeBinaryWrapper ${pkgs.clang.cc}/bin/clang "$out/bin/froment-cc" \
        --add-flags "--target=x86_64-linux-gnu --sysroot=${sysroot} --gcc-toolchain=${sysroot}/usr" \
        --add-flags "--start-no-unused-arguments --ld-path=${pkgs.binutils-unwrapped}/bin/ld -Wl,--dynamic-linker,/lib64/ld-linux-x86-64.so.2 -Wl,-rpath-link,${sysroot}/lib/x86_64-linux-gnu:${sysroot}/usr/lib/x86_64-linux-gnu --end-no-unused-arguments"
    '';
in
  cc
