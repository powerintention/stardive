#!/usr/bin/env bash
# Synthetic CPU test, no personal documents, no device connection or reuse of the runner.
set -euo pipefail
export LC_ALL=C
root="$PWD"
cd "$RUNNER_TEMP"
work=$(mktemp -d)
cd "$work"
repo="https://huggingface.co/ggml-org/SmolVLM-500M-Instruct-GGUF/resolve/72e986006ef53e37cdd3f6d4241c90b0f01df376"
for file in SmolVLM-500M-Instruct-Q8_0.gguf mmproj-SmolVLM-500M-Instruct-Q8_0.gguf; do
  curl -fsSL --max-time 180 --retry 2 -o "$file" "$repo/$file?download=true"
done
sha256sum -c <<'END'
9d4612de6a42214499e301494a3ecc2be0abdd9de44e663bda63f1152fad1bf4  SmolVLM-500M-Instruct-Q8_0.gguf
d1eb8b6b23979205fdf63703ed10f788131a3f812c7b1f72e0119d5d81295150  mmproj-SmolVLM-500M-Instruct-Q8_0.gguf
END
for dep in llama.cpp/1a03cf47f67be591699d1f0f7ca28e1ed6eb8c7e whisper.cpp/9386f239401074690479731c1e41683fbbeac557; do
  curl -fsSL --retry 3 "https://codeload.github.com/ggml-org/${dep%/*}/tar.gz/${dep#*/}" | tar xz
  mv "${dep%/*}-${dep#*/}" "${dep%/*}"
done
cp "$root/App/PINative.cpp" "$root/App/PINative.h" "$root/tools/pi-runtime-check.cpp" llama.cpp/
cat >> llama.cpp/CMakeLists.txt <<'END'

add_subdirectory(tools/mtmd)
add_executable(piprobe PINative.cpp pi-runtime-check.cpp ../whisper.cpp/src/whisper.cpp)
target_include_directories(piprobe PRIVATE ../whisper.cpp/include tools/mtmd include ggml/include)
target_compile_definitions(piprobe PRIVATE WHISPER_VERSION="1.8.4")
target_compile_features(piprobe PRIVATE cxx_std_17)
target_link_libraries(piprobe PRIVATE mtmd llama ggml)
END
cmake -S llama.cpp -B out -G Ninja -DCMAKE_BUILD_TYPE=Release -DGGML_NATIVE=ON -DGGML_OPENMP=OFF -DGGML_BLAS=OFF -DLLAMA_BUILD_COMMON=OFF -DLLAMA_BUILD_TOOLS=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF
cmake --build out -j 4 --target piprobe
python3 - <<'PY'
import zlib,struct
def png(name,rgb):
    width=320
    pack=lambda n:struct.pack('>I',n)
    chunk=lambda k,d:pack(len(d))+k+d+pack(zlib.crc32(k+d))
    rows=[]
    for y in range(width):
        line=b'\0'+b''.join(bytes(rgb) if (x-160)**2+(y-160)**2<130**2 else b'\xff'*3 for x in range(width))
        rows.append(line)
    out=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',pack(width)*2+bytes([8,2,0,0,0]))+chunk(b'IDAT',zlib.compress(b''.join(rows)))+chunk(b'IEND',b'')
    open(name,'wb').write(out)
png('a.png',(255,0,0))
png('b.png',(0,0,255))
PY
probe=$(find out -type f -name piprobe -print -quit)
timeout 300 "$probe" SmolVLM-500M-Instruct-Q8_0.gguf mmproj-SmolVLM-500M-Instruct-Q8_0.gguf
