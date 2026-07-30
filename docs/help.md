verifybamid 2.0.3-r1

Purpose:
  Estimate contamination and ancestry coordinates from BAM, CRAM, or pileup.

Usage:
  taf-verifybamid -- --help
  taf-verifybamid [VerifyBamID options]
  taf-verifybamid VerifyBamID [VerifyBamID options]
  taf-verifybamid run.plot.sh [plot options]

Common workflows:
  BAM with bundled GRCh38 1000 Genomes panel:
    taf-verifybamid --BamFile sample.bam \
      --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
      --Reference GRCh38.fa --NumPC 4 --NumThread 8 \
      --Output sample.verifybamid

  CRAM with its matching reference:
    taf-verifybamid --BamFile sample.cram \
      --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
      --Reference GRCh38.fa --Output sample.verifybamid

  Reuse a saved pileup:
    taf-verifybamid --PileupFile sample.Pileup \
      --SVDPrefix /opt/verifybamid/resource/1000g.phase3.100k.b38.vcf.gz.dat \
      --Reference GRCh38.fa --Output sample.from-pileup

  Build a custom SVD panel:
    taf-verifybamid --RefVCF cohort.vcf.gz --NumSVDPCs 10

  Plot sample PC coordinates:
    taf-verifybamid run.plot.sh -i sample-pcs.tsv \
      -o sample-ancestry -r 1000g -g grey

Packaged commands:
  VerifyBamID    Contamination estimation and reference-panel SVD generation.
  run.plot.sh    Upstream 1000 Genomes/HGDP PC plot helper; writes one PDF.

Bundled panel prefixes:
  /opt/verifybamid/resource/1000g.phase3.{10k,100k}.{b37,b38}.vcf.gz.dat
  /opt/verifybamid/resource/hgdp.{10k,100k}.{b37,b38}.vcf.gz.dat
  /opt/verifybamid/resource/exome/1000g.phase3.10k.{b37,b38}.exome.vcf.gz.dat

Inputs and outputs:
  --BamFile FILE       Coordinate-sorted, indexed BAM or CRAM.
  --PileupFile FILE    Saved VerifyBamID2 pileup instead of BAM/CRAM.
  --Reference FASTA    Matching reference; upstream requires it in both modes.
  --SVDPrefix PREFIX   Prefix resolving .UD, .mu, .bed, and .V files.
  --Output PREFIX      Writes PREFIX.selfSM and PREFIX.Ancestry.
  --OutputPileup       Also writes PREFIX.Pileup.

Model controls:
  --WithinAncestry     Use the within-ancestry model.
  --FixPC LIST         Fix PCs as colon-separated values.
  --FixAlpha VALUE     Fix the contamination fraction.
  --KnownAF FILE       Six fields: chrom start0 position1 ref alt AF.
  --NumPC N            Number of PCs used in estimation.
  --NumThread N        Number of likelihood-calculation threads.

Custom panels:
  --RefVCF accepts bi-allelic PASS SNPs with usable PL, GL, or GT fields.
  Outputs are VCF.UD, VCF.mu, VCF.bed, and VCF.V beside the input path.
  --IncludeChr selects contigs; its default is human autosomes.
  --GramSVD can reduce memory when markers greatly outnumber samples.
  --SkipMinSampleCountCheck bypasses the 1,000-sample guard and is intended
  only for deliberate validation or testing, not routine production panels.

Resources and boundaries:
  Native linux/amd64 and linux/arm64 images are provided.
  Both use signed-char semantics required by upstream's -1 missing-GT sentinel.
  Bundled panels are not genomes; match b37/b38 and contig names; no downloads.
  Telemetry is disabled; remote HTSlib URIs work; samtools/bcftools are absent.
  The plot helper uses two PCs, fixed upstream b37 backgrounds, and writes PDF.
  Do not copy smoke's --DisableSanityCheck into production without justification.

Version note:
  The official v2.0.3 source still prints Version:2.0.1 because its internal
  VERSION macro was not updated.
  Upstream --help prints its manual but returns status 1; this is normal.

Detailed documentation:
  https://github.com/taffish/verifybamid
  https://github.com/Griffan/VerifyBamID

Wrapper options:
  taf-verifybamid --help       Show this TAFFISH help.
  taf-verifybamid --version    Show the TAFFISH wrapper version.
  taf-verifybamid --compile    Compile the TAFFISH wrapper.
  taf-verifybamid -- --help    Pass --help to upstream VerifyBamID.
