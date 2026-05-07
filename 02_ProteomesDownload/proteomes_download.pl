#!/usr/bin/perl
use strict;
use warnings;

# -------------------------------------------------------------------
# Required argument:
#   1 = input file containing TaxIDs (one per line)
#
# Optional arguments:
#   2 = NCBI API key
#   3 = assembly source (e.g., refseq or genbank)
#   4 = assembly level (e.g., complete, chromosome, scaffold, contig)
# -------------------------------------------------------------------

# Read arguments
my $input_file = $ARGV[0];
my $api_key    = $ARGV[1];
my $source     = $ARGV[2];
my $level      = $ARGV[3];

# Validate required input
if (not defined $input_file) {
    die "Usage: $0 <taxid_list.txt> [API_KEY] [SOURCE] [LEVEL]\n";
}

# Set NCBI API key if provided (this can improve request limits and download performance)
if (defined $api_key && $api_key ne "") {
    $ENV{'NCBI_API_KEY'} = $api_key;
}

# Open input file containing TaxIDs
open(my $fh, '<', $input_file) or die "Could not open file '$input_file': $!";

# Process each TaxID individually
while (my $line = <$fh>) {
    chomp $line;

    # Skip empty lines
    next if $line =~ /^\s*$/;
    
    # Define temporary and output file names
    my $zip_file = "taxid_${line}.zip";
    my $out_dir  = "taxid_${line}";
    my $out_file = "proteome_${line}.faa";

    # ----------------------------------------------------------------
    # Build the NCBI Datasets download command
    # Base command downloads genome-associated protein sequences
    # ----------------------------------------------------------------
    my $cmd = "datasets download genome taxon $line --include protein";

    # Add optional assembly source filter if specified
    $cmd .= " --assembly-source $source" if (defined $source && $source ne "");
    
    # Add optional assembly level filter if specified
    $cmd .= " --assembly-level $level"   if (defined $level && $level ne "");

    # Specify ZIP archive output filename
    $cmd .= " --filename $zip_file";

    print "Executing: $cmd\n";

    # ----------------------------------------------------------------
    # Execute download command
    # ----------------------------------------------------------------
    if (system($cmd) == 0) {

        # Unzip downloaded archive quietly and overwrite if needed
        system("unzip -oq $zip_file -d $out_dir");

        # Locate protein FASTA file within extracted directory structure
        my @proteins = `find $out_dir -name protein.faa`;
        chomp @proteins;
        
        # If protein file exists, copy it to standardized output name
        if (@proteins) {
            system("cp \"$proteins[0]\" \"$out_file\"");
        }
        else {
            warn "No protein.faa found for taxid $line\n";
        }
    }
    else {
        warn "Download failed for taxid $line\n";
    }

    # Cleanup temporary files and directories
    unlink $zip_file if -e $zip_file;
    system("rm -rf \"$out_dir\"") if -d $out_dir;

    # Small delay to reduce server load and avoid rate limits
    sleep(1);
}

# Close input file
close($fh);

print "Done.\n";
