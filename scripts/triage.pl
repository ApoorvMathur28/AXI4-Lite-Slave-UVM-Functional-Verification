#!/usr/bin/perl
use strict;
use warnings;

open(my $fh, '<:encoding(UTF-16LE)', 'run.log') or die "Can't open run.log: $!";

my $real_error_count = 0;
my $summary_error_count = -1;   # -1 = "not found yet", so we can sanity-check later

while (my $line = <$fh>) {
    # Real error occurrence: "UVM_ERROR" NOT immediately followed by whitespace+colon
    if ($line =~ /^UVM_ERROR(?!\s*:)/) {
        $real_error_count++;
        print "Real error: $line";
    }

    # Summary count line: "UVM_ERROR :    <number>"
    if ($line =~ /^UVM_ERROR\s*:\s*(\d+)/) {
        $summary_error_count = $1;
    }
}

close($fh);

print "\n--- Triage Summary ---\n";
print "Real UVM_ERROR lines counted: $real_error_count\n";
print "UVM's own reported ERROR count: $summary_error_count\n";

if ($real_error_count == $summary_error_count) {
    print "Sanity check: OK (counts agree)\n";
} else {
    print "Sanity check: MISMATCH - investigate!\n";
}

if ($real_error_count > 0) {
    print "RESULT: FAIL\n";
} elsif ($real_error_count != $summary_error_count) {
    print "RESULT: FAIL (sanity mismatch - do not trust this run)\n";
} else {
    print "RESULT: PASS\n";
}
