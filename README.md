# verifybamid

`verifybamid` packages upstream VerifyBamID2 for TAFFISH.

Package identity:

- name: `verifybamid`
- command: `taf-verifybamid`
- kind: `tool`
- version: `2.0.3-r1`
- image: `ghcr.io/taffish/verifybamid:2.0.3-r1`
- license: Apache-2.0 for this TAFFISH app
- upstream: VerifyBamID2 tag `v2.0.3`, commit
  `1f6e1f35d0164f0b1d8fea322cbf0fdf4786b5f8`
- runtime banner: `Version:2.0.1` as shipped in the upstream `v2.0.3` source

## What This App Packages

VerifyBamID2 estimates DNA sample contamination from BAM, CRAM, or a saved
pileup while jointly accounting for ancestry. It can use the upstream 1000
Genomes or HGDP SVD reference panels, accept a known allele-frequency file,
or generate a custom SVD panel from a genotype VCF.

This app builds the checksum-pinned official `v2.0.3` source against the
Debian HTSlib runtime. It preserves the upstream `VerifyBamID` CLI and PC-plot
helper. The only source patch disables the legacy completion-status PhoneHome
request; no scientific algorithm, option, or output path is changed.

The build also forces standard signed-`char` semantics on both architectures.
Upstream stores the `-1` missing-genotype sentinel in plain `char`; AArch64
otherwise treats that value as unsigned. This compiler compatibility flag makes
arm64 match the upstream-tested amd64 behavior, and the upstream VCF parser test
is run during every architecture build.

Upstream did not update `#define VERSION` when releasing `v2.0.3`, so the
binary still prints `Version:2.0.1`. TAFFISH package and provenance metadata
use the actual release version `2.0.3` and explicitly test both identities.

## Scope

This app supports:

- BAM and CRAM pileup through HTSlib
- reuse of a VerifyBamID2 pileup with `--PileupFile`
- default between-ancestry and optional `--WithinAncestry` models
- fixed ancestry coordinates with `--FixPC`
- fixed contamination with `--FixAlpha`
- known allele frequencies with `--KnownAF`
- custom SVD panel generation from VCF with PL, GL, or GT fallback
- standard Jacobi SVD and the `v2.0.3` memory-oriented `--GramSVD` path
- optional ancestry PC PDF plotting against 1000 Genomes or HGDP samples
- native `linux/amd64` and `linux/arm64` containers

This is a contamination-estimation runtime, not a sample-identity matching
workflow. It does not choose a reference assembly, build a production cohort
panel, align reads, sort/index alignments, or define QC acceptance thresholds.

## Container Contents

- `VerifyBamID`: upstream contamination and SVD command
- `run.plot.sh` and `Plot.R`: upstream PC plotting helper
- R, ggplot2, and scales for that helper
- HTSlib and its compression, TLS, curl, and OpenMP runtime libraries
- official 1000 Genomes, HGDP, and exome SVD resources from tag `v2.0.3`
- upstream documentation, source provenance, composite license notices, and
  the telemetry-only build patch plus signed-char compatibility record
- an upstream-derived fixture used only by independent offline smoke tests

`samtools` is used only in the builder to create the CRAM fixture and is not a
runtime command. VerifyBamID itself reads BAM/CRAM through HTSlib and does not
shell out to samtools, bcftools, or another bioinformatics executable.

## Usage

Show the TAFFISH and upstream help surfaces:

```sh
taf-verifybamid --help
taf-verifybamid -- --help
taf-verifybamid VerifyBamID --help
```

Upstream prints the requested help and then exits with status 1. That status is
the upstream CLI's own behavior, not a TAFFISH wrapper or container failure.

Estimate contamination from a GRCh38 BAM with the bundled 1000 Genomes
100,000-marker panel:

```sh
taf-verifybamid \
  --BamFile sample.bam \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --Reference GRCh38.fa \
  --NumPC 4 \
  --NumThread 8 \
  --Output sample.verifybamid
```

Use a CRAM with its matching reference:

```sh
taf-verifybamid \
  --BamFile sample.cram \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --Reference GRCh38.fa \
  --Output sample.verifybamid
```

Reuse a previously generated VerifyBamID2 pileup:

```sh
taf-verifybamid \
  --PileupFile sample.Pileup \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --Reference GRCh38.fa \
  --Output sample.from-pileup
```

`--Reference` remains required by the upstream CLI even for `--PileupFile`.

Select another model when scientifically justified:

```sh
taf-verifybamid --BamFile sample.bam --SVDPrefix panel \
  --Reference reference.fa --WithinAncestry --Output sample.within

taf-verifybamid --BamFile sample.bam --SVDPrefix panel \
  --Reference reference.fa --FixPC 0.01:-0.02 --NumPC 2 \
  --Output sample.fixed-pc
```

## Bundled Panels

Panel prefixes are under `/opt/verifybamid/resource/`:

| Population | Markers | Assembly | Prefix |
| --- | ---: | --- | --- |
| 1000 Genomes phase 3 | 10,000 | b37 | `1000g.phase3.10k.b37.vcf.gz.dat` |
| 1000 Genomes phase 3 | 10,000 | b38 | `1000g.phase3.10k.b38.vcf.gz.dat` |
| 1000 Genomes phase 3 | 100,000 | b37 | `1000g.phase3.100k.b37.vcf.gz.dat` |
| 1000 Genomes phase 3 | 100,000 | b38 | `1000g.phase3.100k.b38.vcf.gz.dat` |
| HGDP | 10,000 | b37/b38 | `hgdp.10k.<assembly>.vcf.gz.dat` |
| HGDP | 100,000 | b37/b38 | `hgdp.100k.<assembly>.vcf.gz.dat` |
| 1000 Genomes exome | 10,000 | b37/b38 | `exome/1000g.phase3.10k.<assembly>.exome.vcf.gz.dat` |

Each estimation prefix resolves `.UD`, `.mu`, `.bed`, and `.V` files. The
first three drive estimation; `.V` contains reference-sample PC coordinates
used by the plot helper. Match b37/b38, chromosome naming, and the supplied
FASTA to the alignment. No production reference genome is provided; the
small chr20 file retained for offline smoke is not a user analysis reference.

## Custom Panels

Generate a two-PC panel with standard SVD:

```sh
taf-verifybamid \
  --RefVCF cohort.vcf.gz \
  --IncludeChr 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22 \
  --NumSVDPCs 2
```

For many more markers than samples, the Gram path may reduce peak memory:

```sh
taf-verifybamid --RefVCF cohort.vcf.gz --NumSVDPCs 10 --GramSVD
```

Outputs are written beside the VCF as `.UD`, `.mu`, `.bed`, and `.V`. The VCF
must contain bi-allelic PASS SNPs with usable PL, GL, or GT values. By default,
upstream requires at least 1,000 samples. `--SkipMinSampleCountCheck` is an
advanced escape hatch for testing or a deliberately validated smaller panel;
it is not a recommendation to use a small panel for production inference.

`--IncludeChr` defaults to human autosomes with and without a `chr` prefix.
Set it explicitly for non-human data or a different contig policy.

## Known Allele Frequencies

The upstream parser expects six whitespace-delimited fields despite its short
CLI description:

```text
chrom  start0  position1  ref  alt  allele_frequency
```

Use the same marker order and alleles as the selected `.bed` file. This mode
sets the within-ancestry/known-frequency model; panel construction and allele
frequency validation remain user responsibilities.

## Plotting

Create a PDF from a whitespace-delimited `sample_id PC1 PC2` file:

```sh
taf-verifybamid run.plot.sh \
  -i sample-pcs.tsv \
  -o sample-ancestry \
  -r 1000g \
  -g grey
```

The output is `sample-ancestry.pdf`. `-r` accepts `1000g` or `hgdp`; the
upstream helper uses the bundled b37 100,000-marker `.V` background for each.
The helper produces PDF only. It is optional post-estimation visualization,
not part of contamination likelihood calculation.

## Outputs

For output prefix `sample.verifybamid`, the primary files are:

- `sample.verifybamid.selfSM`: sample metrics; `FREEMIX` is the estimated
  contamination fraction
- `sample.verifybamid.Ancestry`: inferred PC coordinates for contaminating and
  intended samples
- `sample.verifybamid.Pileup`: optional reusable pileup from `--OutputPileup`

Use a distinct output prefix for every sample. Existing files with the same
prefix may be replaced.

## Runtime, Privacy, and Network

The tagged source calls a legacy `PhoneHome::completionStatus()` endpoint at
program completion, including successful local jobs. TAFFISH applies the
included `disable-phone-home.patch`, which leaves completion reporting
disabled. This removes an implicit, non-scientific HTTP request and makes
ordinary execution offline-safe.

HTSlib still contains explicit remote-URI support through libcurl. A user can
choose a remote BAM/CRAM path, but the app does not fetch a database, panel,
reference, or update automatically. Local versioned inputs are recommended for
reproducible work.

## Platform and Resource Boundaries

The image is built natively for `linux/amd64` and `linux/arm64`. CPU and memory
depend on marker count, read depth, sample count for custom SVD, `--NumPC`, and
threads. `--GramSVD` is advantageous only when markers greatly outnumber
samples; its sample-by-sample Gram matrix can be larger for high sample counts.

Both builds use `-fsigned-char` because upstream's VCF parser stores `-1` in a
plain `char` as its missing-genotype sentinel. This preserves the intended
amd64 semantics on arm64 rather than changing any statistical calculation.

The final image retains R plotting and official panels because they are user
facing upstream capabilities. It excludes compilers, CMake, source trees,
headers, static libraries, package caches, and fixture-generation tools.

Docker, Podman, and Apptainer must be able to read the alignment, index,
reference, and panel paths and write the selected output directory.

## Boundaries and Troubleshooting

- Coordinate-sort and index BAM/CRAM inputs before analysis.
- Supply the exact reference used for CRAM encoding and the matching assembly
  for every alignment.
- Match contig names across BAM/CRAM, FASTA, panel `.bed`, and custom VCF.
- Do not treat smoke's `--DisableSanityCheck` as a production recommendation.
- `--FixPC`, `--FixAlpha`, `--KnownAF`, and `--WithinAncestry` alter model
  assumptions and require a documented scientific rationale.
- VerifyBamID2 estimates contamination; sample swaps, duplicates, and identity
  concordance require appropriate genotypes and separate methods.
- The plot helper accepts two PCs and uses fixed upstream population
  backgrounds. Use a dedicated plotting environment for custom layouts or
  additional components.
- Current ggplot2 emits non-fatal deprecation warnings from upstream `Plot.R`;
  the helper still writes a valid PDF, as checked by offline smoke.

## Testing

Independent offline smoke modes verify source provenance, the release/banner
identity split, upstream VCF parsing, help surface, dynamic-library closure,
BAM, CRAM, saved and long-read pileups, legacy explicit SVD paths,
within-ancestry, fixed-PC,
fixed-alpha, known-AF, standard and Gram SVD generation, and both plot
backgrounds. Output checks use structural and numeric invariants that remain
portable across amd64 and arm64 rather than brittle full floating-point text
comparisons.

Smoke does not replace production-scale accuracy, performance, panel,
reference, ancestry-model, or QC-threshold validation.

## License and Citation

The TAFFISH app packaging is Apache-2.0. Upstream's README and runtime banner
declare MIT, while bundled source files also carry GPL-3.0-or-later, BSD,
MPL-2.0, and additional source-specific notices. The image preserves an
explicit composite notice, representative headers, GPL-3.0 text, official
source URL, checksum, and build patch. Review these upstream terms for the
intended redistribution context.

Cite:

> Zhang F, Flickinger M, Taliun SAG, et al. Ancestry-agnostic estimation of
> DNA sample contamination from sequence reads. Genome Research.
> 2020;30(2):185-194. https://doi.org/10.1101/gr.246934.118

- Upstream repository: https://github.com/Griffan/VerifyBamID
- Project page: https://griffan.github.io/VerifyBamID/
