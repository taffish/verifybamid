VerifyBamID2 2.1.0-r1

Estimate DNA sample contamination from BAM, CRAM, or pileup data.

Quick start:

taf-verifybamid --help
taf-verifybamid -- --help
taf-verifybamid --BamFile sample.bam --Reference human.fa \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --NumThread 4 --Output sample

Use coordinate-sorted, indexed BAM/CRAM and an indexed reference matching the
panel assembly and chromosome names. CRAM requires the exact encoding reference.
The output parent must exist and be writable. Use a fresh prefix to avoid
overwriting .selfSM, .Ancestry, and optional .Pileup files.
FREEMIX is a fraction, not a percentage.

Common options:

- --ReadType auto|short|long: default auto; override detection when appropriate.
- --Methylation: directional bisulfite/EM-seq; never use unfiltered ordinary pileup.
- --ignoreRG: deliberately combine all read groups as one sample.
- --OutputPileup: also write the observations used for estimation.
- --WithinAncestry: within-ancestry model; default is between-ancestry.
- --FixPC PC1:PC2 or --FixAlpha 0.1: fix model parameters.
- --NumPC N: must fit the panel dimensions.
- --max-depth N: per-marker cap; 0 means unlimited.
- --DiscardNearIndel N: default 2 for long reads, 0 for short.

Pileup and custom panels:

taf-verifybamid --PileupFile sample.pileup --Reference human.fa \
  --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
  --Output sample
taf-verifybamid --RefVCF panel.vcf.gz --IncludeChr 1,2,3 \
  --NumSVDPCs 10 --GramSVD

Panel files append .UD, .mu, .bed, and .V to the complete VCF filename.
Build beside a writable VCF copy; --Output does not relocate them.
Reuse with --SVDPrefix panel.vcf.gz after preparing the complete panel.
The VCF sample guard requires at least 1000 samples by default. Do not routinely
disable it or --DisableSanityCheck for production data.

References and sharing:

Bundled prefixes under /opt/verifybamid/resource/:

- 1000g.phase3.{10k,100k}.{b37,b38}.vcf.gz.dat
- hgdp.{10k,100k}.{b37,b38}.vcf.gz.dat
- exome/1000g.phase3.10k.{b37,b38}.exome.vcf.gz.dat

Expand the braces to a real prefix. Bundled panels are ready offline.
The test reference under share/testdata is not a production genome.
Prepare external indexes and custom panels once, then mount the complete
directory read-only. Write results separately. Backend bind examples are in README.

PDF plots:

Use a headerless sample-ID/PC1/PC2 file and absolute input paths. For space paths,
call the upstream R script directly, not the unquoted run.plot.sh helper.

taf-verifybamid -- Rscript /opt/verifybamid/bin/Plot.R \
  /absolute/project/pcs.tsv /absolute/project/ancestry 1000g grey

This writes ancestry.pdf; hgdp and color are alternatives. Open it in a
local PDF viewer; no graphical server is needed.

Paths and troubleshooting:

The current wrapper reconstructs a command line. Preserve literal inner quotes
for a space-containing argument: --BamFile '"reads/sample one.bam"' and
--Output '"results/sample one"'. Use shell commands only with trusted inputs.
Correct missing files, mismatched contigs or unwritable output before rerunning.
Keep stderr. Upstream --help prints usage and exits 1; analysis succeeds with 0.
