
#!/usr/bin/perl
use strict;
use warnings;

my $keyForEUTIL;
my $line;
my $fh;
my $out_file;

#open(LIST, "< $ARGV[0]" ); #  
my $input_file2 = $ARGV[0];   #"./"; #
if (not defined $input_file2) {
    die "Usage: $0 <input_file2>\n";
}

# Open the file for reading
open( $fh, '<', $input_file2) or die "Could not open file '$input_file2' $!";

#open(LIST, "<$input_file2");

while (my $line = <$fh>) {
chomp $line;
print $line,"\n";
#chomp $line;
#my $line2=<FILECONTENT2>;
#      print $line2,"\n";
#chomp $line2;
#my @data1 = split "\t", $_;
# print "this is txid $data1[1]\n";

#if($data1[1] =~/^\s*$/){
#print "found empty string: $data1[1]\n";

$keyForEUTIL='"txid' . $line . '[Organism]"';

print "to be taken online at NCBI\n";

$out_file='output.' . $line . '.fasta';

`esearch -db "protein" -query $keyForEUTIL | efetch -format fasta > $out_file`;
 sleep(10);
# 
#}elsif($data1[1] !~/^\s*$/){
#next;
#}

}
