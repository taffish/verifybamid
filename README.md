# VerifyBamID2

VerifyBamID2 estimates DNA sample contamination from BAM, CRAM or pileup data.

VerifyBamID2 is developed by the [VerifyBamID2 project](https://griffan.github.io/VerifyBamID/). [TAFFISH](https://taffish.com) maintains this package and its container images.

> If you find TAFFISH useful in your research, please [cite our paper](https://doi.org/10.1093/bioinformatics/btag825).

**TAFFISH Tool** · `verifybamid` · `2.1.0-r1`

📖 **Usage guide** — See how to install and use this version on [TAFFISH Hub](https://taffish.github.io/en/apps/verifybamid/2.1.0-r1/).\
📦 **Container images** — Available on [Docker Hub](https://hub.docker.com/r/taffish/verifybamid) and [GHCR](https://github.com/taffish/verifybamid/pkgs/container/verifybamid).

**[Installation](#installation) · [Quick Start](#quick-start) · [Usage](#usage) · [Inputs and Outputs](#inputs-and-outputs) · [Technical Details](#technical-details) · [Citation](#license-and-citation)**

## What's Included

**VerifyBamID2 2.1.0** provides `VerifyBamID` for contamination estimates. The image includes offline 1000 Genomes and HGDP panels for b37 and b38, including 1000 Genomes exome panels. Supply a matching reference genome.

For ancestry plots, select `run.plot.sh` after the launcher or use `Rscript` with `/opt/verifybamid/bin/Plot.R`. The shell helper mishandles paths containing spaces.

## Installation

New to TAFFISH? [Install TAFFISH](https://github.com/taffish/taffish-docs/blob/main/en/quick-start.en.md#install-taffish) and prepare a supported container backend first.

Container platforms: `linux/amd64`, `linux/arm64`.

```sh
taf update
taf install verifybamid 2.1.0-r1
```

## Quick Start

Use indexed `sample.bam` and `human.fa` matching the bundled b38 resource. Reserve the `sample` prefix.

```sh
taf-verifybamid-v2.1.0-r1 --BamFile sample.bam --Reference human.fa  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat  --NumThread 4 --Output sample
```

Check `sample.selfSM` and the accompanying log.

## Usage

### Installation and help

```sh
taf install verifybamid
taf-verifybamid
taf-verifybamid --help
taf-verifybamid -- --help
```

Installation selects the available published package, not an unpublished local
candidate. See [terminal usage](docs/help.md). Upstream option help exits 1;
successful analysis exits 0.

### New modes

`--ReadType auto` selects long reads if every read-group platform is ONT/PACBIO
or the median length of the first 500 qualifying reads is at least 1000 bases.
Long mode disables BAQ, defaults mapping-quality adjustment to 0, discards bases
within two aligned bases of indels, and counts each read once per marker.
Short mode preserves short-read defaults; explicit supported options override
defaults. ReadType/DiscardNearIndel do not operate on existing pileup text.
Review the logged detection and settings. `--max-depth 0` means unlimited.

`--Methylation` supports directional bisulfite/EM-seq with the same SVD panels.
It drops strand-ambiguous observations and supplementary alignments and disables
BAQ/MAPQ adjustment. Non-directional libraries are unsupported. With
`--PileupFile`, supply only already methylation-filtered observations, such as
a prior methylation run's OutputPileup; ordinary pileup can inflate estimates.
Upstream has not broadly validated TAPS+/5-base chemistries; this package makes
no extra accuracy claim for them.

```sh
taf-verifybamid --Methylation --BamFile directional.bam --Reference human.fa \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --Output directional
```

Use `--ignoreRG` only to deliberately combine groups into one sample; distinct
sample groups otherwise fail. A nonzero `--incl-flags` mask requires at least
one matching bit. A read matching any `--excl-flags` bit is excluded. See upstream help for model/filter options.

### Custom panels and constrained models

```sh
taf-verifybamid --RefVCF panel.vcf.gz --IncludeChr 1,2,3 \
  --NumSVDPCs 10 --GramSVD
taf-verifybamid --PileupFile sample.pileup --Reference human.fa \
  --SVDPrefix panel.vcf.gz --WithinAncestry --Output sample
```

RefVCF reads PL/GL/GT and appends `.UD`, `.mu`, `.bed`, `.V` to the complete
VCF filename, beside that file. `--Output` does not relocate these panel files.
Build from a writable project copy, then share the complete prepared panel
read-only; `--SVDPrefix` is the original complete VCF path. The default
selects human autosomes and requires at least 1000 samples.
`--SkipMinSampleCountCheck` and `--DisableSanityCheck` are for controlled tests,
not routine production workarounds. Small tests cannot validate a population panel.
`--FixPC PC1:PC2` or `--FixAlpha VALUE` constrain the model.
`--KnownAF` requires six whitespace-separated columns in panel marker order:
chromosome, zero-based start, one-based position, reference allele, alternate
allele, alternate frequency; this is not a generic VCF/arbitrary BED.

### PDF plotting and quoting

Supply a headerless sample-ID/PC1/PC2 file. The upstream plotter uses packaged
b37 100k PCs and population files for 1000g/hgdp; arbitrary custom-panel PCs are
not necessarily in that coordinate system.

```sh
taf-verifybamid -- Rscript /opt/verifybamid/bin/Plot.R \
  /absolute/project/pcs.tsv /absolute/project/ancestry 1000g grey
```

The output is ancestry.pdf; use hgdp or color as appropriate. View it outside
the container. This is a static image, not an interactive report.
Upstream run.plot.sh is retained but forwards shell arguments without quotes.
Plot.R changes its input working directory: use absolute input paths and call
Rscript directly for space-containing paths. No plot algorithm is patched.

The current wrapper reconstructs a command line. Preserve literal inner quotes
for a single space-containing argument:

```sh
taf-verifybamid --BamFile '"reads/sample one.bam"' --Reference '"ref files/human.fa"' \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --Output '"results/sample one"'
taf-verifybamid -- Rscript /opt/verifybamid/bin/Plot.R \
  '"/absolute/project/pcs with spaces.tsv"' '"/absolute/project/ancestry plot"' 1000g grey
```

Do not interpolate untrusted filenames into shell command strings. Check status,
stderr and expected files; a failed run is not an empty successful analysis.

### TAFFISH help

```sh
taf-verifybamid-v2.1.0-r1 --help
```

See [this release on TAFFISH Hub](https://taffish.github.io/en/apps/verifybamid/2.1.0-r1/) for the original help and, where available, structured guides, parameters and command previews.

## Inputs and Outputs

Use sorted, indexed BAM/CRAM and a complete indexed reference matching the SVD
panel's assembly, chromosome names and allele orientation. CRAM requires the exact
reference used to encode it. Prepare FASTA `.fai` (and `.gzi` for BGZF FASTA),
BAM `.bai` or CRAM `.crai` before making the directory read-only.

```sh
taf-verifybamid --BamFile sample.bam --Reference human.fa \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --NumThread 4 --Output sample
taf-verifybamid --BamFile sample.cram --Reference human.fa \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --OutputPileup --Output sample-cram
```

`--Output` is a prefix, not a directory. Its parent must already be writable.
Choose a fresh prefix: upstream may overwrite results and leave partial files
after failure. Preserve stderr and rerun with a new prefix after correcting the
cause. `.selfSM` contains FREEMIX, a fraction (0.01 = 1%); `.Ancestry` contains
PCs; `--OutputPileup` adds `.Pileup`. Scratch/R temporary files use a writable
temporary directory, not the shared reference library.

## Technical Details

Release: [v2.1.0-r1](https://github.com/taffish/verifybamid/tree/v2.1.0-r1) · [Package manifest](https://github.com/taffish/verifybamid/blob/c28de27de8347c3a55408eed799d5cb3f8a74424/taffish.toml) · Image: `ghcr.io/taffish/verifybamid:2.1.0-r1`

<details>
<summary>Package overview</summary>

TAFFISH packaging for **VerifyBamID2 2.1.0-r1**, an ancestry-agnostic DNA sample
contamination estimator. Executable: `VerifyBamID`; installed command:
`taf-verifybamid`. Platforms: Linux amd64 and arm64.

</details>

<details>
<summary>Scope and changes</summary>

Includes BAM/CRAM and pileup estimation, between-/within-ancestry models,
fixed PCs/contamination, known frequencies, VCF-derived panels including GramSVD,
and the upstream static PDF plotter with its R dependencies. No web service or
independent GUI is added.

2.1.0 introduces `--ReadType`, `--DiscardNearIndel`, `--Methylation`, `--ignoreRG`.
Upstream fixes affect max-depth, required flags, deep-marker underflow,
deletion/base-quality pairing and missing trailing VCF FORMAT fields. These may
change affected estimates; the packaging does not force old results or alter
the algorithms. The executable now reports 2.1.0 (release 2.0.3 reported 2.0.1).

</details>

<details>
<summary>Bundled and shared resources</summary>

All versioned upstream 1000 Genomes phase 3, HGDP and exome panels are bundled.
Prefixes under `/opt/verifybamid/resource/`:

| Panel | Prefix pattern |
| --- | --- |
| 1000 Genomes | `1000g.phase3.{10k,100k}.{b37,b38}.vcf.gz.dat` |
| HGDP | `hgdp.{10k,100k}.{b37,b38}.vcf.gz.dat` |
| Exome | `exome/1000g.phase3.10k.{b37,b38}.exome.vcf.gz.dat` |

Expand braces to actual values. Estimation needs `.UD`, `.mu`, `.bed`;
`.V` stores reference PCs. Fixed packaged panels work offline without a
download assistant. The small chromosome-20 fixtures under `share/testdata`
are not a production reference. There is no managed online catalog.

External FASTA/VCF and custom panels are project inputs/derived artifacts.
An administrator can prepare indexes and complete panels once and share them
read-only. Record source release, assembly, hashes and generation options. Never
mix prefixes or update shared files during a run. Keep results separate from the
library; avoid running with the library as the automatically bound current directory.

These examples run from a writable project directory and mount a prepared library:

```sh
TAFFISH_CONTAINER_BACKEND=docker \
TAFFISH_DOCKER_RUN_ARGS='--volume "/absolute/shared references:/shared:ro"' \
  taf-verifybamid --BamFile sample.bam --Reference /shared/human.fa \
  --SVDPrefix /shared/custom-panel --Output sample
TAFFISH_CONTAINER_BACKEND=podman \
TAFFISH_PODMAN_RUN_ARGS='--volume "/absolute/shared references:/shared:ro"' \
  taf-verifybamid --BamFile sample.bam --Reference /shared/human.fa \
  --SVDPrefix /shared/custom-panel --Output sample
TAFFISH_CONTAINER_BACKEND=apptainer \
TAFFISH_APPTAINER_RUN_ARGS='--bind "/absolute/shared references:/shared:ro"' \
  taf-verifybamid --BamFile sample.bam --Reference /shared/human.fa \
  --SVDPrefix /shared/custom-panel --Output sample
```

The account needs read permissions. Apptainer's SIF is read-only; bind only
results/scratch writable. Do not make shared resources globally writable or
casually relabel multi-user libraries on SELinux hosts.

</details>

## License and Citation

TAFFISH packaging: `Apache-2.0`.

Upstream license information: MIT project declaration with bundled GPL-3.0-or-later, BSD, MPL-2.0, and additional source notices.

### Build, provenance and licenses

Official [v2.1.0](https://github.com/Griffan/VerifyBamID/releases/tag/v2.1.0), commit
`d1a117e6b009fded605efe1ecc517c3948701408`, archive SHA-256
`4856a4b9ddd5003b3ac41113880fc09a7e0d132e8c3d962d3a62ad12263dcc0c`.
Uses upstream-pinned static HTSlib 1.25/libdeflate 1.26, with remaining system
dependencies from Debian 12. The base manifest is pinned; later security package
revisions can change on rebuild.

The existing [telemetry-only patch](docker/disable-phone-home.patch) omits the
program-name argument from two completion-status calls, disabling optional
phone-home through the upstream API. Explicit HTSlib remote inputs still work.
`-fsigned-char` preserves the upstream -1 missing-genotype sentinel on both CPUs.
No inference code is otherwise modified. Installed provenance:
`/opt/verifybamid/share/doc/verifybamid/source.txt`.

The wrapper is Apache-2.0. Upstream declares MIT but bundled source includes
GPL-3.0-or-later, BSD, MPL-2.0 and other notices; the image is not MIT-only.
Notices and HTSlib/libdeflate licenses are installed under
`/opt/verifybamid/share/licenses/verifybamid/`. Exact source and patch are public.
External reference data can have separate use/attribution requirements.

Build gates are identity/linkage/tiny checks only. Full regression, read-only
sharing, actual wrappers and PDF rendering run outside Dockerfile. Fixture
success establishes packaging behavior, not accuracy on every population,
chemistry or production dataset. Maintainer receipts remain separate from help.

### Citation

Zhang F, Flickinger M, Taliun SAG, et al. Ancestry-agnostic estimation of DNA sample
contamination from sequence reads. Genome Research. 2020;30(2):185–194.
[doi:10.1101/gr.246934.118](https://doi.org/10.1101/gr.246934.118).

### Citing TAFFISH

Han K et al. [TAFFISH: shell-native command-level reproducibility for bioinformatics](https://doi.org/10.1093/bioinformatics/btag825). *Bioinformatics*. 2026;42(12):btag825.
