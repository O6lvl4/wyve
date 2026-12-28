# alive-tv and backend-tv (arm-tv) on LLVM's own nightly packages.
# docker build -t wyve-tv experiment/tv
FROM ubuntu:24.04
# apt.llvm.org is not always there: try again, and stop at once if a list cannot be had
RUN printf 'Acquire::Retries "8";\nAPT::Update::Error-Mode "any";\n' > /etc/apt/apt.conf.d/80-patient
RUN apt-get update -qq && apt-get install -y -qq ca-certificates curl
RUN curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key -o /etc/apt/keyrings/llvm.asc && \
    echo "deb [signed-by=/etc/apt/keyrings/llvm.asc] http://apt.llvm.org/noble/ llvm-toolchain-noble main" \
      > /etc/apt/sources.list.d/llvm.list && apt-get update -qq && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git cmake ninja-build g++-14 re2c z3 libz3-dev \
      llvm-24-dev clang-24 python3 zlib1g-dev libzstd-dev libcurl4-openssl-dev

ARG ALIVE2=ee33ab3
ARG ARMTV=117391d
ARG JOBS=6
RUN git clone -q https://github.com/AliveToolkit/alive2 /src/alive2 && git -C /src/alive2 checkout -q $ALIVE2 && \
    git clone -q -b arm-tv https://github.com/regehr/alive2 /src/arm-tv && git -C /src/arm-tv checkout -q $ARMTV

RUN cmake -G Ninja -S /src/alive2 -B /build/alive2 -DBUILD_TV=1 -DCMAKE_BUILD_TYPE=Release \
      -DLLVM_DIR=/usr/lib/llvm-24/lib/cmake/llvm -DCMAKE_CXX_COMPILER=g++-14 && \
    cmake --build /build/alive2 -j$JOBS --target alive-tv

# arm-tv reads headers that LLVM does not install, and files generated from its tables:
# take them from the commit the package was built from.
RUN set -e; V=$(dpkg-query -W -f '${Version}' llvm-24-dev | sed -E 's/.*\+([0-9a-f]{12})-.*/\1/'); \
    SHA=$(curl -fsSL https://github.com/llvm/llvm-project/commit/$V.patch | sed -n '1s/^From \([0-9a-f]*\) .*/\1/p'); \
    git init -q /src/llvm; cd /src/llvm; git remote add origin https://github.com/llvm/llvm-project; \
    git sparse-checkout set --no-cone /llvm/lib/Target/AArch64 /llvm/lib/Target/RISCV /llvm/include/llvm/Target \
      /llvm/include/llvm/TableGen /llvm/include/llvm/IR /llvm/include/llvm/CodeGen; \
    git fetch -q --depth 1 --filter=blob:none origin $SHA; git checkout -q FETCH_HEAD; \
    for A in AArch64 RISCV; do cd /src/llvm/llvm/lib/Target/$A; \
      gen() { /usr/lib/llvm-24/bin/llvm-tblgen -gen-$2 -I . -I .. -I /usr/lib/llvm-24/include -I /src/llvm/llvm/include $3 -o $1; }; \
      gen ${A}GenInstrInfo.inc instr-info $A.td; gen ${A}GenRegisterInfo.inc register-info $A.td; \
      gen ${A}GenSubtargetInfo.inc subtarget $A.td; gen ${A}GenSDNodeInfo.inc sd-node-info $A.td; \
      gen ${A}GenRegisterBank.inc register-bank $A.td; \
    done; \
    gen RISCVGenSearchableTables.inc searchable-tables RISCV.td; gen RISCVGenMacroFusion.inc macro-fusion-pred RISCV.td; \
    gen RISCVGenCompressInstEmitter.inc compress-inst-emitter RISCV.td; gen RISCVOptions.inc opt-parser-defs RISCVOptions.td; \
    cd ../AArch64; gen AArch64GenSystemOperands.inc searchable-tables AArch64.td

RUN T=/src/llvm/llvm/lib; cmake -G Ninja -S /src/arm-tv -B /build/arm-tv -DBUILD_TV=1 -DENABLE_ASLP=OFF -DCMAKE_BUILD_TYPE=Release \
      -DLLVM_DIR=/usr/lib/llvm-24/lib/cmake/llvm -DCMAKE_CXX_COMPILER=g++-14 \
      -DCMAKE_CXX_FLAGS="-I$T -I$T/Target/AArch64 -I$T/Target/RISCV" && \
    sed -i 's/-fno-exceptions/-fexceptions/g' /build/arm-tv/build.ninja && \
    cmake --build /build/arm-tv -j$JOBS --target backend-tv
RUN ln -s /build/alive2/alive-tv /build/arm-tv/backend-tv /usr/local/bin/
