# Official fixed source; keep Debian 12 compatibility. Apt security revisions may
# drift on rebuild; package versions are captured in each final image receipt.
# Bundled HTSlib >=1.25 is required by upstream 2.1.0; no distro-version fallback.
# Build gates are identity/linkage/tiny checks only. Full regression and PDF
# rendering run after the image build on each native platform.
ARG VERIFYBAMID_VERSION=2.1.0
ARG VERIFYBAMID_COMMIT=d1a117e6b009fded605efe1ecc517c3948701408
ARG VERIFYBAMID_SOURCE_SHA256=4856a4b9ddd5003b3ac41113880fc09a7e0d132e8c3d962d3a62ad12263dcc0c

FROM debian:12-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e AS builder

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
        libcurl4-gnutls-dev libssl-dev liblzma-dev patch samtools zlib1g-dev; do \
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
    curl --retry 5 --retry-delay 2 --retry-all-errors -fsSL \
      https://github.com/samtools/htslib/releases/download/1.25/htslib-1.25.tar.bz2 -o /tmp/build/htslib.tar.bz2; \
    echo '158c271e4e2986bb2dd11283b640edc10c56695b293df77a109ce99480303730  /tmp/build/htslib.tar.bz2' | sha256sum -c -; \
    curl --retry 5 --retry-delay 2 --retry-all-errors -fsSL \
      https://github.com/ebiggers/libdeflate/releases/download/v1.26/libdeflate-1.26.tar.gz -o /tmp/build/libdeflate.tar.gz; \
    echo '125856d4656e0feab660f94842f835923410c9281fedbcee64598c918da42b5a  /tmp/build/libdeflate.tar.gz' | sha256sum -c -; \
    cmake -S . -B build \
      -DUSE_SYSTEM_HTSLIB=OFF \
      -DHTSLIB_SOURCE=/tmp/build/htslib.tar.bz2 \
      -DLIBDEFLATE_SOURCE=/tmp/build/libdeflate.tar.gz \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_FLAGS=-fsigned-char \
      -DCMAKE_CXX_FLAGS=-fsigned-char; \
    jobs="$(nproc)"; \
    if [ "$jobs" -gt 4 ]; then jobs=4; fi; \
    cmake --build build --parallel "$jobs"; \
    bin/TestReadVcf resource/test/test_readvcf.vcf; \
    bin/TestHtslibFeatures lzma bzip2 libcurl s3 gcs libdeflate; \
    status=0; help="$(bin/VerifyBamID --help 2>&1)" || status=$?; \
    test "$status" -eq 1; \
    printf '%s\n' "$help" | grep -F 'Version:2.1.0' >/dev/null; \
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
    install -m 0644 resource/test/test.twoRG.bam "$fixture/test.twoRG.bam"; \
    install -m 0644 resource/test/test.twoRG.bam.bai "$fixture/test.twoRG.bam.bai"; \
    bin/MethylateTestBam "$fixture/test.bam" "$fixture/test.methyl.bam"; \
    cmake -DMODE=setup -DMAKE_DATA=/tmp/build/src/bin/MakeLongReadTestData \
      -DTEST_DIR="$fixture/long-read" -P TestLongReadPileup.cmake; \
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
    tar -xOf /tmp/build/htslib.tar.bz2 htslib-1.25/LICENSE \
      > "$install_root/share/licenses/verifybamid/HTSlib-LICENSE"; \
    tar -xOf /tmp/build/libdeflate.tar.gz libdeflate-1.26/COPYING \
      > "$install_root/share/licenses/verifybamid/libdeflate-COPYING"; \
    install -m 0644 /usr/share/common-licenses/GPL-3 \
      "$install_root/share/licenses/verifybamid/GPL-3.0.txt"; \
    { \
      echo "VerifyBamID2 ${VERIFYBAMID_VERSION}"; \
      echo "upstream_release=${VERIFYBAMID_VERSION}"; \
      echo "upstream_tag=v${VERIFYBAMID_VERSION}"; \
      echo "upstream_commit=${VERIFYBAMID_COMMIT}"; \
      echo "source=https://github.com/Griffan/VerifyBamID/archive/refs/tags/v${VERIFYBAMID_VERSION}.tar.gz"; \
      echo "source_sha256=${VERIFYBAMID_SOURCE_SHA256}"; \
      echo "runtime_banner=2.1.0"; \
      echo "phone_home=disabled-by-taffish-build-patch"; \
      echo "phone_home_patch_sha256=$(sha256sum /tmp/disable-phone-home.patch | awk '{print $1}')"; \
      echo "plain_char=signed-for-upstream-missing-genotype-sentinel"; \
      echo "build=official source with telemetry-only patch; signed-char compatibility flag; upstream bundled static HTSlib 1.25/libdeflate 1.26; native linux/amd64 and linux/arm64"; \
      echo "htslib=1.25 sha256:158c271e4e2986bb2dd11283b640edc10c56695b293df77a109ce99480303730"; \
      echo "libdeflate=1.26 sha256:125856d4656e0feab660f94842f835923410c9281fedbcee64598c918da42b5a"; \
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

FROM debian:12-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e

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
        libcurl3-gnutls libgomp1 libssl3 liblzma5 mawk r-base-core \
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
    /opt/verifybamid/share/testdata/verifybamid-smoke.sh identity

ENV TAFFISH_ENV=TAFFISH \
    TAFFISH_NAME=verifybamid \
    TAFFISH_VERSION=${VERIFYBAMID_VERSION} \
    TAFFISH_RELEASE=1

WORKDIR /work
