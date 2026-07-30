#!/bin/sh
set -eu

root=/opt/verifybamid
fixture="$root/share/testdata"
svd="$fixture/hapmap_3.3.b37.dat"
reference="$fixture/chr20.fa.gz"

new_tmpdir() {
    smoke_tmp=$(mktemp -d /tmp/taf-verifybamid-XXXXXX)
    trap 'rm -rf "$smoke_tmp"' EXIT HUP INT TERM
}

check_estimate() {
    prefix=$1
    test -s "$prefix.selfSM"
    test -s "$prefix.Ancestry"
    grep -F '#SEQ_ID' "$prefix.selfSM" >/dev/null
    grep -F 'ContaminatingSample' "$prefix.Ancestry" >/dev/null
    awk -F '\t' '
        NR == 2 {
            if (($4 + 0) < 1) exit 1
            if ($5 != "NA" && ($5 + 0) < 1) exit 1
            if (($7 + 0) < 0 || ($7 + 0) > 1) exit 1
            seen = 1
        }
        END { if (!seen) exit 1 }
    ' "$prefix.selfSM"
    awk -F '\t' '
        NR > 1 {
            if ($1 !~ /^[0-9]+$/) exit 1
            if ($2 == "" || $3 == "") exit 1
            seen = 1
        }
        END { if (!seen) exit 1 }
    ' "$prefix.Ancestry"
}

make_svd_panel() {
    input=$1
    output=$2
    awk '
        /^#/ { print; next }
        { rows[++n] = $0 }
        END {
            for (i = 1; i <= 5040; i++) {
                nf = split(rows[((i - 1) % n) + 1], fields, "\t")
                fields[2] = 100000 + i
                fields[3] = "taf" i
                line = fields[1]
                for (j = 2; j <= nf; j++) line = line "\t" fields[j]
                print line
            }
        }
    ' "$input" > "$output"
}

mode=${1:-}

case "$mode" in
    identity)
        new_tmpdir
        VerifyBamID --help >"$smoke_tmp/help.txt" 2>&1 || true
        grep -F 'VerifyBamID2: A robust tool' "$smoke_tmp/help.txt" >/dev/null
        grep -F 'Version:2.0.1' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--BamFile' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--PileupFile' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--GramSVD' "$smoke_tmp/help.txt" >/dev/null
        grep -F 'upstream_release=2.0.3' "$root/share/doc/verifybamid/source.txt" >/dev/null
        grep -F 'runtime_banner=2.0.1' "$root/share/doc/verifybamid/source.txt" >/dev/null
        grep -F 'phone_home=disabled-by-taffish-build-patch' "$root/share/doc/verifybamid/source.txt" >/dev/null
        grep -F 'plain_char=signed-for-upstream-missing-genotype-sentinel' "$root/share/doc/verifybamid/source.txt" >/dev/null
        test -s "$root/resource/1000g.phase3.100k.b38.vcf.gz.dat.UD"
        test -s "$root/resource/hgdp.100k.b38.vcf.gz.dat.UD"
        test -s "$root/resource/exome/1000g.phase3.10k.b38.exome.vcf.gz.dat.UD"
        Rscript -e 'stopifnot(requireNamespace("ggplot2", quietly=TRUE), requireNamespace("scales", quietly=TRUE))'
        ldd "$(command -v VerifyBamID)" >"$smoke_tmp/ldd.txt"
        if grep -F 'not found' "$smoke_tmp/ldd.txt"; then exit 1; fi
        ;;
    bam)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --BamFile "$fixture/test.bam" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --NumPC 2 \
            --NumThread 1 \
            --OutputPileup \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        test -s "$smoke_tmp/result.Pileup"
        awk 'NF >= 5 { seen = 1 } END { if (!seen) exit 1 }' "$smoke_tmp/result.Pileup"
        ;;
    cram)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --BamFile "$fixture/test.cram" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    pileup)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --PileupFile "$fixture/result.Pileup" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    long-pileup)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --PileupFile "$fixture/test.LongRead.pileup" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    legacy-paths)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --PileupFile "$fixture/result.Pileup" \
            --UDPath "$svd.UD" \
            --MeanPath "$svd.mu" \
            --BedPath "$svd.bed" \
            --Reference "$reference" \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    within-ancestry)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --PileupFile "$fixture/result.Pileup" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --WithinAncestry \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    fix-pc)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --PileupFile "$fixture/result.Pileup" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --FixPC 0.034756:0.0193 \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    fix-alpha)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --PileupFile "$fixture/result.Pileup" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --FixAlpha 0.1 \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    known-af)
        new_tmpdir
        VerifyBamID \
            --DisableSanityCheck \
            --PileupFile "$fixture/result.Pileup" \
            --SVDPrefix "$svd" \
            --Reference "$reference" \
            --KnownAF "$fixture/known-af.bed" \
            --NumPC 2 \
            --NumThread 1 \
            --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        ;;
    svd)
        new_tmpdir
        make_svd_panel "$fixture/test_readvcf.vcf" "$smoke_tmp/panel.vcf"
        VerifyBamID \
            --RefVCF "$smoke_tmp/panel.vcf" \
            --IncludeChr 20 \
            --SkipMinSampleCountCheck \
            --NumSVDPCs 2 \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        test -s "$smoke_tmp/panel.vcf.UD"
        test -s "$smoke_tmp/panel.vcf.mu"
        test -s "$smoke_tmp/panel.vcf.bed"
        test -s "$smoke_tmp/panel.vcf.V"
        awk -F '\t' '$1 == 20 { seen = 1 } END { if (!seen) exit 1 }' "$smoke_tmp/panel.vcf.bed"
        ;;
    gram-svd)
        new_tmpdir
        make_svd_panel "$fixture/test_readvcf.vcf" "$smoke_tmp/panel.vcf"
        VerifyBamID \
            --RefVCF "$smoke_tmp/panel.vcf" \
            --IncludeChr 20 \
            --SkipMinSampleCountCheck \
            --NumSVDPCs 2 \
            --GramSVD \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        test -s "$smoke_tmp/panel.vcf.UD"
        test -s "$smoke_tmp/panel.vcf.mu"
        test -s "$smoke_tmp/panel.vcf.bed"
        test -s "$smoke_tmp/panel.vcf.V"
        awk -F '\t' '$1 == 20 { seen = 1 } END { if (!seen) exit 1 }' "$smoke_tmp/panel.vcf.bed"
        ;;
    plot-1000g)
        new_tmpdir
        run.plot.sh \
            -i "$fixture/sample-pcs.tsv" \
            -o "$smoke_tmp/pcs" \
            -r 1000g \
            -g grey \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        test -s "$smoke_tmp/pcs.pdf"
        grep -a -F '%PDF-' "$smoke_tmp/pcs.pdf" >/dev/null
        ;;
    plot-hgdp)
        new_tmpdir
        run.plot.sh \
            -i "$fixture/sample-pcs.tsv" \
            -o "$smoke_tmp/pcs" \
            -r hgdp \
            -g color \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        test -s "$smoke_tmp/pcs.pdf"
        grep -a -F '%PDF-' "$smoke_tmp/pcs.pdf" >/dev/null
        ;;
    *)
        echo "usage: $0 {identity|bam|cram|pileup|long-pileup|legacy-paths|within-ancestry|fix-pc|fix-alpha|known-af|svd|gram-svd|plot-1000g|plot-hgdp}" >&2
        exit 2
        ;;
esac
