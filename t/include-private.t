use strict;
use warnings;
use File::Temp qw(tempdir);
use Test::More;

my $dir = tempdir(CLEANUP => 1);
my $file = "$dir/foobar_lib.sfd";
open my $sfd, '>', $file or die "$file: $!";
print $sfd <<'SFD';
==base _FoobarBase
==bias 30
==public
void PublicFoo(int param) (d0)
==private
void PrivateFoo(int param) (d0)
==public
void PublicBar(int param) (d0)
==end
SFD
close $sfd or die "$file: $!";

sub generate {
    open my $out, '-|', $^X, './sfdc', '--quiet', @_, $file or die $!;
    local $/;
    my $text = <$out>;
    ok(close($out), "sfdc @_");
    return $text;
}

for my $args (['--mode=clib'], ['--mode=macros'],
              ['--mode=macros', '--target=m68kvbcc-amigaos']) {
    my $public = generate(@$args);
    like($public, qr/\bPublicFoo\(/, 'emits public functions');
    unlike($public, qr/PrivateFoo/, 'omits private functions by default');
    like($public, qr/\bPublicBar\(/, 'resumes after ==public');

    my $all = generate(@$args, '--include-private');
    like($all, qr/\bPublicFoo\(/, 'keeps public functions');
    like($all, qr/\bPrivateFoo\(/, 'includes private functions on request');
    like($all, qr/\bPublicBar\(/, 'keeps subsequent public functions');
}

is(generate('--mode=fd', '--include-private'), generate('--mode=fd'),
   'FD output retains visibility directives');
done_testing();
