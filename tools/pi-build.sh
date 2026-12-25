set -euo pipefail
mkdir -p PINative
root="$PWD"
cd "$RUNNER_TEMP"
for dep in llama.cpp/1a03cf47f67be591699d1f0f7ca28e1ed6eb8c7e whisper.cpp/9386f239401074690479731c1e41683fbbeac557; do
  curl -fsSL --retry 3 "https://codeload.github.com/ggml-org/${dep%/*}/tar.gz/${dep#*/}" | tar xz
  mv "${dep%/*}-${dep#*/}" "${dep%/*}"
done
cd llama.cpp
cat >> CMakeLists.txt <<'EOF'

add_subdirectory(tools/mtmd)
add_library(pivoice STATIC ../whisper.cpp/src/whisper.cpp)
target_include_directories(pivoice PRIVATE ../whisper.cpp/include)
target_compile_definitions(pivoice PRIVATE WHISPER_VERSION="1.8.4")
target_compile_features(pivoice PRIVATE cxx_std_17)
target_link_libraries(pivoice PRIVATE ggml)
EOF
cmake -S . -B out -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_SYSROOT=iphoneos -DCMAKE_OSX_DEPLOYMENT_TARGET=18.0 -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DGGML_NATIVE=OFF -DGGML_METAL=ON -DGGML_METAL_EMBED_LIBRARY=ON -DGGML_OPENMP=OFF -DGGML_ACCELERATE=ON -DGGML_BLAS=OFF -DLLAMA_BUILD_COMMON=OFF -DLLAMA_BUILD_TOOLS=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DGGML_CPU_ARM_ARCH=armv8.2-a+dotprod
cmake --build out -j 4 --target pivoice mtmd
xcrun libtool -static -o "$root/PINative/libPI.a" $(find out -name 'lib*.a')
cp ggml/include/*.h include/llama.h tools/mtmd/mtmd*.h ../whisper.cpp/include/whisper.h "$root/PINative/"
cat LICENSE ../whisper.cpp/LICENSE > "$root/PINative/NOTICE.txt"
