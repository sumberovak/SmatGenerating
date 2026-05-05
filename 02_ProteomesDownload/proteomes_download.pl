#!/usr/bin/perl
use strict;
use warnings;

# Declare variables that will be used later
my $keyForEUTIL;
my $line;
my $fh;
my $out_file;

 # Read the input filename from the first command-line argument
my $input_file2 = $ARGV[0];   
if (not defined $input_file2) {
    die "Usage: $0 <input_file2>\n"; # Stop if no input file is provided
}

# Open the input file containing taxonomic IDs (one per line)
open( $fh, '<', $input_file2) or die "Could not open file '$input_file2' $!";

# Process the file line by line
while (my $line = <$fh>) {
chomp $line; 
print $line,"\n";

# Construct an NCBI E-utilities query for the given taxonomy ID
$keyForEUTIL='"txid' . $line . '[Organism]"';

 # Inform the user that an online query will be performed
print "To be taken online at NCBI\n";

# Define the output FASTA filename for the current taxonomic ID
$out_file='output.' . $line . '.fasta';

# Execute esearch → efetch to download all protein FASTA sequences
# The output is redirected into a file named after the taxonomy ID
`esearch -db "protein" -query $keyForEUTIL | efetch -format fasta > $out_file`;

# Pause briefly to avoid overwhelming NCBI servers
 sleep(1);
}

# Close the input file when done
close $fh;
