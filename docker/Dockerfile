ARG VERIFYBAMID_VERSION=2.0.3
ARG VERIFYBAMID_COMMIT=1f6e1f35d0164f0b1d8fea322cbf0fdf4786b5f8
ARG VERIFYBAMID_SOURCE_SHA256=ac0189793e85eb1982f7ce7e801957b540d85caa3d7de07dcbca3f9f819e0ea6

FROM debian:12-slim AS builder

ARG VERIFYBAMID_VERSION
ARG VERIFYBAMID_COMMIT
ARG VERIFYBAMID_SOURCE_SHA256
ENV DEBIAN_FRONTEND=noninteractive

RUN set -eux; \
    apt-get -o Acquire::Retries=5 update; \
    attempt=1; \
    until apt-get -o Acquire::Retries=5 -o Acquire::http::Pipeline-Depth=0 \
      install -y --no-install-recommends \
        build-essential ca-certificates cmake curl libbz2-dev \
        libcurl4-gnutls-dev libhts-dev liblzma-dev patch samtools zlib1g-dev; do \
      if [ "$attempt" -ge 5 ]; then exit 1; fi; \
      attempt=$((attempt + 1)); \
      sleep 5; \
      apt-get -o Acquire::Retries=5 update; \
    done; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

WORKDIR /tmp/build

COPY docker/disable-phone-home.patch /tmp/disable-phone-home.patch

RUN set -eux; \
    curl --retry 5 --retry-delay 2 --retry-all-errors -fsSL \
      "https://github.com/Griffan/VerifyBamID/archive/refs/tags/v${VERIFYBAMID_VERSION}.tar.gz" \
      -o verifybamid.tar.gz; \
    echo "${VERIFYBAMID_SOURCE_SHA256}  verifybamid.tar.gz" | sha256sum -c -; \
    mkdir src; \
    tar -xzf verifybamid.tar.gz -C src --strip-components=1; \
    cd src; \
    patch -p1 < /tmp/disable-phone-home.patch; \
    test "$(grep -Fc 'PhoneHome::completionStatus(compStatus.c_str());' main.cpp)" -eq 2; \
    if grep -F 'PhoneHome::completionStatus(compStatus.c_str(),"VerifyBamID2")' main.cpp; then exit 1; fi; \
    cmake -S . -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_FLAGS=-fsigned-char \
      -DCMAKE_CXX_FLAGS=-fsigned-char; \
    jobs="$(nproc)"; \
    if [ "$jobs" -gt 4 ]; then jobs=4; fi; \
    cmake --build build --parallel "$jobs"; \
    bin/TestReadVcf resource/test/test_readvcf.vcf; \
    bin/TestGramSVD; \
    help="$(bin/VerifyBamID --help 2>&1 || true)"; \
    printf '%s\n' "$help" | grep -F 'Version:2.0.1' >/dev/null; \
    printf '%s\n' "$help" | grep -F -- '--GramSVD' >/dev/null

RUN set -eux; \
    cd /tmp/build/src; \
    install_root=/opt/verifybamid; \
    fixture="$install_root/share/testdata"; \
    mkdir -p \
      "$install_root/bin" \
      "$install_root/resource" \
      "$install_root/share/doc/verifybamid" \
      "$install_root/share/licenses/verifybamid" \
      "$fixture"; \
    install -m 0755 bin/VerifyBamID "$install_root/bin/VerifyBamID"; \
    install -m 0755 bin/run.plot.sh "$install_root/bin/run.plot.sh"; \
    install -m 0644 bin/Plot.R "$install_root/bin/Plot.R"; \
    cp -a resource/. "$install_root/resource/"; \
    rm -rf "$install_root/resource/test"; \
    install -m 0644 resource/test/chr20.fa.gz "$fixture/chr20.fa.gz"; \
    install -m 0644 resource/test/chr20.fa.gz.fai "$fixture/chr20.fa.gz.fai"; \
    install -m 0644 resource/test/chr20.fa.gz.gzi "$fixture/chr20.fa.gz.gzi"; \
    samtools view -b \
      -o "$fixture/test.bam" \
      resource/test/test.bam 20:2500000-3000000; \
    samtools index "$fixture/test.bam"; \
    install -m 0644 resource/test/expected/result.Pileup "$fixture/result.Pileup"; \
    install -m 0644 resource/test/test.LongRead.pileup "$fixture/test.LongRead.pileup"; \
    install -m 0644 resource/test/hapmap_3.3.b37.dat.UD "$fixture/hapmap_3.3.b37.dat.UD"; \
    install -m 0644 resource/test/hapmap_3.3.b37.dat.mu "$fixture/hapmap_3.3.b37.dat.mu"; \
    install -m 0644 resource/test/hapmap_3.3.b37.dat.bed "$fixture/hapmap_3.3.b37.dat.bed"; \
    install -m 0644 resource/test/hapmap_3.3.b37.dat.V "$fixture/hapmap_3.3.b37.dat.V"; \
    install -m 0644 resource/test/test_readvcf.vcf "$fixture/test_readvcf.vcf"; \
    samtools view -C -T resource/test/chr20.fa.gz \
      -o "$fixture/test.cram" "$fixture/test.bam"; \
    samtools index "$fixture/test.cram"; \
    samtools quickcheck "$fixture/test.bam" "$fixture/test.cram"; \
    paste resource/test/hapmap_3.3.b37.dat.bed resource/test/hapmap_3.3.b37.dat.mu \
      | awk 'BEGIN { OFS="\t" } { print $1, $2, $3, $4, $5, $7 / 2 }' \
      > "$fixture/known-af.bed"; \
    printf 'TAFFISH-smoke\t0.034756\t0.0193\n' > "$fixture/sample-pcs.tsv"; \
    install -m 0644 README.md "$install_root/share/doc/verifybamid/README.md"; \
    install -m 0644 /tmp/disable-phone-home.patch \
      "$install_root/share/doc/verifybamid/disable-phone-home.patch"; \
    sed -n '1,45p' params.cpp \
      > "$install_root/share/licenses/verifybamid/params-license-header.txt"; \
    sed -n '1,60p' Random.cpp \
      > "$install_root/share/licenses/verifybamid/random-license-header.txt"; \
    sed -n '1,18p' MathGold.cpp \
      > "$install_root/share/licenses/verifybamid/mathgold-source-notice.txt"; \
    sed -n '1,12p' Eigen/Core \
      > "$install_root/share/licenses/verifybamid/eigen-license-header.txt"; \
    install -m 0644 /usr/share/common-licenses/GPL-3 \
      "$install_root/share/licenses/verifybamid/GPL-3.0.txt"; \
    { \
      echo "VerifyBamID2 ${VERIFYBAMID_VERSION}"; \
      echo "upstream_release=${VERIFYBAMID_VERSION}"; \
      echo "upstream_tag=v${VERIFYBAMID_VERSION}"; \
      echo "upstream_commit=${VERIFYBAMID_COMMIT}"; \
      echo "source=https://github.com/Griffan/VerifyBamID/archive/refs/tags/v${VERIFYBAMID_VERSION}.tar.gz"; \
      echo "source_sha256=${VERIFYBAMID_SOURCE_SHA256}"; \
      echo "runtime_banner=2.0.1"; \
      echo "phone_home=disabled-by-taffish-build-patch"; \
      echo "phone_home_patch_sha256=$(sha256sum /tmp/disable-phone-home.patch | awk '{print $1}')"; \
      echo "plain_char=signed-for-upstream-missing-genotype-sentinel"; \
      echo "build=official source with telemetry-only patch; signed-char compatibility flag; system HTSlib; native linux/amd64 and linux/arm64"; \
      echo "resources=official 1000g, HGDP, and exome SVD panels from tag v${VERIFYBAMID_VERSION}"; \
      echo "test_fixture=official tag v${VERIFYBAMID_VERSION} BAM subset at chr20:2500000-3000000 plus derived CRAM"; \
      echo "upstream_license=README and runtime declare MIT; bundled source carries GPL-3.0-or-later, BSD, MPL-2.0, and additional notices"; \
      echo "cc=$(cc --version | sed -n '1p')"; \
    } > "$install_root/share/doc/verifybamid/source.txt"; \
    { \
      echo "VerifyBamID2's README and runtime banner declare the project MIT."; \
      echo "The tagged source also contains files with GPL-3.0-or-later, BSD,"; \
      echo "MPL-2.0, and additional source-specific notices. Representative"; \
      echo "headers and GPL-3.0 text are retained beside this note. The exact"; \
      echo "official source URL and checksum are recorded in source.txt."; \
    } > "$install_root/share/licenses/verifybamid/UPSTREAM-LICENSE-NOTES.txt"; \
    strip "$install_root/bin/VerifyBamID"; \
    chmod -R a+rX "$install_root"; \
    test -s "$fixture/test.cram.crai"; \
    test -s "$fixture/known-af.bed"; \
    test -s "$install_root/resource/1000g.phase3.100k.b38.vcf.gz.dat.UD"

FROM debian:12-slim

LABEL org.opencontainers.image.title="VerifyBamID2" \
      org.opencontainers.image.description="TAFFISH runtime for ancestry-agnostic DNA sample contamination estimation" \
      org.opencontainers.image.source="https://github.com/Griffan/VerifyBamID" \
      org.opencontainers.image.licenses="LicenseRef-VerifyBamID-Composite"

ARG VERIFYBAMID_VERSION
ARG VERIFYBAMID_COMMIT
ARG VERIFYBAMID_SOURCE_SHA256
ENV DEBIAN_FRONTEND=noninteractive \
    VERIFYBAMID_HOME=/opt/verifybamid \
    PATH=/opt/verifybamid/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

COPY --from=builder /opt/verifybamid /opt/verifybamid

RUN set -eux; \
    apt-get -o Acquire::Retries=5 update; \
    attempt=1; \
    until apt-get -o Acquire::Retries=5 -o Acquire::http::Pipeline-Depth=0 \
      install -y --no-install-recommends \
        bash ca-certificates coreutils findutils grep libc-bin libbz2-1.0 \
        libcurl3-gnutls libgomp1 libhts3 liblzma5 mawk r-base-core \
        r-cran-ggplot2 r-cran-scales sed zlib1g; do \
      if [ "$attempt" -ge 5 ]; then exit 1; fi; \
      attempt=$((attempt + 1)); \
      sleep 5; \
      apt-get -o Acquire::Retries=5 update; \
    done; \
    rm -rf \
      /var/lib/apt/lists/* \
      /var/cache/apt/archives/* \
      /root/.cache \
      /usr/share/doc/* \
      /usr/share/info/* \
      /usr/share/man/*

COPY docker/verifybamid-smoke.sh /opt/verifybamid/share/testdata/verifybamid-smoke.sh

RUN set -eux; \
    chmod 0755 /opt/verifybamid/share/testdata/verifybamid-smoke.sh; \
    ln -s /opt/verifybamid/bin/VerifyBamID /usr/local/bin/VerifyBamID; \
    ln -s /opt/verifybamid/bin/run.plot.sh /usr/local/bin/run.plot.sh; \
    grep -F "upstream_release=${VERIFYBAMID_VERSION}" \
      /opt/verifybamid/share/doc/verifybamid/source.txt >/dev/null; \
    grep -F "upstream_commit=${VERIFYBAMID_COMMIT}" \
      /opt/verifybamid/share/doc/verifybamid/source.txt >/dev/null; \
    grep -F "source_sha256=${VERIFYBAMID_SOURCE_SHA256}" \
      /opt/verifybamid/share/doc/verifybamid/source.txt >/dev/null; \
    /opt/verifybamid/share/testdata/verifybamid-smoke.sh identity; \
    rm -rf /tmp/taf-verifybamid-* /tmp/Rtmp*

ENV TAFFISH_ENV=TAFFISH \
    TAFFISH_NAME=verifybamid \
    TAFFISH_VERSION=${VERIFYBAMID_VERSION} \
    TAFFISH_RELEASE=1

WORKDIR /work
