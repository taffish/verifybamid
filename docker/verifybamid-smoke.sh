#!/bin/sh
set -eu

root=/opt/verifybamid
fixture="$root/share/testdata"
svd="$fixture/hapmap_3.3.b37.dat"
reference="$fixture/chr20.fa.gz"

new_tmpdir() {
    smoke_tmp=$(mktemp -d /tmp/taf-verifybamid-XXXXXX)
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    trap 'status=$?; trap - EXIT; if [ "$status" -ne 0 ]; then
        for log in "$smoke_tmp/"*.txt; do
            [ ! -f "$log" ] || { printf "\n%s\n" "$log"; tail -n 80 "$log"; } >&2 || :
        done
    fi
    rm -rf -- "$smoke_tmp" || { [ "$status" -ne 0 ] || status=1; }
    exit "$status"' EXIT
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
        status=0
        VerifyBamID --help >"$smoke_tmp/help.txt" 2>&1 || status=$?
        test "$status" -eq 1
        grep -F 'VerifyBamID2: A robust tool' "$smoke_tmp/help.txt" >/dev/null
        grep -E '^[[:space:]]*Version:2[.]1[.]0[[:space:]]*$' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--BamFile' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--PileupFile' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--ReadType' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--Methylation' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--ignoreRG' "$smoke_tmp/help.txt" >/dev/null
        grep -F -- '--GramSVD' "$smoke_tmp/help.txt" >/dev/null
        grep -F 'upstream_release=2.1.0' "$root/share/doc/verifybamid/source.txt" >/dev/null
        grep -F 'runtime_banner=2.1.0' "$root/share/doc/verifybamid/source.txt" >/dev/null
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
    methylation|ignore-rg)
        new_tmpdir
        if [ "$mode" = methylation ]; then
            input="$fixture/test.methyl.bam"
            option=--Methylation
        else
            input="$fixture/test.twoRG.bam"
            option=--ignoreRG
        fi
        VerifyBamID --DisableSanityCheck --BamFile "$input" --SVDPrefix "$svd" \
            --Reference "$reference" --NumPC 2 --NumThread 1 "$option" \
            --Output "$smoke_tmp/result" >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        grep -F -- "$option" "$smoke_tmp/stderr.txt" >/dev/null
        ;;
    long-bam|long-cram)
        new_tmpdir
        ext=${mode#long-}
        prefix="$fixture/long-read/reads"
        VerifyBamID --DisableSanityCheck --BamFile "$prefix.$ext" \
            --Reference "$prefix.fa" --SVDPrefix "$prefix" --WithinAncestry --FixPC 0:0 \
            --NumThread 1 --OutputPileup --Output "$smoke_tmp/result" \
            >"$smoke_tmp/stdout.txt" 2>"$smoke_tmp/stderr.txt"
        check_estimate "$smoke_tmp/result"
        grep -F 'Detected long reads' "$smoke_tmp/stderr.txt" >/dev/null
        grep -F 'Discarded 8 base(s)' "$smoke_tmp/stderr.txt" >/dev/null
        grep -F '5 of those were discarded' "$smoke_tmp/stderr.txt" >/dev/null
        ;;
    invalid-options)
        new_tmpdir
        for pair in 'ReadType:unknown' 'max-depth:-1' 'adjust-MQ:-2' 'DiscardNearIndel:-2'; do
            option=${pair%:*}
            value=${pair#*:}
            status=0
            VerifyBamID "--$option" "$value" >"$smoke_tmp/$option.txt" 2>&1 || status=$?
            test "$status" -eq 255
            grep -F -- "--$option must be" "$smoke_tmp/$option.txt" >/dev/null
        done
        ;;
    *)
        echo "usage: $0 {identity|bam|cram|pileup|long-pileup|legacy-paths|within-ancestry|fix-pc|fix-alpha|known-af|svd|gram-svd|plot-1000g|plot-hgdp|methylation|ignore-rg|long-bam|long-cram|invalid-options}" >&2
        exit 2
        ;;
esac
