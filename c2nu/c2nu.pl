#!/usr/bin/perl -w
#
#  Changes for VPA64 (C) 2026 by Steffen Frey (MIT licence, like this file).
#
#  planets.nu interface
#
#  This script accesses the Nu server by HTTPS and converts between Nu
#  data and VGA Planets data. It operates in the current directory. It
#  will maintain a state file which stores some settings as well as
#  required cookies.
#
#  A Nu RST file is a JSON data structure and contains the
#  specification files, RST, and some history data.
#
#  Usage:
#    perl c2nu.pl [--api=H] [--backups=[01]] [--root=DIR] CMD [ARGS...]
#
#  Options:
#    --api=H        set API host name (setting will be stored in state file)
#                   0.4.43: a plain host name means https (port 443);
#                   http://HOST[:PORT] or HOST:PORT is not encrypted (local
#                   tests, "serve"), https://HOST[:PORT] is.
#    --backups=0/1  (or --backup=0/1) disable/enable backup of received Nu RST files. Note
#                   that those are rather big so it makes sense to compress
#                   the backups.
#    --dropmines=0/1  disable/enable removal of mines from PCC chart db
#    --root=DIR     set root directory containing VGA Planets spec files.
#                   Those are used to "fill in the blanks" not contained
#                   in a Nu RST.
#    --rst=FILE     Name of result file (default: c2rst.txt)
#    --trn=FILE     Name of turn file (default: c2trn.txt)
#
#  Commands:
#    help           Help screen (no network access)
#    status         Show state file content (no network access)
#    login USER PW  Log in with user Id and password
#    list           List games (must be logged in)
#    info [GAME]    Information about a game
#    query EP K V...     Talk to given endpoint (must be logged in),
#                   passing the given key/value pairs.
#if CMD_RST
#    rst [GAME [TRN]]    Download Nu RST (must be logged in). GAME is the game
#                   number and can be omitted on second and later uses.
#                   Convert the Nu RST file to VGAP RST.
#                   TRN is the Turn-Number to get, if ommitted it takes the last one.
#endif
#if CMD_UNPACK
#    unpack [GAME]  Download Nu RST and create DAT/DIS files. This has the
#                   advantage of leaving undo information for building.
#endif
#if CMD_MAKETURN
#    maketurn       Create turn commands and upload.
#endif
#if CMD_DUMP
#    dump [GAME]    Download Nu RST and dump beautified JSON.
#endif
#if CMD_VCR
#    vcr [GAME]     Download Nu RST and create VGAP VCRx.DAT for PlayVCR.
#endif
#if CMD_RUNHOST
#    runhost        Run host for a solo game you previously downloaded
#    ready          Mark the turn done (0.4.27)
#endif
#if CMD_SERVE
#    serve RST...   Serve results locally (for testing c2nu/c2ng)
#endif
#
#  All download commands can be split in two halves, i.e. "vcr1 [GAME]"
#  to perform the download, and "vcr2" to convert the download without
#  accessing the network.
#
#  You can use the second-half command with "--rst=file" to convert a
#  different file (like: a backup).
#
#if CMD_MAKETURN
#  Likewise, "maketurn" can be split into "maketurn1" (to prepare the
#  data) and "maketurn2" to upload it. Since "maketurn2" modifies server
#  data, it would be wise to always download new data from the server
#  after uploading.
#
#endif
#  Instructions:
#  - make a directory and go there using the command prompt
#  - log in using 'c2nu login USER PASS'
#  - list games using 'c2nu list'
#  - download stuff using 'c2nu --root=DIR vcr', where DIR is the
#    directory containing your VGA Planets installation, or PCC2's
#    'specs' direcory. Alternatively, copy a 'hullfunc.dat' file
#    into the current directory before downloading the game.
#
#if CMD_UNPACK && CMD_MAKETURN
#  To play a training game using a VGAP3 client (preferrably PCC2,
#  that's what c2nu is optimized for):
#  - make a directory, log in, list
#  - download a turn using 'c2nu unpack'
#  - play game
#  - upload using 'c2nu maketurn'
#  - run host using 'c2nu runhost'
#  - repeat from step 2
#
#endif
#  Since the server usually sends gzipped data, this script needs the
#  'gzip' program in the path to decompress it (VPA64 version: only if
#  Perl's IO::Uncompress::Gunzip is missing).
#
#  (c) 2011-2012,2016,2017 Stefan Reuther
#      2023 with additions by Quapla for VPA
#
use strict;
# VPA64 0.4.11: newer Perls (5.22+) warn about spare sprintf arguments; the
# message templates rely on them
BEGIN { if ($] >= 5.022) { require warnings; warnings->unimport('redundant') } }
use Socket;
use IO::Handle;
use IO::Socket;
use IO::Select;         # 0.4.43
use Errno;              # 0.4.43
use bytes;              # without this, perl 5.6.1 doesn't correctly read Unicode stuff

my $VERSION = "0.4.45";
our $CONNECT_LIMIT = 15;            # 0.4.43: seconds for the connection (with the TLS handshake)
our $READ_LIMIT = 30;               # 0.4.43: seconds without any data from the server
our $g_uploadFailed = 0;            # 0.4.24: the orders were not accepted by the server
our %g_hullPic;                     # 0.4.21: planets.nu hull id => picture number in RESOURCE.PLN
our %g_hull48;                      # 0.4.40: planet id => [[hulls 21.. now], [hulls 21.. at the beginning of the turn]] (0.4.41: up to 255)
our $MAX_HULLSLOTS = 255;           # 0.4.41: VPA64 4.1.75 builds up to 255 hulls of the own race (0.4.40/4.1.74: 48; planets.nu has no limit)
our %g_base11;                      # 0.4.14: planet id => [launchers, torpedoes, old launchers, old torpedoes] of type 11
my $opt_rootDir = "/usr/share/planets";
my $opt_rst = "c2rst.txt";
my $opt_trn = "c2trn.txt";
my $USE_Hulls = 255;       # VPA64 4.0: 232 hull types (was 220); 0.4.41: VPA64 4.1.75 has 255 (room for new planets.nu hulls)
my $USE_Planets = 2047;    # VPA64 4.0: reads as many planets as the file has (was 510)

# Initialisation
stateSet('api', 'api.planets.nu');
my $opt_anyturn = 0;
stateLoad();

# Parse arguments
while (@ARGV) {
    if ($ARGV[0] =~ /^--?api=(.*)/) {
        stateSet('api', $1);
        shift @ARGV;
    } elsif ($ARGV[0] =~ /^--?backups?=(\d+)/) {
        stateSet('backups', $1);
        shift @ARGV;
    } elsif ($ARGV[0] =~ /^--?drop[-_]?mines=(\d+)/) {
        stateSet('dropmines', $1);
        shift @ARGV;
    } elsif ($ARGV[0] =~ /^--?anyturn$/) {         # 0.4.33: take the turn the server sends
        $opt_anyturn = 1;
        shift @ARGV;
    } elsif ($ARGV[0] =~ /^--?root=(.*)/) {
        $opt_rootDir = $1;
        shift @ARGV;
    } elsif ($ARGV[0] =~ /^--?rst=(.*)/) {
        $opt_rst = $1;
        shift @ARGV;
    } elsif ($ARGV[0] =~ /^--?trn=(.*)/) {
        $opt_trn = $1;
        shift @ARGV;
    } else {
        last;
    }
}

# Command switch
if (!@ARGV) {
    die "Missing command name. '$0 --help' for help.\n";
}
my $cmd = shift @ARGV;
$cmd =~ s/^--?//;
if ($cmd eq 'help') {
    doHelp();
} elsif ($cmd eq 'status') {
    doStatus();
} elsif ($cmd eq 'login') {
    doLogin();
} elsif ($cmd eq 'list') {
    doList();
} elsif ($cmd eq 'info') {
    doInfo();
} elsif ($cmd eq 'query') {
    doQuery();
#if CMD_RST
} elsif ($cmd =~ /^rst([12]?)$/) {
    doDownloadResult() unless $1 eq '2';
    doWriteResult()    unless $1 eq '1';
#endif
#if CMD_UNPACK
} elsif ($cmd =~ /^unpack([12]?)$/) {
    doDownloadResult() unless $1 eq '2';
    doUnpack()         unless $1 eq '1';
#endif
#if CMD_MAKETURN
} elsif ($cmd =~ /^maketurn([12]?)$/) {
    doMakeTurn()       unless $1 eq '2';
    doUploadTurn()     unless $1 eq '1';
    exit 1 if $g_uploadFailed;          # 0.4.24: tell the caller (VPA64 Suite)
    if ($1 ne '1' && -s "VPA64CHAT.OUT") {     # 0.4.25: messages written in VPA64
        mktSendMessages(jsonParse(readFile($opt_rst)));
    }
    if ($1 ne '1') {                           # 0.4.33: the outbox of VPA64 (F3, MESSn.DAT)
        mktSendOutbox(jsonParse(readFile($opt_rst)));
    }
#endif
#if CMD_DUMP
} elsif ($cmd =~ /^dump([12]?)$/) {
    doDownloadResult() unless $1 eq '2';
    doDump()           unless $1 eq '1';
#endif
#if CMD_VCR
} elsif ($cmd =~ /^vcr([12]?)$/) {
    doDownloadResult() unless $1 eq '2';
    doWriteVcr()       unless $1 eq '1';
#endif
#if CMD_RUNHOST
} elsif ($cmd eq 'activity') {
    doActivity();                       # 0.4.25
} elsif ($cmd eq 'nuini') {
    # 0.4.16: write VPA64NU.INI again from the saved result (c2rst.txt) without
    # unpacking - the game files and the orders in them stay untouched.
    my $parsedReply = jsonParse(readFile($opt_rst));
    stateCheckReply($parsedReply);
    makeVPA64NuFile($parsedReply);
    makeVPA64ChatFile($parsedReply);     # 0.4.25
} elsif ($cmd eq 'players') {
    doPlayers();                        # 0.4.32: VPA64PLAYERS.INI
} elsif ($cmd eq 'runhost') {
    doRunHost();
} elsif ($cmd eq 'ready') {
    doTurnReady();                      # 0.4.27: only mark the turn done (VPA64 Suite)
#endif
#if CMD_SERVE
} elsif ($cmd eq 'serve') {
    doServe();
#endif
} else {
    die "Invalid command '$cmd'. '$0 --help' for help\n";
}
stateSave();
exit 0;

######################################################################
#
#  Help
#
######################################################################
sub doHelp {
    print "$0 - planets.nu interface - version $VERSION, (c) 2011-2012,2016 Stefan Reuther\n\n";
    print "$0 [options] command [command args]\n\n";
    print "Options:\n";
    print "  --api=HOST        instead of 'api.planets.nu' (https; http://HOST or HOST:PORT = not encrypted)\n";
    print "  --backups=0/1     disable/enable backup of Nu RST\n";
    print "  --dropmines=0/1   disable/enable removal of minefields from chart DB\n";
    print "  --root=DIR        set root directory containing VGA Planets spec files\n\n";
    print "Commands:\n";
    print "  help              this help screen\n";
    print "  status            show status\n";
    print "  info              info about a game\n";
    print "  login USER PASS   log in\n";
    print "  list              list games\n";
#if CMD_RST
    print "  rst [GAME]        download Nu RST and convert to VGAP RST\n";
#endif
#if CMD_UNPACK
    print "  unpack [GAME]     download Nu RST and create unpacked data\n";
#endif
#if CMD_MAKETURN
    print "  maketurn          create turn file and upload\n";
#endif
#if CMD_DUMP
    print "  dump [GAME]       download Nu RST and dump JSON\n";
#endif
#if CMD_VCR
    print "  vcr [GAME]        download Nu RST and create VGAP VCRx.DAT\n";
#endif
#if CMD_RUNHOST
    print "  runhost           run host for solo game\n";
    print "  ready             mark the turn done (without running the host)\n";
    print "  nuini             write VPA64NU.INI again from the saved result\n";
    print "  activity          count the players' messages (for the VPA64 Suite)\n";
    print "  players           fetch the public profiles of the players (VPA64PLAYERS.INI)\n";
#endif
#if CMD_SERVE
    print "  serve RST...      serve results locally\n";
#endif
    print "\n";
    print "Download commands can be split into the download part ('vcr1') and the\n";
    print "convert part ('vcr2').\n";
#if CMD_MAKETURN
    print "Likewise, 'maketurn1' just generates the turn, 'maketurn2' uploads it.\n";
#endif
}

#autosplit
######################################################################
#
#  Log in
#
######################################################################
sub doLogin {
    if (@ARGV != 2) {
        die "login: need two arguments, user name and password\n";
    }

    my $user = $ARGV[0];
    my $pass = $ARGV[1];

    my $reply = httpCall("POST /account/login?version=2 HTTP/1.0\n",
                         httpBuildQuery(username => $user,
                                        password => $pass));

    my $parsedReply = httpParse($reply);
    if ($parsedReply->{success} && $parsedReply->{success} !~ /false/i) {
        print "++ Login succeeded ++\n";
        stateSet('user', $user);
        stateSet('apikey', $parsedReply->{apikey});
        foreach (sort keys %$reply) {
            if (/^COOKIE-(.*)/) {
                stateSet("cookie_$1", $reply->{$_});
            }
        }
    } else {
        print "++ Login failed ++\n";
        print "Server answer:\n";
        foreach (sort keys %$parsedReply) {
            printf "%-20s %s\n", $_, defined($parsedReply->{$_}) ? $parsedReply->{$_} : '';
        }
        # 0.4.43: exit code not 0; the state file with the old access stays
        httpFail("login failed: " . httpErrorText($parsedReply));
    }
}

######################################################################
#
#  List
#
######################################################################
sub doList {
    my $reply = httpCall("POST /account/mygames?version=2 HTTP/1.0\n", httpBuildQuery(apikey => stateGet('apikey')));
    my $parsedReply = httpResult($reply);                    # 0.4.43
    my $needHeader = 1;
    if (ref($parsedReply->{games}) eq 'ARRAY') {
        foreach (@{$parsedReply->{games}}) {
            my $gameName = $_->{game}{name} || '?';
            my $gameNr   = $_->{game}{id}   || 0;
            my $type     = !defined($_->{game}{gametype}) ? 'unknown' :
                $_->{game}{gametype} == 2 ? 'Normal' :
                $_->{game}{gametype} == 1 ? 'Training' :
                $_->{game}{gametype} == 100 ? 'Home Sector' :
                '('.$_->{game}{gametype}.')';
                # also in code: 3 (team/league??), 4 (melee?), 5 (blitz?), 6 (championship?), 7, 8 (single-player mobile)
            my $race = $_->{player}{raceid} || '?';

            # Print
            print "Game      Name                                      Race  Category\n" if $needHeader;
            print "--------  ----------------------------------------  ----  --------------------\n" if $needHeader;
            printf "%8d  %-40s  %4d  %s\n", $gameNr, $gameName, $race, $type;
            $needHeader = 0;
        }
    } else {
        print "++ Unable to obtain game list ++\n";
        httpFail("no game list in the answer of the server");        # 0.4.43
    }
}


######################################################################
#
#  Info about a game
#
######################################################################
sub doInfo {
    my $game;
    my $dumper = \&infoShowPlayers;
    foreach (@ARGV) {
        if (/^\d+$/) {
            $game = $_;
        } elsif (/^--?raw$/) {
            $dumper = \&infoShowRaw;
        } elsif (/^--?brief$/) {
            $dumper = \&infoShowBrief;     # 0.4.18: for the VPA64 Suite
        } elsif (/^--?help$/) {
            print "Usage:\n";
            print "  $0 info [GAME] [--raw|--brief]\n";
            exit 0;
        } else {
            die "info: invalid parameter '$_'\n";
        }
    }
    if (!$game) {
        $game = stateGet('gameid');
    }
    if (!$game) {
        die "info: need one parameter, game id\n";
    }

    print "Getting info...\n" unless $dumper == \&infoShowBrief;
    my $reply = httpCall("POST /game/loadinfo HTTP/1.0\n",
                         httpBuildQuery(gameid => $game,
                                        apikey => stateGet('apikey')),
                         $dumper == \&infoShowBrief);
    my $parsedReply = httpResult($reply);                    # 0.4.43
    if (ref($parsedReply->{game}) ne 'HASH') {
        httpFail("did not get a valid result (no game data in the answer of the server)");
    } else {
        $dumper->($parsedReply);
    }
}


# 0.4.18: the few values the VPA64 Suite needs to see whether a new turn is
# there: one "info.NAME=VALUE" line each.
sub infoShowBrief {
    my $p = shift;
    my $g = $p->{game};
    my $clean = sub { my $x = shift; $x = "" unless defined $x; $x =~ s/[\r\n]/ /g; $x };
    print "info.turn=", ($g->{turn} || 0) + 0, "\n";
    print "info.status=", $clean->($g->{statusname}), "\n";
    print "info.timetohost=", $clean->($g->{timetohostshort}), "\n";
    foreach (@{$p->{players} || []}) {
        next unless ref($_) eq 'HASH' && $_->{id};
        print "info.ready.$_->{id}=", ($_->{turnready} ? 1 : 0), "\n";
    }
}

sub infoShowPlayers {
    my $p = shift;
    print "Nr User                           Race Reg  Score Military PBPs\n";
    print "-- ------------------------------ ---- ---  ----- -------- ----\n";
    foreach (@{$p->{players}}) {
        printf "%2d %-30s %4d %-3s  %5d %8d %4d\n",
           $_->{id}, $_->{username}, $_->{raceid}, $_->{isregistered} ? 'YES' : 'no',
           $_->{score}{capitalships}*10 + $_->{score}{freighters} + $_->{score}{planets}*10 + $_->{score}{starbases}*120, $_->{score}{militaryscore}, $_->{score}{prioritypoints};
    }
}

sub infoShowRaw {
    my $p = shift;
    jsonDump(\*STDOUT, $p, "");
}


######################################################################
#
#  General Query
#
######################################################################

sub doQuery {
    if (!@ARGV) {
        die "query: need endpoint name\n";
    }
    my $endpoint = shift @ARGV;
    if ($endpoint !~ m|^/|) {
        die "query: endpoint must start with '/'\n";
    }
    if (@ARGV % 2) {
        die "query: must have an even number of parameters (key, value)\n";
    }

    my $reply = httpCall("POST $endpoint HTTP/1.0\n",
                         httpBuildQuery(apikey => stateGet('apikey'),
                                        @ARGV),
                         1);
    print $reply->{BODY};
    # 0.4.43: the answer is shown as it came; the exit code tells if it is good
    if (!eval { httpResult($reply, 1) }) {
        my $why = $@;
        $why =~ s/^ERROR: //;
        print "\n" unless $reply->{BODY} =~ /\n\z/;
        httpFail($why);
    }
}


######################################################################
#
#  VCR file
#
######################################################################

sub doWriteVcr {
    # Read state
    my $body = readFile($opt_rst);
    print "Parsing result...\n";
    doVcr(jsonParse($body));
}

sub doVcr {
    # Fetch parameter
    my $parsedReply = shift;
    stateCheckReply($parsedReply);

    # Make spec files
    makeAllSpecFiles($parsedReply);

    # Make result
    my $player = $parsedReply->{rst}{player}{id};
    my $vcrs = rstPackVcrs($parsedReply, $player);
    my $fn = "vcr$player.dat";
    open VCR, "> $fn" or die "$fn: $!\n";
    print "Making $fn...\n";
    binmode VCR;
    print VCR $vcrs;
    close VCR;
    if (length($vcrs) < 100) {
        print "++ You do not have any VCRs this turn. ++\n";
    }
}


######################################################################
#
#  Result file
#
######################################################################

sub doDownloadResult {
    my $gameId;
    my $dtrn;
    my $player;
    my $reply;
    foreach (@ARGV) {
        if (/^--?player=(\d+)$/) {
            $player = $1;
        } elsif (/^--?turn=(\d+)$/) {
            $dtrn = $1;
        } elsif (/^--?game=(\d+)$/) {
            $gameId = $1;
        } elsif (/^--?help$/) {
            print "Usage:\n";
            print "   $0 COMMAND [GAME [TURN]]\n";
            print "   $0 COMMAND [--game=GAME] [--turn=TURN] [--player=PLAYER]\n\n";
            print "Given just a GAME, downloads your result for that game.\n";
            print "Parameters allow you to get a different turn (history) or different\n";
            print "player (for finished games).\n\n";
            print "GAME is 'sticky' (saved in state file).\n\n";
            print "This syntax applies to all commands that download a result file,\n";
            print " i.e. 'rst', 'unpack', 'dump', 'vcr'. A possible '--rst' option\n";
            print "must be specified before the command.\n";
            exit 0;
        } elsif (/^-/) {
            die "rst1: unknown option '$_'\n";
        } else {
            if (!defined($gameId)) {
                $gameId = $_;
            } elsif (!defined($dtrn)) {
                $dtrn = $_;
            } else {
                die "rst1: need one or two parameters, game number (+ turn number)\n";
            }
        }
    }
    if (!defined($gameId)) {
        $gameId = stateGet('gameid');
        if (!$gameId) {
            die "rst1: need at least on parameter, game number\n";
        }
    }
    if (!defined($dtrn)) {
        $dtrn = 0;
    }
    stateSet('gameid', $gameId);
    stateSet('turn', $dtrn);
    my @params = (gameid => $gameId,
                  apikey => stateGet('apikey'),
                  forsave => "true",
                  activity => "true");
    if ($dtrn) {
        push @params, turn => $dtrn;
    }
    if (defined($player)) {
        push @params, playerid => $player;
    }

    print "Getting result...\n";
    $reply = httpCall("POST /game/loadturn HTTP/1.0\n", httpBuildQuery(@params));

    # 0.4.33: an old turn asked for, but the server sent another one (planets.nu
    # keeps no old turns of some games and sends the current one): stop, before
    # the files of the turn we have are overwritten
    if ($dtrn) {
        my $chk = httpResult($reply);                        # 0.4.43
        my $got = (ref($chk->{rst}) eq 'HASH') ? ($chk->{rst}{settings}{turn} || 0) : 0;
        if ($got != $dtrn && !$opt_anyturn) {
            print STDERR "ERROR: turn $dtrn asked for, but planets.nu sent turn $got - nothing written\n";
            print STDERR "       (--anyturn before the command takes it anyway).\n";
            exit 3;
        }
    }

    # 0.4.43: no valid result: stop here, the result we have stays
    my $parsedReply = httpResult($reply);
    if (ref($parsedReply->{rst}) ne 'HASH') {
        httpFail("no result in the answer of the server - $opt_rst not changed");
    }

    print "Saving output...\n";
    open OUT, "> $opt_rst" or die "$opt_rst: $!\n";
    print OUT $reply->{BODY};
    close OUT;

    if (stateGet('backups')) {
        print "Making backup...\n";
        my $turn = $parsedReply->{rst}{settings}{turn};
        my $player = $parsedReply->{rst}{player}{raceid};
        open OUT, sprintf("> c2rst_backup_%d_%03d.txt", $player, $turn);
        print OUT $reply->{BODY};
        close OUT;
    }
}

sub doWriteResult {
    # Read state
    my $body = readFile($opt_rst);
    print "Parsing result...\n";
    doResult(jsonParse($body));
}

sub doResult {
    # Fetch parameter
    my $parsedReply = shift;
    stateCheckReply($parsedReply);

    # Timestamp
    my $timestamp = rstMakeTimeStamp($parsedReply);

    # Specs
    makeAllSpecFiles($parsedReply);

    # Make result
    makeResult($parsedReply, $parsedReply->{rst}{player}{id}, $timestamp);

    # Make util.dat with assorted info
    makeUtilData($parsedReply, $parsedReply->{rst}{player}{id}, $timestamp);
}

# Make all specification files
sub makeAllSpecFiles {
    my $parsedReply = shift;

    # Simple spec files
    makeSpecFile($parsedReply->{rst}{beams}, "beamspec.dat", 10, "A20v8", 36,
                 qw(name cost tritanium duranium molybdenum mass techlevel crewkill damage));
    makeSpecFile($parsedReply->{rst}{torpedos}, "torpspec.dat", 11, "A20v9", 38,
                 qw(name torpedocost launchercost tritanium duranium molybdenum mass techlevel crewkill damage));
    makeSpecFile($parsedReply->{rst}{engines}, "engspec.dat", 9, "A20v5V9", 66,
                 qw(name cost tritanium duranium molybdenum techlevel warp1 warp2 warp3 warp4 warp5 warp6 warp7 warp8 warp9));
    makeSpecFile($parsedReply->{rst}{hulls}, "hullspec.dat", $USE_Hulls, "A30v15", 60,
                 qw(name zzimage zzunused tritanium duranium molybdenum fueltank
                    crew engines mass techlevel cargo fighterbays launchers beams cost));
    makeSpecFile($parsedReply->{rst}{planets}, "xyplan.dat", $USE_Planets, "v3", 6,
                 qw(x y ownerid));
    makeSpecFile($parsedReply->{rst}{planets}, "planet.nm", $USE_Planets, "A20", 20,
                 qw(name));

    # Make more spec files
    makeHullfuncFile($parsedReply->{rst}{hulls});
    makeTruehullFile($parsedReply->{rst}{racehulls}, $parsedReply->{rst}{player}{raceid});
    makeRaceNameFile($parsedReply);
}

# Make specification file from data received within nu RST
sub makeSpecFile {
    my $replyPart = shift;
    my $fileName = shift;
    my $numEntries = shift;
    my $packPattern = shift;
    my $entrySize = shift;
    my @fields = @_;
    my $count = 0;
    my $countID = 0;
    my $HullID;

    print "Making $fileName...\n";

    # Build field-to-slot mapping and entry template
    my %fieldToSlot;
    my @entryTemplate;
    foreach (0 .. $#fields) {
        $fieldToSlot{$fields[$_]} = $_;
        push @entryTemplate, 0;
    }

    # Load existing file or build empty file
    my @file;
    if ($fileName eq 'xyplan.dat') {
        # do NOT create xyplan.dat from original, it is expected to have holes!
        foreach (1 .. $numEntries) {
            push @file, [0,0,0];
        }
    } elsif ($fileName eq 'hullspec.dat') {
        # If hullsepc.dat exists fill hulls > 105 with empty pics, otherwise use all empty pics
        if (open(FILE, "< $fileName") || open(FILE, "< $opt_rootDir/$fileName")) {
            binmode FILE;
            foreach (1 .. 105) {
                my $buf;
                read FILE, $buf, $entrySize;
                push @file, [unpack $packPattern, $buf];
            }
            close FILE;
            if ($numEntries > 105)  {
                foreach (106 .. $numEntries) {
                    if (exists $fieldToSlot{name}) { $entryTemplate[$fieldToSlot{name}] = "#$_"; }
                    push @file, [@entryTemplate];
                }
            }
        } else {
            foreach (1 .. $numEntries) {
                if (exists $fieldToSlot{name}) { $entryTemplate[$fieldToSlot{name}] = "#$_"; }
                push @file, [@entryTemplate];
            }
        }
    } elsif (open(FILE, "< $fileName") || open(FILE, "< $opt_rootDir/$fileName")) {
        binmode FILE;
        foreach (1 .. $numEntries) {
            my $buf;
            read FILE, $buf, $entrySize;
            push @file, [unpack $packPattern, $buf];
        }
        close FILE;
    } else {
        foreach (1 .. $numEntries) {
            if (exists $fieldToSlot{name}) { $entryTemplate[$fieldToSlot{name}] = "#$_"; }
            push @file, [@entryTemplate];
        }
    }

    # Populate file
    if ($fileName eq 'hullspec.dat') {
        # Hulls 1..105 keep their number. Every planets.nu hull above 105 gets a
        # slot of its own in 106..$numEntries. A slot once assigned (remembered in
        # the state file) is kept, so hull numbers stay the same from turn to turn
        # even when planets.nu adds hulls or changes the order of its list.
        my %slotOf;      # nu hull id -> slot
        my %slotUsed;    # slot -> nu hull id
        # 1st pass: keep remembered slots; if two hulls remember the same slot
        # (older versions did that), the first one in the list keeps it
        foreach my $e (@$replyPart) {
            next if $e->{id} <= 105;
            my $slot = stateGet($e->{id});
            if ($slot =~ /^\d+$/ && $slot > 105 && $slot <= $numEntries && !exists $slotUsed{$slot}) {
                $slotOf{$e->{id}} = $slot;
                $slotUsed{$slot} = $e->{id};
            }
        }
        # 2nd pass: the others get the lowest free slot
        $countID = 105;
        foreach my $e (@$replyPart) {
            next if $e->{id} <= 105 || exists $slotOf{$e->{id}};
            do { $countID += 1 } while (exists $slotUsed{$countID});
            if ($countID > $numEntries) {
                print "WARNING: no free hull slot for hull $e->{id} ($e->{name}); VPA64 handles $numEntries hull types\n";
                print "         (0.4.41: VPA64 cannot show or build it; if your race can build it, the hull list of the build screen ends before it)\n";
                next;
            }
            $slotOf{$e->{id}} = $countID;
            $slotUsed{$countID} = $e->{id};
        }
        foreach my $e (@$replyPart) {
            $count += 1;
            next if $e->{id} <= 0;
            if ($e->{id} <= 105) {
                $HullID = $e->{id};
            } elsif (exists $slotOf{$e->{id}}) {
                $HullID = $slotOf{$e->{id}};
                stateSet($e->{id}, $HullID);
            } else {
                next;
            }
            foreach (sort keys %$e) {
                if (exists $fieldToSlot{$_}) {
                    $file[$HullID - 1][$fieldToSlot{$_}] = $e->{$_};
                }
            }
        }
        # 0.4.21: picture numbers (RESOURCE.PLN). A number that is already in
        # the file is kept; only missing ones (0) are filled in.
        my $pi = $fieldToSlot{zzimage};
        my $pics = hullPictures($replyPart);
        foreach my $e (@$replyPart) {
            my $slot = $e->{id} <= 105 ? $e->{id} : $slotOf{$e->{id}};
            next unless defined $slot && $slot > 0 && $slot <= @file;
            $file[$slot - 1][$pi] = $pics->{$e->{id}} unless $file[$slot - 1][$pi] > 0;
            $g_hullPic{$e->{id}} = $file[$slot - 1][$pi];
        }
        foreach (1 .. 105) {
            next if $_ > @file;
            $file[$_ - 1][$pi] = $pics->{$_} unless $file[$_ - 1][$pi] > 0;
        }
    } else {
        # Populate other files
        my $ii = 1;
        foreach my $e (@$replyPart) {
            if ($fileName eq 'xyplan.dat') {              
              $ii += 1;
            }
            if ($e->{id} > 0 && $e->{id} <= $numEntries) {
                foreach (sort keys %$e) {
                    if (exists $fieldToSlot{$_}) {
                        $file[$e->{id} - 1][$fieldToSlot{$_}] = $e->{$_};
                    }
                }
            }
        }
        if ($ii > $USE_Planets) {print "WARNING: VPA V3.81 handles only $USE_Planets planets - contact author\n"; }
    }

    # Generate it
    open FILE, "> $fileName" or die "$fileName: $!\n";
    binmode FILE;
    foreach (@file) {
        print FILE pack($packPattern, @$_);
    }
    close FILE;
}

# 0.4.21: picture number (RESOURCE.PLN) for every hull of the game.
# Hulls 1..105 have the numbers of the standard ship list. A planets.nu hull
# above 105 takes the picture of the hull it is derived from (parentid); a
# hull without a parent takes the picture of the standard hull of the same
# kind (carrier, torpedo ship, beam ship, freighter) with the nearest mass.
sub hullPictures {
    my $hulls = shift;
    my @std = (9, 10, 13, 14, 16, 18, 6, 29, 7, 20, 11, 15, 17, 12, 31, 32, 19, 33, 11, 5,
               45, 46, 47, 49, 50, 55, 54, 58, 60, 59, 57, 56, 61, 66, 68, 62, 63, 65, 64, 67,
               69, 72, 73, 74, 74, 76, 77, 78, 47, 79, 86, 84, 84, 85, 87, 88, 89, 90, 97, 98,
               99, 100, 101, 102, 104, 104, 103, 105, 106, 107, 108, 109, 110, 112, 113, 114, 86, 117, 118, 122,
               120, 119, 121, 123, 124, 128, 129, 131, 132, 133, 134, 135, 136, 137, 140, 141, 142, 143, 144, 146,
               148, 147, 149, 33, 33);
    my %pic;
    $pic{$_} = $std[$_ - 1] foreach (1 .. 105);
    return \%pic unless ref($hulls) eq 'ARRAY';
    my %byId;
    foreach (@$hulls) { $byId{$_->{id}} = $_ if ref($_) eq 'HASH' && defined $_->{id}; }
    my $kind = sub {
        my $h = shift;
        return 3 if ($h->{fighterbays} || 0) > 0;
        return 2 if ($h->{launchers} || 0) > 0;
        return 1 if ($h->{beams} || 0) > 0;
        return 0;
    };
    foreach my $h (@$hulls) {
        next unless ref($h) eq 'HASH' && $h->{id} > 105;
        # derived hull: follow the parents down to a standard hull
        my ($id, $n) = ($h->{id}, 0);
        while ($id > 105 && $n++ < 10 && exists $byId{$id} && ($byId{$id}{parentid} || 0) > 0) {
            $id = $byId{$id}{parentid};
        }
        if ($id >= 1 && $id <= 105) { $pic{$h->{id}} = $pic{$id}; next; }
        # no parent: nearest standard hull of the same kind
        my ($best, $bestDiff);
        foreach my $b (@$hulls) {
            next unless ref($b) eq 'HASH' && $b->{id} >= 1 && $b->{id} <= 105;
            next unless $kind->($b) == $kind->($h);
            my $d = abs(($b->{mass} || 0) - ($h->{mass} || 0));
            if (!defined $bestDiff || $d < $bestDiff) { $best = $b->{id}; $bestDiff = $d; }
        }
        $pic{$h->{id}} = defined $best ? $pic{$best} : 111;
    }
    return \%pic;
}

sub makeHullfuncFile {
    # Nu stores cloakiness in its spec file, but all other hull
    # functions appear as free-form text only. We therefore assume
    # the hull functions to be reasonably default, and generate
    # a hullfunc file which only updates the Cloak ability.
    # FIXME: what about AdvancedCloak?
    my $hulls = shift;
    print "Making hullfunc.txt...\n";
    open FILE, "> hullfunc.txt" or die "hullfunc.txt: $!\n";
    print FILE "# Hull function definitions for 'nu' game\n\n";
    print FILE "\%hullfunc\n\n";
    print FILE "Init = Default\n";
    print FILE "Function = Cloak\n";
    print FILE "Hull = *\n";
    print FILE "RacesAllowed = -\n";
    foreach (@$hulls) {
        if ($_->{cancloak}) {
            print FILE "Hull = ", $_->{id}, "\n";
            print FILE "RacesAllowed = +\n";
        }
    }
    close FILE;
}

# 0.4.40: the hulls the own race can build (rst.racehulls, planets.nu ids), cut
# at $MAX_HULLSLOTS; returns (\@ids, number cut off)
sub hullSlotIds {
    my $pRacehulls = shift;
    my @l = ref($pRacehulls) eq 'ARRAY' ? @$pRacehulls : ();
    my $cut = 0;
    if (@l > $MAX_HULLSLOTS) { $cut = @l - $MAX_HULLSLOTS; splice(@l, $MAX_HULLSLOTS); }
    return (\@l, $cut);
}

# 0.4.40: the same as places in HULLSPEC.DAT (as in truehull.dat)
sub hullSlotPlaces {
    my ($pIds, $cut) = hullSlotIds(shift);
    my @p;
    foreach my $id (@$pIds) {
        my $slot = $id > 105 ? stateGet($id) : $id;
        push @p, (defined($slot) && $slot ne '' ? $slot + 0 : 0);
    }
    return (\@p, $cut);
}

# 0.4.42: the planets.nu hull ids a race can really build in this game, by the rule
# of the planets.nu client (Race.GetGameHulls): the basic list of the race, two
# extra hulls, and the hulls that replace another one, each by its game setting.
# The own race: the list planets.nu sends (rst.racehulls).  Empty: not known.
sub raceGameHulls {
    my ($rst, $race) = @_;
    my $set = $rst->{settings} || {};
    my $id = ($race->{id} || 0) + 0;
    if ($rst->{player} && ($rst->{player}{raceid} || 0) == $id
        && ref($rst->{racehulls}) eq 'ARRAY' && @{$rst->{racehulls}}) {
        return @{$rst->{racehulls}};
    }
    # campaign and preset hull lists: the lists of the other players are not known
    return () if $set->{campaignmode} || $set->{presethulls};
    my @ids = grep { /^\d+$/ } split /\s*,\s*/, (defined($race->{basehulls}) ? $race->{basehulls} : '');
    return () if !@ids;
    my $add = sub { my $h = shift; push @ids, $h if !grep { $_ == $h } @ids; };
    $add->(106) if $set->{birdshaveenlighten} && $id == 3;
    $add->(123) if $set->{empirehasaggregator} && $id == 8;
    foreach (["repairshipreplacessagefrigate",      90,  1090],
             ["saurianlightfrigatereplacessaurian", 25,  3025],
             ["migtransportreplacesmigscout",       73,  1073],
             ["scorpiuscarrierreplacesscorpiuslight", 102, 1102],
             ["sscruiseriireplacessscruiser",       74,  1074],
             ["sscarrierplusreplacessscarrier",     76,  2076],
             ["skyfireplusreplacesskyfire",         48,  2048],
             ["d7creplacesd7a",                     34,  2034],
             ["quietusplusreplacesquietus",         58,  1058],
             ["cybernautlightreplacescybernaut",    83,  2083],
             ["ironslavescoutreplacesironslave",    85,  2085]) {
        my ($key, $from, $to) = @$_;
        next if !$set->{$key} || !grep { $_ == $from } @ids;
        @ids = grep { $_ != $from } @ids;
        $add->($to);
    }
    return @ids;
}

sub makeTruehullFile {
    my $pRacehulls = shift;
    my $player = shift;
    my $HullID;

    print "Making truehull.dat...\n";
    # 0.4.40: truehull.dat keeps 20 places per race (classic format); VPA64 4.1.74
    # reads the whole list (up to 48; 0.4.41 / 4.1.75: up to 255) from [TRUEHULL] in VPA64NU.INI
    {
        my ($pIds, $cut) = hullSlotIds($pRacehulls);
        my $n = ref($pRacehulls) eq 'ARRAY' ? scalar(@$pRacehulls) : 0;
        if ($cut) {
            print "WARNING: planets.nu lists $n hulls your race can build - VPA64 handles only the first $MAX_HULLSLOTS,\n";
            print "         the other $cut cannot be built with VPA64 (build them in the planets.nu client).\n";
        } elsif ($n > 20) {
            print "Your race can build $n hulls: truehull.dat has the first 20, VPA64NU.INI [TRUEHULL] all of them.\n";
        }
    }

    # Load existing file if any
    my @truehull = replicate(20*11, 0);
    if (open(TH, "< truehull.dat") or open(TH, "< $opt_rootDir/truehull.dat")) {
        my $th;
        binmode TH;
        read TH, $th, 20*11*2;
        close TH;
        @truehull = unpack("v*", $th);
    }

    # Merge race hulls
    for (my $i = 0; $i < 20; ++$i) {
        $truehull[($player-1)*20 + $i] = ($i < @$pRacehulls ? $pRacehulls->[$i] : 0);
        # Map ID > 105
        if (($truehull[($player-1)*20 + $i]) > 105) {
            $truehull[($player-1)*20 + $i] = stateGet(($truehull[($player-1)*20 + $i]));
            print "Hull $pRacehulls->[$i] transformed to $truehull[($player-1)*20 + $i]\n";
        }
    }

    # Write
    open(TH, "> truehull.dat") or die "truehull.dat: $!\n";
    binmode TH;
    print TH pack("v*", @truehull);
    close TH;
}

sub makeRaceNameFile {
    my $parsedReply = shift;

    print "Making race.nm...\n";

    # Build the file; 0.4.45: a race that plays more than once: "The Feds 2"
    my $full = '';
    my $short = '';
    my $adj = '';
    foreach (1 .. 11) {
        $full  .= pack("A30", rstSlotName($parsedReply, $_, 'name', 30));
        $short .= pack("A20", rstSlotName($parsedReply, $_, 'shortname', 20));
        $adj   .= pack("A12", rstSlotName($parsedReply, $_, 'adjective', 12));
    }

    # Write
    open(RN, "> race.nm") or die "race.nm: $!\n";
    binmode RN;
    print RN $full, $short, $adj;
    close RN;
}

sub makeResult {
    my $parsedReply = shift;
    my $player = shift;
    my $timestamp = shift;
    my $race = rstMapOwnerToRace($parsedReply, $player);
    my $fileName = "player$race.rst";
    print "Making $fileName...\n";

    # Create result file with stub header
    # Sections are:
    #   ships
    #   targets
    #   planets
    #   bases
    #   messages
    #   shipxy
    #   gen
    #   vcr
    #   kore
    #   skore
    my @offsets = replicate(10, 0);
    open RST, "> $fileName" or die "$fileName: $!\n";
    binmode RST;
    rstWriteHeader(@offsets);

    # Make file sections
    my $ships = rstPackShips($parsedReply, $player);
    $offsets[0] = tell(RST)+1;
    print RST $ships;

    my $targets = rstPackTargets($parsedReply, $player);
    $offsets[1] = tell(RST)+1;
    print RST $targets;

    my $planets = rstPackPlanets($parsedReply, $player);
    $offsets[2] = tell(RST)+1;
    print RST $planets;

    my $bases = rstPackBases($parsedReply, $player);
    $offsets[3] = tell(RST)+1;
    print RST $bases;

    my @msgs = (rstPackMessages($parsedReply, $player),
                rstSynthesizeMessages($parsedReply, $player));
    $offsets[4] = tell(RST)+1;
    rstWriteMessages(@msgs);

    my $shipxy = rstPackShipXY($parsedReply, $player);
    $offsets[5] = tell(RST)+1;
    print RST $shipxy;

    my $gen = rstPackGen($parsedReply, $player, $ships, $planets, $bases, $timestamp);
    $offsets[6] = tell(RST)+1;
    print RST $gen;

    my $vcrs = rstPackVcrs($parsedReply, $player);
    $offsets[7] = tell(RST)+1;
    print RST $vcrs;

    # Finish
    rstWriteHeader(@offsets);
    close RST;

    my $trn = "player$race.trn";
    if (unlink($trn)) {
        print "Removed $trn.\n";
    }
}

sub makeUtilData {
    my $parsedReply = shift;
    my $player = shift;
    my $timestamp = shift;
    my $race = rstMapOwnerToRace($parsedReply, $player);
    my $fileName = "util$race.dat";
    print "Making $fileName...\n";

    open UTIL, "> $fileName" or die "$fileName: $!\n";
    binmode UTIL;
    utilWrite(13,
              $timestamp . pack("vvCCV8A32",
                                $parsedReply->{rst}{settings}{turn},
                                $race,
                                3, 0,       # claim to be Host 3.0
                                0, 0, 0, 0, 0, 0, 0, 0,  # digests not filled in
                                $parsedReply->{rst}{settings}{name}));

    # Scores
    utilMakeScore($parsedReply, "militaryscore",  1000, "Military Score (Nu)");
    utilMakeScore($parsedReply, "inventoryscore", 1001, "Inventory Score (Nu)");
    utilMakeScore($parsedReply, "prioritypoints",    2, "Build Points (Nu)");

    # Ion storms (FIXME: should place them in RST)
    foreach (@{$parsedReply->{rst}{ionstorms}}) {
        utilWrite(17, pack("v9",
                           $_->{id},
                           $_->{x},
                           $_->{y},
                           $_->{voltage},
                           $_->{heading},
                           $_->{warp},
                           $_->{radius},
                           int(($_->{voltage} + 49)/50),
                           ($_->{isgrowing} ? 0 : 1)));     # 0.4.27: VGAP3 1 = growing, planets.nu the other way round
    }

    # Minefields
    foreach (@{$parsedReply->{rst}{minefields}}) {
        # Only current fields. Old fields are managed by PCC.
        if ($_->{infoturn} == $parsedReply->{rst}{settings}{turn}) {
            # ignored fields: friendlycode, radius
            utilWrite(0, pack("vvvvVvvv",
                              $_->{id},
                              $_->{x},
                              $_->{y},
                              rstMapOwnerToRace($parsedReply, $_->{ownerid}),
                              $_->{units},
                              $_->{isweb} ? 1 : 0,
                              0, 2));
#                              $_->{isweb} ? 1 : 0)); Still not sure about this, Quapla 26.2.23 - I will check this                              
        }
    }
    
    # Targets
    foreach my $ship (@{$parsedReply->{rst}{ships}}) {
        if ($ship->{ownerid} != $player) {
            if ($ship->{hullid} > 105) {
              print "makeUtilData:  Ship $ship->{id} mit hull $ship->{hullid} already patched\n"; 
            } #Patch ship's hullid            
            utilWrite(10, pack("v7A20", $ship->{id}, rstMapOwnerToRace($parsedReply, $ship->{ownerid}),
                          $ship->{warp}, $ship->{x}, $ship->{y}, $ship->{hullid}, $ship->{heading}, $ship->{name}));
        }
    }

    # Allied bases
    foreach my $base (@{$parsedReply->{rst}{starbases}}) {
        # Since we're getting allied bases as well, we must filter here
        my $baseOwner = rstGetBaseOwner($base, $parsedReply);
        if ($baseOwner != 0 && $baseOwner != $player) {
            utilWrite(11, pack("vv", $base->{planetid}, rstMapOwnerToRace($parsedReply, $baseOwner)));
        }
    }
    
    # Allied Planets
    # Since we're getting all planets, we must filter here
    foreach my $planet (@{$parsedReply->{rst}{planets}}) {
        next if $planet->{ownerid} == $player || $planet->{ownerid} == 0 ;
        # 0.4.20: the owner as race (was the player number of planets.nu: in a game
        # where the Robots are player 2 VPA64 showed "Lizard"); an unknown
        # temperature (-1) as 101, which VPA64 takes as "not known" (was shown as "Cool -1")
        utilWrite(12, pack("v5V8", $planet->{id}, rstMapOwnerToRace($parsedReply, $planet->{ownerid}),
        (defined($planet->{temp}) && $planet->{temp} >= 0 ? $planet->{temp} : 101),
        (defined($planet->{nativeclans}) && $planet->{nativeclans} < 0 ? 65535 : $planet->{nativetype}),   # natives not known

        $planet->{nativegovernment}, $planet->{nativeclans}*100, $planet->{neutronium}, $planet->{tritanium},
        $planet->{duranium}, $planet->{molybdenum}, $planet->{clans}*100, $planet->{supplies},$planet->{megacredits} ));
    }
    #    --- Type 12 (allied planet) ---
    # +0     WORD    Planet Id
    # +2     WORD    Owner
    # +4     WORD    Temperature (0-100, actual value, not 100-F)
    # +6     WORD    Native race
    # +8     WORD    Native government
    #+10     DWORD   Natives (number of natives, not clans!)
    #+14   4 DWORDs  Mined minerals (N,T,D,M)
    #+30     DWORD   Colonists (number of colonists, not clans!)
    #+34     DWORD   Supplies
    #+38     DWORD   Money

    # 0.4.15: VPA64 4.1.1 draws the star clusters itself (VPA64NU.INI, [STARS]);
    # they are no longer written as Ufo, which showed only one circle per star.
    foreach my $stars (()) {
        utilWrite(33, pack("v7A20A20A20v", $stars->{id}, $stars->{x}, $stars->{y}, 1, $stars->{radius}, 0, 0,
                      $stars->{name}, "Radius:", pack('L', $stars->{radius}), 0));
        utilWrite(33, pack("v7A20A20A20v", $stars->{id}, $stars->{x}, $stars->{y}, 2, int(sqrt($stars->{mass}) + 0.5), 0, 0,
                      $stars->{name}, "Mass:", pack('L', $stars->{mass}), 0));
                      
    }
    # UFO - Nebula / Asteriods etc...
    #--- Type 33 (General Object) [PHost 2.10+] ---
    # +0     WORD    Id (Ufo Id, or bigger than 1000 if there isn't a matching
    #                Ufo record)
    # +2     WORD    X
    # +4     WORD    Y
    # +6     WORD    Color
    # +8     WORD    Radius
    #+10     WORD    Speed
    #+12     WORD    Heading
    #+14  20 BYTEs   Name
    #+34  20 BYTEs   Info 1
    #+54  20 BYTEs   Info 2
    #+74     WORD    Type code
    #+76   n BYTEs   optional additional information

    
    # TODO: explosions. Problem is that PCC2 cannot yet display those.
    # TODO: enemy planet scans


    # Drop mines
    if (stateGet('dropmines')) {
        makeDropMines($parsedReply, $player);
    }

    close UTIL;
}

sub makeDropMines {
    my $parsedReply = shift;
    my $player = shift;
    my %knownMines;
    my $ndelete = 0;

    # Generate list of known mines
    foreach (@{$parsedReply->{rst}{minefields}}) {
        $knownMines{$_->{id}} = 1;
    }

    # Open chart DB
    my $cdb = "chart$player.cc";
    if (!open(DB, "< $cdb")) { return }
    binmode DB;

    # Read header
    my $header;
    if (read(DB, $header, 16) != 16) { die "$cdb: too short" }
    my ($magic, $turn, $pos, $pprop, $sprop) = unpack "A8vvvv", $header;
    seek DB, $pos, 0;

    # Read blocks
    while (read(DB, $header, 6) == 6) {
        my ($type, $size) = unpack "vV", $header;
        if ($size > 1000000) {
            print "ERROR: unable to parse chart database, impossible block size ($size)\n";
            last;
        }
        my $data;
        read DB, $data, $size;
        if ($type == 4) {
            # Minefields. 16 bytes per block.
            for (my $pos = 0; $pos + 16 <= length($data); $pos += 16) {
                my $id = unpack "v", substr($data, $pos, 2);
                if (!exists($knownMines{$id})) {
                    # This field is known to PCC, but not to Nu, not even as an old one,
                    # so delete it. It must have nonzero coordinates to be accepted by
                    # PCC, and zero units to be recognized as a deletion.
                    utilWrite(0, pack("vvvvVv", $id, 1, 1, 1, 0, 0));
                    ++$ndelete;
                }
            }
        }
    }
    print "Wrote $ndelete minefield deletions.\n" if $ndelete;

    close DB;
}


######################################################################
#
#  Unpack
#
######################################################################

sub doUnpack {
    # Read state
    my $body = readFile($opt_rst);
    print "Parsing result...\n";
    my $parsedReply = jsonParse($body);
    stateCheckReply($parsedReply);

    # Timestamp
    my $timestamp = rstMakeTimeStamp($parsedReply);

    # Specs
    makeAllSpecFiles($parsedReply);

    # Prepare
    my $player = $parsedReply->{rst}{player}{id};
    my $race = rstMapOwnerToRace($parsedReply, $player);
    my $disSig = ' 'x10;
    my $datSig = "!\"#\$%&'()*";
    my $pControl = [replicate(2499, 0)];

    # Flow tracking: for each coordinate:
    #   tritaniumUsed, duraniumUsed, molybdenumUsed, cashUsed, suppliesUsed:
    #       Resources used for building. Units that build add to these values.
    #       Units that store these resources have this value added to their
    #       old value.
    #   torpXBuilt, fightersBuilt, cashMade:
    #       Units built. Builders add to these values. Units that store these,
    #       have this value removed from their old value.
    my $pAdjust = {};

    # Bases
    my ($bdat, $bdis) = unpPackBases($parsedReply, $player, $pControl, $pAdjust);
    unpWriteFile("bdata$race.dat", $bdat, $datSig);
    unpWriteFile("bdata$race.dis", $bdis, $disSig);
    unpWriteBase11($race);              # 0.4.14

    # Planets
    my ($pdat, $pdis) = unpPackPlanets($parsedReply, $player, $pControl, $pAdjust);
    unpWriteFile("pdata$race.dat", $pdat, $datSig);
    unpWriteFile("pdata$race.dis", $pdis, $disSig);

    # Ships
    my ($sdat, $sdis) = unpPackShips($parsedReply, $player, $pControl, $pAdjust);
    unpWriteFile("ship$race.dat", $sdat, $datSig);
    unpWriteFile("ship$race.dis", $sdis, $disSig);

    # Simple files
    unpWriteFile("target$race.dat", rstPackTargets($parsedReply, $player), $datSig);
    unpWriteFile("vcr$race.dat",    rstPackVcrs($parsedReply, $player), $datSig);
    unpWriteFile("shipxy$race.dat", rstPackShipXY($parsedReply, $player), $datSig);

    # Messages
    my @msgs = (rstPackMessages($parsedReply, $player),
                rstSynthesizeMessages($parsedReply, $player));
    unpWriteMessages("mdata$race.dat", @msgs);
    nuInboxPlayer($parsedReply, $race, 'unpack');      # 0.4.35: player messages also in the inbox (F3)
    if (open(my $flg, ">", "VPA64CP437.FLG")) { print $flg "c2nu 0.4.36: the game files are in code page 437\r\n"; close $flg; }

    # 0.4.33: an outbox with messages not sent yet stays (they go with the next
    # maketurn); otherwise a new, empty one
    my $keepOut = 0;
    if (open(my $mo, "<", "mess$race.dat")) {
        binmode $mo; my $cnt = '';
        read($mo, $cnt, 2); close $mo;
        $keepOut = (length($cnt) == 2 && unpack('v', $cnt) > 0);
    }
    if ($keepOut) { print "Keeping mess$race.dat - messages there are not sent yet.\n"; }
    else { unpWriteFile("mess$race.dat", "\0\0"); }

    # GEN
    unpWriteFile("gen$race.dat", unpPackGen($parsedReply, $player,
                                            $sdat.$datSig.$sdis.$disSig,
                                            $pdat.$datSig.$pdis.$disSig,
                                            $bdat.$datSig.$bdis.$disSig,
                                            $timestamp));

    # Control
    unpWriteFile("contrl$race.dat", pack("V*", @$pControl));

    # Remove files we don't create
    foreach ("control.dat", "kore$race.dat", "skore$race.dat", "mess35$race.dat") {
        if (unlink($_)) {
            print "Removed $_.\n";
        }
    }

    # Update indexes
    unpUpdateIndex($race);

    # Make util.dat with assorted info
    makeUtilData($parsedReply, $parsedReply->{rst}{player}{id}, $timestamp);

    # Set VPA Files: VPAADDON.INI + MAP.INI
    makeVPAfiles($parsedReply);

    # Log failed flows
    unpLogFailedFlows($pAdjust);
}

# Write a single file
sub unpWriteFile {
    my $fname = shift;
    print "Making $fname...\n";
    open OUT, "> $fname" or die "$fname: $!\n";
    binmode OUT;
    print OUT @_;
    close OUT;
}

# Write messages
sub unpWriteMessages {
    my $fname = shift;
    my $nmessages = @_;

    # Create file
    print "Making $fname...\n";
    open OUT, "> $fname" or die "$fname: $!\n";
    binmode OUT;

    # Write preliminary header
    print OUT 'x' x (($nmessages * 6) + 2);

    # Write messages, generating header
    my $header = pack('v', $nmessages);
    foreach (@_) {
        $header .= pack('Vv', tell(OUT)+1, length($_));
        print OUT $_;
    }

    # Update header
    seek OUT, 0, 0;
    print OUT $header;
    close OUT;
}

sub unpPackGen {
    my $parsedReply = shift;
    my $player = shift;
    my $ships = shift;
    my $planets = shift;
    my $bases = shift;
    my $timestamp = shift;

    # Find turn number
    my $turn = $parsedReply->{rst}{settings}{turn};

    # Find scores
    my @scores = replicate(44, 0);
    foreach my $p (@{$parsedReply->{rst}{scores}}) {
        my $slot = rstMapOwnerToRace($parsedReply, $p->{ownerid});       # 0.4.45: was the player id <= 11
        if ($slot > 0 && $slot <= 11 && $p->{turn} == $turn) {
            my $pos = ($slot - 1) * 4;
            $scores[$pos] = $p->{planets};
            $scores[$pos+1] = $p->{capitalships};
            $scores[$pos+2] = $p->{freighters};
            $scores[$pos+3] = $p->{starbases};
        }
    }

    return $timestamp
      . pack("v*", @scores)
        . pack("v", rstMapOwnerToRace($parsedReply, $player))
          . "NOPASSWORD          "
            . '?'
              . pack("V*",
                     rstChecksum($ships),
                     rstChecksum($planets),
                     rstChecksum($bases))
                . "\0\0          "
                  . pack("v", $turn)
                    . pack("v", rstChecksum($timestamp));
}

# Update init.tmp
sub unpUpdateIndex {
    my $race = shift;

    # Read
    my @index;
    if (open(TMP, "< init.tmp")) {
        my $txt;
        binmode TMP;
        read TMP, $txt, 22;
        @index = unpack "v*", $txt;
        close TMP;
    }

    # Update
    while (@index < 11) { push @index, 0 }
    $index[$race-1] = 1;
    unpWriteFile("init.tmp", pack("v*", @index));
}

sub unpPackBases {
    my ($parsedReply, $player, $pControl, $pAdjust) = @_;

    my @dat;
    my @dis;
    # 0.4.40: BDATA has 20 hull places; places 21..48 (0.4.41: 21..255) go to VPA64BASEn.INI [HULLNOW]/[HULLOLD]
    my ($pAll) = hullSlotIds($parsedReply->{rst}{racehulls});
    my @allHulls = @$pAll;
    my @myHulls = @allHulls[0 .. ($#allHulls < 19 ? $#allHulls : 19)];
    while (@myHulls < 20) { push @myHulls, 0 }
    %g_hull48 = ();

    foreach my $base (@{$parsedReply->{rst}{starbases}}) {
        # Since we're getting allied bases as well, we must filter here
        next if rstGetBaseOwner($base, $parsedReply) != $player;

        # Flow tracking
        my $planet = asearch($parsedReply->{rst}{planets}, 'id', $base->{planetid}, { x=>0, y=>0 });
        my $adjkey = $planet->{x} . "," . $planet->{y};

        # Id, Owner
        my $dat = pack("v2", $base->{planetid}, rstMapOwnerToRace($parsedReply, $player));
        my $dis = $dat;

        # Defense
        $dat .= pack("v", $base->{defense});
        $dis .= pack("v", $base->{defense} - $base->{builtdefense});
        $pAdjust->{$adjkey}{cashUsed} += 10*$base->{builtdefense};
        $pAdjust->{$adjkey}{duraniumUsed} += $base->{builtdefense};

        # Damage
        $dat .= pack("v", $base->{damage});
        $dis .= pack("v", $base->{damage});

        # Tech
        foreach(qw(engine hull beam torp)) {
            my $new = $base->{$_."techlevel"};
            my $old = $base->{$_."techlevel"} - $base->{$_."techup"};
            $dat .= pack("v", $new);
            $dis .= pack("v", $old);
            $pAdjust->{$adjkey}{cashUsed} += 50*$new*($new-1) - 50*$old*($old-1);
        }

        # Engines
        foreach (1 .. 9) {
            my $stock = unpFindStock($base->{id}, $parsedReply, 2, $_);
            my $engine = asearch($parsedReply->{rst}{engines}, "id", $_);
            $dat .= pack("v", $stock->{amount});
            $dis .= pack("v", $stock->{amount} - $stock->{builtamount});
            unpAddCost($pAdjust, $adjkey, $stock->{builtamount}, $engine, 'cost');
        }

        # Hulls
        foreach (@myHulls) {
            if ($_) {
                my $stock = unpFindStock($base->{id}, $parsedReply, 1, $_);
                my $hull = asearch($parsedReply->{rst}{hulls}, "id", $_);
                $dat .= pack("v", $stock->{amount});
                $dis .= pack("v", $stock->{amount} - $stock->{builtamount});
                unpAddCost($pAdjust, $adjkey, $stock->{builtamount}, $hull, 'cost');
            } else {
                $dat .= "\0\0";
                $dis .= "\0\0";
            }
        }
        if (@allHulls > 20) {   # 0.4.40: hull places 21..48 (0.4.41: 21..255)
            my (@now, @old);
            foreach (@allHulls[20 .. $#allHulls]) {
                my $stock = unpFindStock($base->{id}, $parsedReply, 1, $_);
                my $hull = asearch($parsedReply->{rst}{hulls}, "id", $_);
                push @now, $stock->{amount} + 0;
                push @old, $stock->{amount} - $stock->{builtamount};
                unpAddCost($pAdjust, $adjkey, $stock->{builtamount}, $hull, 'cost');
            }
            $g_hull48{$base->{planetid}} = [\@now, \@old];
        }

        # Beams
        foreach (1 .. 10) {
            my $stock = unpFindStock($base->{id}, $parsedReply, 3, $_);
            my $beam = asearch($parsedReply->{rst}{beams}, "id", $_);
            $dat .= pack("v", $stock->{amount});
            $dis .= pack("v", $stock->{amount} - $stock->{builtamount});
            unpAddCost($pAdjust, $adjkey, $stock->{builtamount}, $beam, 'cost');
        }

        # Launchers
        foreach (1 .. 10) {
            my $stock = unpFindStock($base->{id}, $parsedReply, 4, $_);
            my $tube = asearch($parsedReply->{rst}{torpedos}, "id", $_);
            $dat .= pack("v", $stock->{amount});
            $dis .= pack("v", $stock->{amount} - $stock->{builtamount});
            unpAddCost($pAdjust, $adjkey, $stock->{builtamount}, $tube, 'launchercost');
        }

        # Torps
        foreach (1 .. 10) {
            my $stock = unpFindStock($base->{id}, $parsedReply, 5, $_);
            my $tube = asearch($parsedReply->{rst}{torpedos}, "id", $_);
            my $new = $stock->{amount};
            my $old = $stock->{amount} - $stock->{builtamount};
            unpAdjustProduce(\$old, $pAdjust, $adjkey, "torp".$_."Built");
            $dat .= pack("v", $new);
            $dis .= pack("v", $old);
            $pAdjust->{$adjkey}{cashUsed} += $stock->{builtamount} * $tube->{torpedocost};
            $pAdjust->{$adjkey}{tritaniumUsed} += $stock->{builtamount};
            $pAdjust->{$adjkey}{duraniumUsed} += $stock->{builtamount};
            $pAdjust->{$adjkey}{molybdenumUsed} += $stock->{builtamount};
        }

        # 0.4.14: launchers and torpedoes of type 11 (Quantum). BDATA has no
        # place for them; they go to VPA64BASEn.INI (see unpWriteBase11).
        {
            my $tube = asearch($parsedReply->{rst}{torpedos}, "id", 11);
            if (defined($tube)) {
                my $ls = unpFindStock($base->{id}, $parsedReply, 4, 11);
                my $ts = unpFindStock($base->{id}, $parsedReply, 5, 11);
                my $lnew = $ls->{amount};
                my $lold = $ls->{amount} - $ls->{builtamount};
                unpAddCost($pAdjust, $adjkey, $ls->{builtamount}, $tube, 'launchercost');
                my $tnew = $ts->{amount};
                my $told = $ts->{amount} - $ts->{builtamount};
                unpAdjustProduce(\$told, $pAdjust, $adjkey, "torp11Built");
                $pAdjust->{$adjkey}{cashUsed} += $ts->{builtamount} * $tube->{torpedocost};
                $pAdjust->{$adjkey}{tritaniumUsed} += $ts->{builtamount};
                $pAdjust->{$adjkey}{duraniumUsed} += $ts->{builtamount};
                $pAdjust->{$adjkey}{molybdenumUsed} += $ts->{builtamount};
                $g_base11{$base->{planetid}} = [$lnew, $tnew, $lold, $told];
            }
        }

        # Fighters
        {
            my $new = $base->{fighters};
            my $old = $base->{fighters} - $base->{builtfighters};
            unpAdjustProduce(\$old, $pAdjust, $adjkey, "fightersBuilt");
            $dat .= pack("v", $new);
            $dis .= pack("v", $old);
            $pAdjust->{$adjkey}{cashUsed} += $base->{builtfighters} * 100;
            $pAdjust->{$adjkey}{tritaniumUsed} += $base->{builtfighters} * 3;
            $pAdjust->{$adjkey}{molybdenumUsed} += $base->{builtfighters} * 2;
        }

        # Missions
        $dat .= pack("v3", $base->{targetshipid}, $base->{shipmission}, $base->{mission});
        $dis .= pack("v3", 0,                     0,                    $base->{mission});
        #print ("unpack Base: $base->{planetid}, Mission: $base->{mission}, ShipMission: $base->{shipmission}, ShipTarget: $base->{targetshipid}, Mission1Target $base->{mission1target} \n");
        # Build order
        my $buildSlot = 0;
        if ($base->{isbuilding}) {
            for (0 .. $#allHulls) {     # 0.4.40: slot up to 48 (0.4.41: 255)
                if ($base->{buildhullid} == $allHulls[$_]) {
                    $buildSlot = $_+1;
                    last;
                }
            }
            if (!$buildSlot) {
                print STDERR "WARNING: base $base->{planetid} is building a ship that you cannot build\n";
            }
        }
        $dat .= pack("v7", $buildSlot, $base->{buildengineid}, $base->{buildbeamid}, $base->{buildbeamcount},
                     $base->{buildtorpedoid}, $base->{buildtorpcount}, 0);
        $dis .= pack("v7", 0, 0, 0, 0, 0, 0, 0);

        # Remember
        push @dat, $dat;
        push @dis, $dis;
        $pControl->[$base->{planetid} + 999] = rstChecksum($dat);
    }

    (pack("v", scalar(@dat)) . join('', @dat),
     pack("v", scalar(@dis)) . join('', @dis));
}

sub unpPackPlanets {
    my ($parsedReply, $player, $pControl, $pAdjust) = @_;

    my @dat;
    my @dis;

    # This field list is dually-used for packing and filtering.
    # A planet is included in the result if it has at least one
    # of those fields with a sensible value.
    my @fields = qw(mines factories defense
                    neutronium tritanium duranium molybdenum
                    clans supplies megacredits
                    groundneutronium groundtritanium groundduranium groundmolybdenum
                    densityneutronium densitytritanium densityduranium densitymolybdenum
                    colonisttaxrate nativetaxrate
                    colonisthappypoints nativehappypoints
                    nativegovernment
                    nativeclans
                    nativetype);
    # NoSupplies -> different Structure Costs - Avoiding Flow-Error while unpacking, Quapla 8.2.23
    # Todo: Parse Torpedos made, unlimitedfuel, unlimitedammo, nowarpwells for VPA support, too
    my @structCosts = (4, 3, 10);
    if ($parsedReply->{rst}{settings}{nosupplies}) {
        @structCosts = (5, 4, 11);
    }

    foreach my $planet (@{$parsedReply->{rst}{planets}}) {
        if ($planet->{friendlycode} ne '???' || grep {$planet->{$_} > 0} @fields) {
            # Flow tracking
            my $adjkey = $planet->{x} . "," . $planet->{y};

            # Id, owner
            my $dat = pack("vvA3",
                           rstMapOwnerToRace($parsedReply, $planet->{ownerid}),
                           $planet->{id},
                           $planet->{friendlycode});
            my $dis = $dat;

            if ($planet->{ownerid} == $player) {
                # Track base building
                if ($planet->{buildingstarbase}) {
                    $pAdjust->{$adjkey}{cashUsed} += 900;
                    $pAdjust->{$adjkey}{tritaniumUsed} += 402;
                    $pAdjust->{$adjkey}{duraniumUsed} += 120;
                    $pAdjust->{$adjkey}{molybdenumUsed} += 340;
                }

                # Structures
                foreach (0 .. 2) {
                    my $built = $planet->{"built".$fields[$_]};
                    my $new = $planet->{$fields[$_]};
                    my $old = $new - $built;
                    $dat .= pack("v", $new);
                    $dis .= pack("v", $old);
                    $pAdjust->{$adjkey}{suppliesUsed} += $built;
                    $pAdjust->{$adjkey}{cashUsed} += $structCosts[$_] * $built;
                }

                # Minerals
                foreach (qw(neutronium tritanium duranium molybdenum)) {
                    my $new = $planet->{$_};
                    my $old = unpAdjustUse($new, $pAdjust, $adjkey, $_."Used");
                    $dat .= pack("V", $new);
                    $dis .= pack("V", $old);
                }

                # Clans
                $dat .= pack("V", $planet->{clans});
                $dis .= pack("V", $planet->{clans});

                # Supplies and MC Quapla Handle Nosupplies here, done 18.3.23
                my $newMC = $planet->{megacredits};
                my $oldMC = $planet->{megacredits} - $planet->{suppliessold};
                my $newSup = $planet->{supplies};
                my $oldSup = $planet->{supplies} + $planet->{suppliessold};

                $oldSup = unpAdjustUse($oldSup, $pAdjust, $adjkey, "suppliesUsed");
                $oldMC  = unpAdjustUse($oldMC,  $pAdjust, $adjkey, "cashUsed");
                if ($parsedReply->{rst}{settings}{nosupplies}) {
                  $oldMC += $oldSup;
                  $oldSup = 0;
                  #print "Planet: $planet->{id} - oldSup: $oldSup - oldMC: $oldMC\n";
                }
                if ($oldMC < 0) {
                    $pAdjust->{$adjkey}{cashMade} -= $oldMC;
                    $oldMC = 0;
                }

                $dat .= pack("VV", $newSup, $newMC);
                $dis .= pack("VV", $oldSup, $oldMC);
            } else {
                my $v = rstPackFields($planet, "v3V7", qw(mines factories defense
                                                          neutronium tritanium duranium molybdenum
                                                          clans supplies megacredits));
                $dat .= $v;
                $dis .= $v;
            }

            # Ground, Natives, Taxes
            my $env = rstPackFields($planet, "V4v9Vv",
                                    qw(groundneutronium groundtritanium groundduranium groundmolybdenum
                                       densityneutronium densitytritanium densityduranium densitymolybdenum
                                       colonisttaxrate nativetaxrate
                                       colonisthappypoints nativehappypoints
                                       nativegovernment
                                       nativeclans
                                       nativetype));
            $env .= pack("v", $planet->{temp} >= 0 ? 100 - $planet->{temp} : -1);
            $env .= pack("v", $planet->{buildingstarbase});
            $dat .= $env;
            $dis .= $env;

            push @dat, $dat;
            push @dis, $dis;

            $pControl->[$planet->{id} + 499] = rstChecksum($dat);
        }
    }

    (pack("v", scalar(@dat)) . join('', @dat),
     pack("v", scalar(@dis)) . join('', @dis));
}

sub unpPackShips {
    my ($parsedReply, $player, $pControl, $pAdjust) = @_;

    my @dat;
    my @dis;

    foreach my $ship (@{$parsedReply->{rst}{ships}}) {
        if ($ship->{hullid} > 105) {
            print "unpPackShips:  Ship $ship->{id} mit hull $ship->{hullid} patched to";  #Patch ship's hullid
            $ship->{hullid} = stateGet($ship->{hullid});
            print " hull $ship->{hullid}\n";
        } #Patch ship's hullid
        if ($ship->{ownerid} == $player) {
            # Flow tracking
            my $adjkey = $ship->{x} . "," . $ship->{y} . " Ship ID " . $ship->{ownerid};

            # Id, owner, fcode, warp, location, most specs
            my $dat = rstPackFields($ship, "v", qw(id));
            $dat .= pack("v", rstMapOwnerToRace($parsedReply, $ship->{ownerid}));
            $dat .= rstPackFields($ship,
                                  "A3v",
                                  qw(friendlycode warp));
            $dat .= pack("vv",
                         $ship->{targetx} - $ship->{x},
                         $ship->{targety} - $ship->{y});
            $dat .= rstPackFields($ship,
                                  "v8",
                                  qw(x y engineid hullid beamid beams bays torpedoid));

            my $dis = $dat;

            # Ammo
            my $newAmmo = $ship->{ammo};
            my $oldAmmo = $newAmmo;
            if ($ship->{torps} > 0) {
                $oldAmmo = unpAdjustConsume($oldAmmo, $pAdjust, $adjkey, "torp".$ship->{torpedoid}."Built");
            }
            if ($ship->{bays} > 0) {
                $oldAmmo = unpAdjustConsume($oldAmmo, $pAdjust, $adjkey, "fightersBuilt");
            }
            $dat .= pack("v", $newAmmo);
            $dis .= pack("v", $oldAmmo);

            # Torp launcher count
            $dat .= pack("v", $ship->{torps});
            $dis .= pack("v", $ship->{torps});

            # Mission
            # Quapla Check Unload Money here
            # Plan: If Unload mission += 900 - mission1target += tranfermc - Not for Tow Mission!
            # $ship->{transfertargettype} 1= unload 2=transfer 3=jettissson - need to check?
            my $msn;
            my $addmission = 0;
            my $addtarget = 0;
            if ($ship->{mission} > 20) {
              print ("unpPackShips:  Ship $ship->{id} mit hull $ship->{hullid} Mission: $ship->{mission} Target: $ship->{mission1target} \n");
            }
            if (($ship->{transfermegacredits} > 0) && ($ship->{mission} != 6) &&
                $parsedReply->{rst}{settings}{directtransfermc}) {
                $addmission = 900;
                $addtarget = $ship->{transfermegacredits};
                print "WARNING VPA 3.81 feature: Ship: $ship->{id} mission $ship->{mission} transfered megacredits: $addtarget\n";
            }
            
            if ($ship->{mission} >= 0) {
                # Missions are off-by-one!
                $msn = pack("v", $ship->{mission} + 1 + $addmission);
            } else {
                $msn = pack("v", $ship->{mission});
            }
            $msn .= pack("v", rstMapOwnerToRace($parsedReply, $ship->{enemy}));
            # VPA64 4.0a8: missions from 15 up (VPA number 16 up) keep both targets:
            # mission1target in the intercept slot ("I"), mission2target in the tow slot ("T")
            $msn .= pack("v", $ship->{mission} == 6 ? $ship->{mission1target} :
                              ($ship->{mission} >= 15 && !$addmission) ? $ship->{mission2target} : $addtarget);
            
            $dat .= $msn;
            $dis .= $msn;

            # Damage, Crew, Clans, Name
            $dat .= rstPackFields($ship, "v3A20", qw(damage crew clans name));
            $dis .= rstPackFields($ship, "v3A20", qw(damage crew clans name));

            # Minerals
            foreach (qw(neutronium tritanium duranium molybdenum supplies)) {
                my $new = $ship->{$_};
                my $old = unpAdjustUse($new, $pAdjust, $adjkey, $_."Used");
                $dat .= pack("v", $new);
                $dis .= pack("v", $old);
            }

            # Transfers
            # FIXME: jettison?
            if ($ship->{transfertargettype} == 1) {
                # Unload
                #Adddition for new VPA V3.80 client (30th Anniversary)
                $dat .= rstPackFields($ship,"v7", qw(transferneutronium transfertritanium
                        transferduranium transfermolybdenum transferclans transfersupplies
                        transfertargetid));                
            } elsif ($ship->{transfertargettype} == 3) {
                # Jettison
                $dat .= rstPackFieldsJet($ship,
                                         "v7",
                                         qw(transferneutronium transfertritanium
                                            transferduranium transfermolybdenum
                                            transferclans transfersupplies));
                print "WARNING: Jettison experimantal\n";
            } else {
                $dat .= "\0" x 14;
            }
            $dis .= "\0" x 14;
            if ($ship->{transfertargettype} == 2) {
                # Transfer
                $dat .= rstPackFields($ship,
                                      "v7",
                                      qw(transferneutronium transfertritanium
                                         transferduranium transfermolybdenum
                                         transferclans transfersupplies
                                         transfertargetid));                
            } else {
                $dat .= "\0" x 14;
            }
            $dis .= "\0" x 14;

            #if ($ship->{transfertargettype} == 3) {
            #    print "WARNING: Jettison not implemented yet\n";
            #}

            # Remainder of mission
            $msn = pack("v", ($ship->{mission} == 7 || $ship->{mission} >= 15) ? $ship->{mission1target} : 0);
            $dat .= $msn;
            $dis .= $msn;

            # Cash
            if ($ship->{megacredits} >= 65536) {
              print "WARNING VPA handles max 65K cash: Ship: $ship->{id} has $ship->{megacredits} megacredits. Do not alter.\n";
            }
            my $newMC = $ship->{megacredits};
            my $oldMC = unpAdjustUse($newMC, $pAdjust, $adjkey, "cashUsed");
            $oldMC = unpAdjustConsume($oldMC, $pAdjust, $adjkey, "cashMade");

            $dat .= pack("v", $newMC);
            $dis .= pack("v", $oldMC);

            # Remember
            push @dat, $dat;
            push @dis, $dis;

            if ($ship->{id} <= 500) {
                $pControl->[$ship->{id} - 1] = rstChecksum($dat);
            } else {
                $pControl->[$ship->{id} + 1499] = rstChecksum($dat);
            }
        }
    }

    (pack("v", scalar(@dat)) . join('', @dat),
     pack("v", scalar(@dis)) . join('', @dis));
}

# Find a stock
# 0.4.14: VPA64BASEn.INI - launchers and torpedoes of type 11 on the own
# starbases.  [NOW] is what VPA64 changes, [OLD] the beginning of the turn.
sub unpWriteBase11 {
    my $race = shift;
    my $nl = "\r\n";
    print "Writing VPA64BASE$race.INI...\n";
    open(my $out, ">", "VPA64BASE$race.INI") or do { print "WARNING: cannot write VPA64BASE$race.INI: $!\n"; return; };
    binmode $out;
    print $out "; launchers and torpedoes of type 11 (Quantum) on the own starbases$nl";
    print $out "; planet=launchers,torpedoes   [NOW] as ordered, [OLD] at the beginning of the turn$nl";
    print $out "[NOW]$nl";
    print $out "$_=$g_base11{$_}[0],$g_base11{$_}[1]$nl" foreach sort { $a <=> $b } keys %g_base11;
    print $out "[OLD]$nl";
    print $out "$_=$g_base11{$_}[2],$g_base11{$_}[3]$nl" foreach sort { $a <=> $b } keys %g_base11;
    if (%g_hull48) {    # 0.4.40: hulls of the places 21..48 (0.4.41: 21..255) in store
        print $out "; planet=hulls of the places 21,22,... in store   [HULLNOW] as ordered, [HULLOLD] at the beginning of the turn$nl";
        print $out "[HULLNOW]$nl";
        print $out "$_=", join(',', @{$g_hull48{$_}[0]}), $nl foreach sort { $a <=> $b } keys %g_hull48;
        print $out "[HULLOLD]$nl";
        print $out "$_=", join(',', @{$g_hull48{$_}[1]}), $nl foreach sort { $a <=> $b } keys %g_hull48;
    }
    close $out;
}

# 0.4.14: maketurn - take tube11/torp11 of every base from VPA64BASEn.INI [NOW];
# without the file (or without a line for the base) the stock stays as it was.
sub mktLoadBase11 {
    my $race = shift;
    my $pBases = shift;
    my $parsedReply = shift;
    my %now;
    my %hnow;   # 0.4.40: planet => [hulls of the places 21..48] (0.4.41: 21..255)
    if (open(my $in, "<", "VPA64BASE$race.INI")) {
        my $sec = '';
        while (<$in>) {
            s/[\r\n]+$//;
            if (/^\[(\w+)\]/) { $sec = uc($1); next; }
            if ($sec eq 'NOW' && /^\s*(\d+)\s*=\s*(-?\d+)\s*,\s*(-?\d+)/) { $now{$1} = [$2, $3]; }
            if ($sec eq 'HULLNOW' && /^\s*(\d+)\s*=\s*([-\d,\s]*)$/) {
                $hnow{$1} = [map { $_ + 0 } grep { /^-?\d+$/ } split /\s*,\s*/, $2];
            }
        }
        close $in;
    }
    my $th = $parsedReply->{rst}{racehulls};
    my $nth = ref($th) eq 'ARRAY' ? scalar(@$th) : 0;
    $nth = $MAX_HULLSLOTS if $nth > $MAX_HULLSLOTS;
    foreach my $bb (@$pBases) {
        my $origBase = asearch($parsedReply->{rst}{starbases}, 'planetid', $bb->{id});
        next if !defined($origBase);
        if (exists $now{$bb->{id}}) {
            $bb->{tube11} = $now{$bb->{id}}[0];
            $bb->{torp11} = $now{$bb->{id}}[1];
        } else {
            $bb->{tube11} = unpFindStock($origBase->{id}, $parsedReply, 4, 11)->{amount};
            $bb->{torp11} = unpFindStock($origBase->{id}, $parsedReply, 5, 11)->{amount};
        }
        # 0.4.40: hull places 21..48 (0.4.41: 21..255) - as VPA64 ordered them, else as they were
        foreach my $slot (21 .. $nth) {
            my $v = exists $hnow{$bb->{id}} ? $hnow{$bb->{id}}[$slot - 21] : undef;
            $v = unpFindStock($origBase->{id}, $parsedReply, 1, $th->[$slot - 1])->{amount} if !defined($v);
            $bb->{"hull$slot"} = $v;
        }
    }
}

sub unpFindStock {
    my $baseId = shift;
    my $parsedReply = shift;
    my $stockType = shift;
    my $stockId = shift;
    my $pStocks = $parsedReply->{rst}{stock};
    foreach (@$pStocks) {
        if ($_->{starbaseid} == $baseId && $_->{stocktype} == $stockType && $_->{stockid} == $stockId) {
            return $_;
        }
    }
    return {"amount"=>0, "builtamount"=>0};
}

sub unpAddCost {
    my $pAdjust = shift;
    my $adjkey = shift;
    my $built = shift;
    my $item = shift;
    my $costKey = shift;
    $pAdjust->{$adjkey}{cashUsed} += $built * $item->{$costKey};
    $pAdjust->{$adjkey}{tritaniumUsed} += $built * $item->{tritanium};
    $pAdjust->{$adjkey}{duraniumUsed} += $built * $item->{duranium};
    $pAdjust->{$adjkey}{molybdenumUsed} += $built * $item->{molybdenum};
}

sub unpAdjustProduce {
    my $pOld = shift;
    my $pAdjust = shift;
    my $adjkey = shift;
    my $item = shift;
    if ($$pOld < 0) {
        # Remember that we built something but cannot store that flow
        $pAdjust->{$adjkey}{$item} -= $$pOld;
        $$pOld = 0;
    }
}

sub unpAdjustConsume {
    my $new = shift;
    my $pAdjust = shift;
    my $adjkey = shift;
    my $item = shift;
    if (exists($pAdjust->{$adjkey}{$item})) {
        my $old = $new - $pAdjust->{$adjkey}{$item};
        if ($old < 0) {
            $pAdjust->{$adjkey}{$item} = -$old;
            return 0;
        } else {
            $pAdjust->{$adjkey}{$item} = 0;
            return $old;
        }
    } else {
        return $new;
    }
}

sub unpAdjustUse {
    my $new = shift;
    my $pAdjust = shift;
    my $adjkey = shift;
    my $item = shift;
    if (exists($pAdjust->{$adjkey}{$item})) {
        $new += $pAdjust->{$adjkey}{$item};
        $pAdjust->{$adjkey}{$item} = 0;
    }
    return $new;
}

sub unpLogFailedFlows {
    my $pAdjust = shift;
    my @log;
    foreach my $xy (sort keys %$pAdjust) {
        my $item = "Location $xy:\n";
        my $did = 0;
        foreach (sort keys %{$pAdjust->{$xy}}) {
            if ($pAdjust->{$xy}{$_}) {
                $item .= "  $_ = $pAdjust->{$xy}{$_}\n";
                $did = 1;
            }
        }
        push @log, "$item\n" if $did;
    }

    if (@log) {
        printf "WARNING: %d flows not resolved, see c2flow.txt.\n\n%s\n", scalar(@log), @log;
        open LOG, "> c2flow.txt" or die "c2flow.txt: $!\n";
        print LOG @log;
        close LOG;
    } else {
        unlink "c2flow.txt";
    }
}

######################################################################
#
#  VPA
#
######################################################################

sub makeVPAfiles{
    my $parsedReply = shift;
    my $sizew = $parsedReply->{rst}{settings}{mapwidth};
    my $sizeh = $parsedReply->{rst}{settings}{mapheight};
    my $sphere = $parsedReply->{rst}{settings}{sphere};
    my $unlimitedfuel = $parsedReply->{rst}{settings}{unlimitedfuel};
    my $unlimitedammo = $parsedReply->{rst}{settings}{unlimitedammo};
    my $nosupplies = $parsedReply->{rst}{settings}{nosupplies};
    my $DirectTransferAmmo  = $parsedReply->{rst}{settings}{directtransferammo};
    my $DirectTransferMC  = $parsedReply->{rst}{settings}{directtransfermc};
    my $NuIonStorms = $parsedReply->{rst}{settings}{nuionstorms};
    if ($sizew == $sizeh) {						# only square maps supported
        print "Updating MAP.INI...\n";
        stateVPA('MAP', 'Size', $sizew + 20 );  # Need for correct work
    }
    #stateSet('sphere', $sphere);
    stateVPA('MAP', 'Wrap', $sphere ? "Yes" : "No"); # Wrap?
    #stateSet('unlimitedfuel', $unlimitedfuel);
    #stateSet('unlimitedammo', $unlimitedammo);
    #stateSet('nosupplies', $nosupplies);
    # VPA64 4.0a5: the file is called VPA64ADDON.INI; an existing VPAADDON.INI is taken over once
    if (!-e "VPA64ADDON.ini" && -e "VPAADDON.ini") {
        if (open(my $in, "<", "VPAADDON.ini") and open(my $out, ">", "VPA64ADDON.ini")) {
            binmode $in; binmode $out;
            print $out $_ while <$in>;
            close $in; close $out;
        }
    }
    print "Updating VPA64ADDON.INI...\n";
    stateVPA('VPA64ADDON', 'NU', "Yes");
    stateVPA('VPA64ADDON', 'NU-UnlimitedFuel', $unlimitedfuel ? "Yes" : "No");
    stateVPA('VPA64ADDON', 'NU-UnlimitedAmmo', $unlimitedammo ? "Yes" : "No");
    stateVPA('VPA64ADDON', 'NU-NoSupplies', $nosupplies ? "Yes" : "No");
    stateVPA('VPA64ADDON', 'NU-DirectTransferAmmo', $DirectTransferAmmo ? "Yes" : "No");
    stateVPA('VPA64ADDON', 'NU-DirectTransferMC', $DirectTransferMC ? "Yes" : "No");
    stateVPA('VPA64ADDON', 'NU-NuIonStorms', $NuIonStorms ? "Yes" : "No");
    makeVPA64NuFile($parsedReply);
    makeVPA64ChatFile($parsedReply);     # 0.4.25
}

# 0.4.10: is advantage $adv active for the player?  Same rule as the planets.nu
# client (Advantages.IsActive).
sub nuAdvActive {
    my ($parsedReply, $adv) = @_;
    my $player = $parsedReply->{rst}{player};
    my $set = $parsedReply->{rst}{settings};
    return 0 if !$player || !$player->{raceid};
    my $raceid = $player->{raceid};
    if (!$player->{activeadvantages} || (!$set->{campaignmode} && !$set->{presetadvantages})) {
        return ($raceid == 8 && $set->{starbasefightertransfer}) ? 1 : 0 if $adv == 57;
        return ($raceid == 4 && $set->{fascistdoublebeams}) ? 1 : 0      if $adv == 36;
        return ($raceid == 3 && $set->{superspyadvanced}) ? 1 : 0        if $adv == 62;
        return ($raceid == 3 && $set->{cloakandintercept}) ? 1 : 0       if $adv == 63;
        return ($raceid == 1 && $set->{quantumtorpedos}) ? 1 : 0         if $adv == 79;
        return ($raceid == 8 && $set->{galacticpower}) ? 1 : 0           if $adv == 77;
        return ($raceid == 9 && $set->{hardenedmines}) ? 1 : 0           if $adv == 70;
        my $race = asearch($parsedReply->{rst}{races}, 'id', $raceid);
        return 0 if !defined($race) || !defined($race->{baseadvantages});
        return scalar(grep { $_ eq $adv } split(/,/, $race->{baseadvantages})) ? 1 : 0;
    }
    return scalar(grep { $_ eq $adv } split(/,/, $player->{activeadvantages})) ? 1 : 0;
}

# 0.4.12: "2/21/2023 10:00:00 PM" -> seconds (as if UTC); undef if not a date
sub nuParseDate {
    my $d = shift;
    return undef unless defined($d) && $d =~ m|^\s*(\d+)/(\d+)/(\d+)\s+(\d+):(\d+):(\d+)\s*([AP]M)?\s*$|i;
    my ($mo, $da, $ye, $h, $mi, $se, $ap) = ($1, $2, $3, $4, $5, $6, $7);
    if (defined($ap)) {
        $h = 0 if $h == 12;
        $h += 12 if uc($ap) eq 'PM';
    }
    return undef if $ye < 1971 || $mo < 1 || $mo > 12 || $da < 1 || $da > 31;
    # days since 1970-01-01 (civil calendar), no modules needed
    my ($y, $m) = ($ye, $mo);
    if ($m <= 2) { $y--; $m += 12 }
    my $days = 365*$y + int($y/4) - int($y/100) + int($y/400) + int((153*($m-3)+2)/5) + $da - 719469;
    return (($days*24 + $h)*60 + $mi)*60 + $se;
}

# 0.4.25: VPA64CHAT.TXT - the messages between the players, for the diplomacy
# screen of VPA64.  One line each, fields separated by a tab:
#   id, turn, date, direction, race, text
# direction: I = to us, O = from us, P = public (to the whole sector);
# race = the other player (for P: the writer), 0 = the host / nobody.
# Sources: the activity feed (sent with every turn) and "mymessages".
sub makeVPA64ChatFile {
    my $parsedReply = shift;
    my $rst = $parsedReply->{rst};
    my $nl = "\r\n";
    my $me = $rst->{player};
    my (%raceOfAccount, %raceOfUser);
    foreach my $pl (@{$rst->{players} || []}) {
        next unless ref($pl) eq 'HASH' && $pl->{id};
        my $race = rstMapOwnerToRace($parsedReply, $pl->{id});
        $raceOfAccount{$pl->{accountid}} = $race if $pl->{accountid};
        $raceOfUser{lc($pl->{username})} = $race if defined $pl->{username} && $pl->{username} ne '';
    }
    my $clean = sub {
        my $x = shift; $x = "" unless defined $x;
        $x =~ s/<br\s*\/?>/ \/ /gi; $x =~ s/<[^>]*>//g;
        $x =~ s/&amp;/&/g; $x =~ s/&lt;/</g; $x =~ s/&gt;/>/g; $x =~ s/&quot;/"/g; $x =~ s/&#39;/'/g;
        # 0.4.36: the text is code page 437 already (jsonParse1)
        $x =~ s/[\r\n\t]+/ /g; $x =~ s/ +/ /g; $x =~ s/^ //; $x =~ s/ $//;
        $x;
    };
    my @lines;
    my $add; $add = sub {
        my $it = shift;
        return unless ref($it) eq 'HASH';
        my $t = $it->{activitytype} || 0;
        if (($it->{sourcetype} || 0) == 1) {                 # written by a player
            my $from = $raceOfAccount{$it->{sourceid}} || 0;
            my $mine = ($it->{sourceid} || 0) == ($me->{accountid} || -1);
            my ($dir, $race);
            if (($it->{scope} || 0) == 3) {                  # private
                if ($mine) {
                    $dir = 'O';
                    $race = $raceOfUser{lc($it->{targetname} || '')} || 0;
                } else {
                    $dir = 'I'; $race = $from;
                }
            } else {
                $dir = 'P'; $race = $from;
            }
            my $date = $it->{dateadded} || ''; $date =~ s/T/ /; $date =~ s/:\d\d(\.\d+)?$//;
            push @lines, join("\t", ($it->{id} || 0) + 0, ($it->{turn} || 0) + 0, $date, $dir, $race, $clean->($it->{message}));
        }
        $add->($_) foreach (@{$it->{_replies} || []});
    };
    my $act = $parsedReply->{activity};
    $act = $act->{activity} if ref($act) eq 'HASH';
    $act = [] unless ref($act) eq 'ARRAY';
    $add->($_) foreach (@$act);
    foreach my $m (@{$rst->{mymessages} || []}) {
        next unless ref($m) eq 'HASH';
        # 0.4.33: ownerid = the receiver, target = the writer; written by us
        # (target = us, the copy of the receiver) means "from us to ownerid"
        my $dir = 'I';
        my $race = rstMapOwnerToRace($parsedReply, $m->{target} || 0) || 0;
        if (($m->{target} || 0) == ($me->{id} || -1) && ($m->{ownerid} || 0) != ($me->{id} || -1)) {
            $dir = 'O';
            $race = rstMapOwnerToRace($parsedReply, $m->{ownerid} || 0) || 0;
        }
        push @lines, join("\t", 'm' . (($m->{id} || 0) + 0), ($m->{turn} || 0) + 0, '', $dir, $race,
                          $clean->(($m->{headline} || '') . ': ' . ($m->{body} || '')));
    }
    open(my $out, ">", "VPA64CHAT.TXT") or do { print "WARNING: cannot write VPA64CHAT.TXT: $!\n"; return; };
    binmode $out;
    my %seen;
    foreach (sort { (split /\t/, $a)[1] <=> (split /\t/, $b)[1] or $a cmp $b } @lines) {
        next if $seen{$_}++;
        print $out $_, $nl;
    }
    close $out;
}

# 0.4.35: the messages players write (planets.nu "activity") come only through
# the activity list, not with the result's messages - so far they were only in
# VPA64CHAT.TXT (Alt-D).  They go into the inbox mdata<race>.dat as well, so the
# message reader (F3) shows every message.  unpack: the messages of this turn
# and of the turn before (like VGAP, where a message written in turn N arrives
# with turn N+1); activity: new ones of the current turn.  Each one ends with
# "NU message #id", so none is added twice.
# 0.4.35: typographic quotes, dashes and the ellipsis (UTF-8) as plain
# characters - Latin-1 has none of them, so far they became '?'
sub nuTypo {
    my $x = shift;
    $x =~ s/\xE2\x80[\x98\x99\xB2]/'/g;
    $x =~ s/\xE2\x80[\x9C\x9D\x9E\xB3]/"/g;
    $x =~ s/\xE2\x80[\x90-\x95]/-/g;
    $x =~ s/\xE2\x80\xA6/.../g;
    $x =~ s/\xC2\xA0/ /g;
    $x;
}

sub nuInboxPlayer {
    my ($parsedReply, $race, $mode) = @_;
    my $rst = $parsedReply->{rst};
    return unless ref($rst) eq 'HASH' && $race;
    my $turn = ($rst->{settings}{turn} || 0) + 0;
    my $me = $rst->{player} || {};
    my (%who);
    foreach my $pl (@{$rst->{players} || []}) {
        next unless ref($pl) eq 'HASH' && $pl->{accountid};
        my $r = rstMapOwnerToRace($parsedReply, $pl->{id}) || 0;
        my $rn = rstSlotName($parsedReply, $r, 'shortname'); $rn =~ s/^\s+|\s+$//g;
        $who{$pl->{accountid}} = [$r, $rn, $pl->{username} || ''];
    }
    my @items;
    my $walk; $walk = sub {
        my $it = shift;
        return unless ref($it) eq 'HASH';
        push @items, $it if ($it->{sourcetype} || 0) == 1 && ($it->{sourceid} || 0) != ($me->{accountid} || -1);
        $walk->($_) foreach (@{$it->{_replies} || []});
    };
    my $act = $parsedReply->{activity};
    $act = $act->{activity} if ref($act) eq 'HASH';
    $act = [] unless ref($act) eq 'ARRAY';
    $walk->($_) foreach (@$act);
    my $minTurn = ($mode eq 'unpack') ? $turn - 1 : $turn;
    @items = grep { my $t = ($_->{turn} || 0) + 0; $t >= $minTurn && $t <= $turn } @items;
    return unless @items;
    # the inbox as it is
    my $fname = "mdata$race.dat";
    my @raw;
    if (open(my $in, "<", $fname)) {
        binmode $in; local $/; my $d = <$in>; close $in;
        my $n = length($d) >= 2 ? unpack('v', substr($d, 0, 2)) : 0;
        for (my $i = 0; $i < $n; ++$i) {
            my ($o, $l) = unpack('Vv', substr($d, 2 + 6 * $i, 6));
            push @raw, substr($d, $o - 1, $l) if $o >= 1 && $o - 1 + $l <= length($d);
        }
    }
    my %have;
    foreach my $m (@raw) {
        my $t = join('', map { chr((ord($_) - 13) & 255) } split(//, $m));
        $have{$1} = 1 while $t =~ /NU message #(\d+)/g;
    }
    my @new;
    foreach my $it (sort { ($a->{id} || 0) <=> ($b->{id} || 0) } @items) {
        my $id = ($it->{id} || 0) + 0;
        next if !$id || $have{$id}++;
        my ($fr, $frn, $fu) = @{$who{$it->{sourceid} || 0} || [0, '?', '']};
        my $date = $it->{dateadded} || ''; $date =~ s/T/ /; $date =~ s/:\d\d(\.\d+)?$//;
        my $body = $it->{message} || '';                  # 0.4.36: code page 437 already
        $body =~ s/<br\s*\/?>/\n/gi; $body =~ s/<[^>]*>//g;
        $body =~ s/&amp;/&/g; $body =~ s/&lt;/</g; $body =~ s/&gt;/>/g; $body =~ s/&quot;/"/g; $body =~ s/&#39;/'/g;
        # 0.4.36: other entities (&#252; &uuml; ...) as code page 437
        my %ent = (auml=>0xE4, ouml=>0xF6, uuml=>0xFC, Auml=>0xC4, Ouml=>0xD6, Uuml=>0xDC, szlig=>0xDF, nbsp=>0x20);
        $body =~ s/&(\w+);/exists $ent{$1} ? latin1ToCp437(chr($ent{$1})) : "&$1;"/ge;
        $body =~ s/&#(\d+);/my $c = $1; $c < 256 ? latin1ToCp437(chr($c)) : '?'/ge;
        # VPA64 shows at most 20 lines of 40 characters per message: a long
        # one is split into parts (1/n), (2/n) ... with the same heading
        my @body;
        foreach my $l (split(/\n/, $body)) {
            foreach my $w (split(/\n/, rstFormatMessage($l))) {
                $w =~ s/^\s+|\s+$//g;
                while (length($w) > 40) { push @body, substr($w, 0, 40); $w = substr($w, 40); }
                push @body, $w;
            }
        }
        shift @body while @body && $body[0] eq '';
        pop @body while @body && $body[-1] eq '';
        my $per = 12;                       # 20 lines - 6 heading - 2 for the mark
        my $parts = int((@body + $per - 1) / $per) || 1;
        for (my $p = 1; $p <= $parts; ++$p) {
            my $part = $parts > 1 ? " ($p/$parts)" : '';
            my @l = (sprintf("(-r%X000)<<< Subspace Message >>>", $fr > 0 && $fr < 16 ? $fr : 0), '',
                     "From: $frn" . ($fu ne '' ? " ($fu)" : ''),
                     "To  : " . ((($it->{scope} || 0) == 3) ? "you" : "all players"),
                     "Turn $it->{turn}" . ($date ne '' ? ", $date" : '') . $part, '',
                     @body[($p - 1) * $per .. ($p * $per > @body ? $#body : $p * $per - 1)],
                     '', "NU message #$id$part");
            push @new, rstEncryptMessage(join("\n", map { substr($_, 0, 40) } @l));
        }
    }
    return unless @new;
    unpWriteMessages($fname, @raw, @new);
    # VPA64 remembers the number of messages of the turn in VPA64MSG.DAT and
    # writes it back into the inbox when it starts; without that cache it
    # counts again (as at the first start of every turn)
    unlink "VPA64MSG.DAT", "vpa64msg.dat";
    print "Inbox: " . scalar(@new) . " player message(s) added to $fname\n";
}

# 0.4.25: messages written in VPA64 (VPA64CHAT.OUT: turn, race, text - tab
# separated) go to the server after the orders.  Sent lines move to
# VPA64CHAT.SNT, refused ones stay.
# 0.4.38: a line of VPA64CHAT.SNT starts with "D<date time>\t" (local time
# when it was sent) - VPA64 4.1.66 shows it with the own messages (Alt-D)
sub sntStamp {
    my @t = localtime();
    return sprintf("D%04d-%02d-%02d %02d:%02d\t", $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1]);
}

sub mktSendMessages {
    my $parsedReply = shift;
    open(my $in, "<", "VPA64CHAT.OUT") or return;
    my @todo = <$in>;
    close $in;
    my @keep;
    foreach my $line (@todo) {
        (my $l = $line) =~ s/[\r\n]+$//;
        my ($turn, $race, $text) = split /\t/, $l, 3;
        next unless defined $text && $text ne '';
        my $to;
        my $myid = $parsedReply->{rst}{player}{id} || 0;
        my $all = ($race == rstMapOwnerToRace($parsedReply, $myid));     # 0.4.33: own row of VPA64 = to all
        foreach my $pl (@{$parsedReply->{rst}{players} || []}) {
            next unless ref($pl) eq 'HASH' && $pl->{id};
            if ($all) {
                $to = (defined $to ? "$to," : '') . $pl->{id} if $pl->{id} != $myid;
            }
        }
        $to = rstMapRaceToOwner($parsedReply, $race) if !$all;              # 0.4.45
        if (!defined $to) { print "Message to race $race: no such player, not sent.\n"; push @keep, $line; next; }
        my $r = httpTry("POST /game/sendmessage HTTP/1.0\n",       # 0.4.43
                             httpBuildQuery(gameid => stateGet('gameid'),
                                            playerid => stateGet('playerid'),
                                            apikey => stateGet('apikey'),
                                            to => "$to,",
                                            body => cp437ToUtf8($text)));       # 0.4.36: VPA64 writes code page 437
        if (ref($r) eq 'HASH' && $r->{success}) {
            print "++ Message to player $to sent ++\n";
            if (open(my $snt, ">>", "VPA64CHAT.SNT")) { print $snt sntStamp(), $line; close $snt; }   # 0.4.38: with the time sent
        } else {
            print "++ Message to player $to failed ++ ", (ref($r) eq 'HASH' && defined $r->{error} ? $r->{error} : ''), "\n";
            push @keep, $line;
        }
    }
    if (@keep) {
        if (open(my $out, ">", "VPA64CHAT.OUT")) { print $out @keep; close $out; }
    } else {
        unlink "VPA64CHAT.OUT";
    }
}

# 0.4.33: the outbox of VPA64 / VGA Planets (MESSn.DAT: word count, then per
# message long offset (1-based), word length, word from, word to; text +13,
# line end chr(26)).  Each message goes to its player as an in-game message;
# sent ones also go to VPA64CHAT.SNT (the diplomacy screen), the outbox keeps
# only those that failed.  Messages to the host (12) are not sent.
# 0.4.34: the 40-character lines of a VGAP message as running text - a full line
# (the next word would not have fit) goes on with the next one, a short line or an
# empty one ends a paragraph
sub nuReflow {
    my $sep = shift;
    my ($out, $prev) = ('', undef);
    foreach my $l (@_) {
        if (!defined $prev) { $out = $l; }
        elsif ($l eq '') { $out .= $sep if $sep ne ' / '; }
        else {
            my ($w) = ($l =~ /^(\S+)/); $w = '' unless defined $w;
            if ($prev ne '' && length($prev) + 1 + length($w) > 40) { $out .= ' ' . $l; }
            else { $out .= $sep . $l; }
        }
        $prev = $l;
    }
    return $out;
}

sub mktSendOutbox {
    my $parsedReply = shift;
    my $myid = $parsedReply->{rst}{player}{id} || 0;
    my $race = rstMapOwnerToRace($parsedReply, $myid);
    my $fn = "mess$race.dat";
    open(my $in, "<", $fn) or return;
    binmode $in;
    my $data = ''; { local $/; $data = <$in>; }
    close $in;
    return if length($data) < 2;
    my $n = unpack('v', substr($data, 0, 2));
    return unless $n > 0;
    my $turn = $parsedReply->{rst}{settings}{turn} || 0;
    my @keep; my $sent = 0;
    for (my $i = 0; $i < $n; ++$i) {
        my $hp = 2 + $i * 10;
        last if $hp + 10 > length($data);
        my ($ofs, $len, $from, $to) = unpack('Vvvv', substr($data, $hp, 10));
        my $raw = substr($data, $ofs - 1, $len);
        my $text = join('', map { $_ == 26 ? "\n" : chr(($_ - 13) & 255) } unpack('C*', $raw));
        my @lines = split /\n/, $text;
        # the header the message writer puts on top
        while (@lines && ($lines[0] =~ /^\s*$/ || $lines[0] =~ /^\s*<</ ||
                          $lines[0] =~ /^\s*(FROM|TO)\s*:/i || $lines[0] =~ /^\s*\(-[a-z0-9]+\)/i)) {
            shift @lines;
        }
        s/\s+$// foreach @lines;
        pop @lines while @lines && $lines[-1] eq '';
        if (!@lines) { next; }
        if ($to < 1 || $to > 11) { print "Outbox message $i to the host: not sent.\n"; next; }
        my $pid;
        foreach my $pl (@{$parsedReply->{rst}{players} || []}) {
            next unless ref($pl) eq 'HASH' && $pl->{id};
            $pid = $pl->{id} if rstMapOwnerToRace($parsedReply, $pl->{id}) == $to;
        }
        if (!defined $pid) { print "Outbox message to race $to: no such player, kept.\n"; push @keep, [$raw, $from, $to]; next; }
        my $r = httpTry("POST /game/sendmessage HTTP/1.0\n",       # 0.4.43
                             httpBuildQuery(gameid => stateGet('gameid'),
                                            playerid => stateGet('playerid'),
                                            apikey => stateGet('apikey'),
                                            to => "$pid,",
                                            body => cp437ToUtf8(nuReflow("<br/>", @lines))));   # 0.4.36
        my $res = $r;
        if (ref($res) eq 'HASH' && $res->{success}) {
            print "++ Outbox message to player $pid sent ++\n";
            $sent++;
            if (open(my $snt, ">>", "VPA64CHAT.SNT")) {
                print $snt sntStamp(), $turn, "\t", $to, "\t", nuReflow(' / ', @lines), "\r\n";   # 0.4.38
                close $snt;
            }
        } else {
            print "++ Outbox message to player $pid failed ++ ",
                  (ref($res) eq 'HASH' && defined $res->{error} ? $res->{error} : ''), "\n";
            push @keep, [$raw, $from, $to];
        }
    }
    # the outbox keeps the ones that failed
    my $body = ''; my $head = pack('v', scalar(@keep));
    my $pos = 2 + 10 * @keep + 1;
    foreach my $k (@keep) {
        $head .= pack('Vvvv', $pos, length($k->[0]), $k->[1], $k->[2]);
        $body .= $k->[0]; $pos += length($k->[0]);
    }
    if (open(my $out, ">", $fn)) { binmode $out; print $out $head, $body; close $out; }
    print "Outbox: $sent message(s) sent", (@keep ? ", " . scalar(@keep) . " kept" : ""), ".\n" if $sent || @keep;
}

# 0.4.25: "activity --brief" for the VPA64 Suite: is there a new message?
sub doActivity {
    my $reply = httpCall("POST /account/ingameactivity HTTP/1.0\n",
                         httpBuildQuery(gameid => stateGet('gameid'),
                                        playerid => stateGet('playerid'),
                                        apikey => stateGet('apikey')), 1);
    my $r = httpResult($reply);                              # 0.4.43
    my $list = ref($r) eq 'HASH' ? ($r->{activity}) : undef;
    $list = $list->{activity} if ref($list) eq 'HASH';
    if (ref($list) ne 'ARRAY') { httpFail("did not get a valid result (no messages in the answer of the server)"); }
    my ($max, $n, $priv) = (0, 0, 0);
    # 0.4.33: one's own messages are not new ones - they do not count
    my $saved = (-s $opt_rst) ? eval { jsonParse(readFile($opt_rst)) } : undef;
    my $myacc = (ref($saved) eq 'HASH' && ref($saved->{rst}) eq 'HASH') ? ($saved->{rst}{player}{accountid} || -1) : -1;
    my $count; $count = sub {
        my $it = shift;
        return unless ref($it) eq 'HASH';
        if (($it->{sourcetype} || 0) == 1 && ($it->{sourceid} || 0) != $myacc) {
            $n++;
            $priv++ if ($it->{scope} || 0) == 3;
            $max = $it->{id} if ($it->{id} || 0) > $max;
        }
        $count->($_) foreach (@{$it->{_replies} || []});
    };
    $count->($_) foreach (@$list);
    # refresh VPA64CHAT.TXT from the saved result plus the fresh messages; the
    # game files and the orders in them stay untouched
    if (ref($saved) eq 'HASH' && ref($saved->{rst}) eq 'HASH') {
        $saved->{activity} = $list;
        makeVPA64ChatFile($saved);
        nuInboxPlayer($saved, rstMapOwnerToRace($saved, $saved->{rst}{player}{id}), 'activity');   # 0.4.35
    }
    print "activity.count=$n\n";
    print "activity.private=$priv\n";
    print "activity.maxid=$max\n";
}

# 0.4.10: VPA64NU.INI - everything VPA64 needs to know about a planets.nu game
# beyond the VGAP3 files: advantages, all game settings, hull numbers.
# Rewritten completely on every unpack.
sub makeVPA64NuFile {
    my $parsedReply = shift;
    my $rst = $parsedReply->{rst};
    my $set = $rst->{settings};
    my $nl = "\r\n";
    print "Writing VPA64NU.INI...\n";
    open(my $out, ">", "VPA64NU.INI") or do { print "WARNING: cannot write VPA64NU.INI: $!\n"; return; };
    binmode $out;
    print $out "; planets.nu game data for VPA64 - written by c2nu.pl $VERSION on every unpack, do not edit$nl";
    print $out "[GAME]$nl";
    print $out "Id = $rst->{game}{id}$nl";
    print $out "Turn = $set->{turn}$nl";
    print $out "Player = $rst->{player}{id}$nl";
    print $out "Race = $rst->{player}{raceid}$nl";
    print $out "NuIniFormat = 32$nl";        # 0.4.31: the VPA64 Suite writes the file again when this is missing or older; 0.4.39: 32
    my $race = asearch($rst->{races}, 'id', $rst->{player}{raceid});
    print $out "RaceHulls = ", (defined($race) && defined($race->{hulls}) ? $race->{hulls} : ""), $nl;
    {   # 0.4.40: buildable hulls (rst.racehulls) - how many, how many cut off at 48 (0.4.41: 255)
        my $n = ref($rst->{racehulls}) eq 'ARRAY' ? scalar(@{$rst->{racehulls}}) : 0;
        my (undef, $cut) = hullSlotIds($rst->{racehulls});
        print $out "HullSlots = ", $n - $cut, $nl;
        print $out "HullsCut = $cut$nl";
    }
    print $out "Artifacts = ", (ref($rst->{artifacts}) eq 'ARRAY' ? scalar(@{$rst->{artifacts}}) : 0), $nl;
    print $out "Wormholes = ", (ref($rst->{wormholes}) eq 'ARRAY' ? scalar(@{$rst->{wormholes}}) : 0), $nl;
    # 0.4.22: 1 diplomatic planets, 2 total planets, 3 military score, 4 fixed turn,
    # 5 all planets, 6 no winner, 7 last players standing, 8 victory score
    print $out "WinCondition = ", ($rst->{game}{wincondition} || 0) + 0, $nl;
    print $out "MyPP = ", ($rst->{player}{prioritypoints} || 0) + 0, $nl;      # 0.4.25: own priority points
    # 0.4.39: the game is over - VPA64 shows the final standings
    print $out "Status = ", ($rst->{game}{status} || 0) + 0, $nl;           # 3 = finished
    print $out "StatusName = ", ($rst->{game}{statusname} // ''), $nl;
    if (defined($rst->{game}{winners}) && $rst->{game}{winners} ne '') {
        my @w = map { rstMapOwnerToRace($parsedReply, $_) } grep { /^\d+$/ } split /\s*,\s*/, $rst->{game}{winners};
        print $out "Winners = ", join(',', @w), $nl;                         # as races, like every owner VPA64 sees
    }
    # 0.4.33: the game list of the server and the turn delivered disagree
    print $out "ServerTurn = ", ($rst->{game}{turn} || 0) + 0, $nl;
    if (($rst->{game}{turn} || 0) && ($set->{turn} || 0) && $rst->{game}{turn} != $set->{turn}) {
        print "WARNING: planets.nu delivered turn $set->{turn}, but lists the game at turn $rst->{game}{turn}.\n";
        print "         The turn may be incomplete (e.g. own ships missing) - load it again later.\n";
    }
    # 0.4.12: next host run.  planets.nu sends 'nexthost' and 'lastloadeddate'
    # (= the server's clock at the moment of this download) in server time.
    # Their difference is the time left; added to this computer's clock it
    # gives the next host run independent of time zones (NextHostUnix, seconds
    # since 1970 UTC; 0 = no fixed time, e.g. "turns when you are ready").
    {
        my $g = $rst->{game};
        my $clean = sub { my $x = shift; $x = "" unless defined $x; $x =~ s/[\r\n]/ /g; $x };
        my $nhu = 0;
        my $t1 = nuParseDate($g->{nexthost});
        my $t0 = nuParseDate($g->{lastloadeddate});
        if (defined($t1) && defined($t0) && $t1 > 946684800 && $t1 < 7226582400) {
            $nhu = time() + ($t1 - $t0);
        }
        print $out "HostDays = ", $clean->($g->{hostdays}), $nl;
        print $out "HostTime = ", $clean->($g->{hosttime}), $nl;
        print $out "NextHost = ", $clean->($g->{nexthost}), $nl;
        print $out "LastHost = ", $clean->($g->{lasthostdate}), $nl;
        print $out "TimeToHost = ", $clean->($g->{timetohost}), $nl;
        print $out "TimeToHostShort = ", $clean->($g->{timetohostshort}), $nl;
        print $out "NextHostUnix = $nhu$nl";
    }

    # 0.4.25: the score board of this turn
    print $out "${nl}; race = planets, starbases, war ships, freighters, military score, its change, priority points, their change,$nl";
    print $out ";        score (inventory), its change, technological accumulator, widest reach, greatest warrior, happy beings, victory score$nl";
    print $out "[SCORES]$nl";
    if (ref($rst->{scores}) eq 'ARRAY') {
        foreach my $sc (sort { $a->{ownerid} <=> $b->{ownerid} } @{$rst->{scores}}) {
            next unless $sc->{ownerid};
            print $out rstMapOwnerToRace($parsedReply, $sc->{ownerid}), " = ",
                join(",", map { ($sc->{$_} || 0) + 0 } qw(planets starbases capitalships freighters militaryscore militarychange prioritypoints prioritypointchange
                                                           inventoryscore inventorychange technologicalaccumulator widestreach greatestwarrior happybeings victoryscore)), $nl;
        }
    }

    # 0.4.26: who holds which victory bonus: 1 technological accumulator,
    # 2 biggest stockpile (priority points), 3 widest reach, 4 greatest warrior,
    # 5 happy beings; 0 = victory points for each bonus
    print $out "${nl}; bonus = race that holds it ; 0 = victory points for each bonus$nl";
    print $out "[BONUSES]$nl";
    print $out "0 = ", int($set->{victoryscorepointsperbonus} || 0), $nl;
    if (ref($rst->{scores}) eq 'ARRAY') {
        foreach my $sc (@{$rst->{scores}}) {
            next unless $sc->{ownerid} && defined $sc->{victorybonuses};
            foreach my $b (split /,/, $sc->{victorybonuses}) {
                print $out int($b), " = ", rstMapOwnerToRace($parsedReply, $sc->{ownerid}), $nl if $b =~ /^\d+$/ && $b >= 1 && $b <= 5;
            }
        }
    }

    # 0.4.26: the advantages each race can have, and what they are
    print $out "${nl}; race = numbers of the advantages this race can have$nl";
    print $out "[RACEADV]$nl";
    foreach my $ra (@{$rst->{races} || []}) {
        next unless ref($ra) eq 'HASH' && $ra->{id} && defined $ra->{advantages} && $ra->{advantages} ne '';
        print $out "$ra->{id} = $ra->{advantages}$nl";
    }
    print $out "${nl}; number = points|B (part of the race) or -|description$nl";
    print $out "[ADVINFO]$nl";
    foreach my $ad (sort { $a->{id} <=> $b->{id} } @{$rst->{advantages} || []}) {
        next unless ref($ad) eq 'HASH' && $ad->{id};
        my $d = defined($ad->{description}) ? $ad->{description} : "";
        $d = utf8ToLatin1($d); $d =~ s/<[^>]*>//g; $d =~ s/[\r\n\t;|]+/ /g; $d =~ s/ +/ /g; $d =~ s/ $//;
        print $out "$ad->{id} = ", int($ad->{value} || 0), "|", ($ad->{isbase} ? "B" : "-"), "|$d$nl";
    }

    # 0.4.26: the goal ("badge") the player can reach next: the first one not
    # yet earned whose turn has not passed
    print $out "${nl}[GOAL]$nl";
    my $goal;
    foreach my $b (@{$rst->{activebadges} || []}) {
        next unless ref($b) eq 'HASH';
        next if $b->{completed} || ($b->{badgetype} || 0) != 1 || ($b->{endturn} || 0) < $set->{turn};
        $goal = $b if !defined($goal) || $b->{endturn} < $goal->{endturn}
                      || ($b->{endturn} == $goal->{endturn} && $b->{badgelevel} < $goal->{badgelevel});
    }
    if (defined $goal) {
        (my $gn = utf8ToLatin1($goal->{name} || "")) =~ s/[\r\n;]/ /g;
        print $out "Name = $gn$nl";
        print $out ucfirst($_ eq 'badgelevel' ? 'level' : $_), " = ", int($goal->{$_} || 0), $nl
            foreach (qw(badgelevel endturn achievement planets ships starbases military battleswon));
    }

    # 0.4.22: diplomacy, as planets.nu sends it.  Levels: -1 block communications,
    # 0 none, 1 ambassador, 2 safe passage, 3 share intel, 4 full alliance.
    # 0.4.45: a race that plays more than once
    if (%{rstSlots($parsedReply)}) {
        my $pNth = $parsedReply->{_slotRace};
        my @dup = grep { $pNth->{$_}[0] != $_ } sort { $a <=> $b } keys %$pNth;
        if (@dup) {
            print $out "${nl}; number of the player in VPA64 = his race ; player id at planets.nu (only numbers that differ from the race)$nl";
            print $out "[SLOTS]$nl";
            foreach my $k (@dup) {
                my $id = rstMapRaceToOwner($parsedReply, $k);
                print $out "$k = $pNth->{$k}[0] ; player $id$nl";
                (my $n1 = rstSlotName($parsedReply, $k, 'shortname')) =~ s/^\s+|\s+$//g;
                print "Race $pNth->{$k}[0] plays more than once: player $id is number $k in VPA64 ($n1).\n";
            }
        }
        my $lost = $parsedReply->{_slotLost};
        print "WARNING: VPA64 has room for 11 players, ", scalar(@$lost), " more (id ", join(', ', @$lost), ") cannot be told apart.\n" if @$lost;
    }

    print $out "${nl}; race = player id, level we offer, level they offer, conflict level, relation id ; user name$nl";
    print $out "; levels: -1 block communications, 0 none, 1 ambassador, 2 safe passage, 3 share intel, 4 full alliance$nl";
    print $out "[RELATIONS]$nl";
    if (ref($rst->{relations}) eq 'ARRAY') {
        foreach my $r (sort { $a->{playertoid} <=> $b->{playertoid} } @{$rst->{relations}}) {
            next if $r->{playertoid} == $rst->{player}{id};
            my $pl = asearch($rst->{players}, 'id', $r->{playertoid});
            next unless defined $pl;
            my $name = defined($pl->{username}) ? $pl->{username} : "";
            $name =~ s/[\r\n;]/ /g;
            print $out rstMapOwnerToRace($parsedReply, $r->{playertoid}), " = $r->{playertoid},",
                ($r->{relationto} || 0) + 0, ",", ($r->{relationfrom} || 0) + 0, ",", ($r->{conflictlevel} || 0) + 0, ",", ($r->{id} || 0) + 0, " ; $name$nl";
        }
    }

    print $out "${nl}; number = Yes (active for you) / No ; name$nl";
    print $out "[ADVANTAGES]$nl";
    if (ref($rst->{advantages}) eq 'ARRAY') {
        foreach my $a (sort { $a->{id} <=> $b->{id} } @{$rst->{advantages}}) {
            my $name = defined($a->{name}) ? $a->{name} : "";
            $name =~ s/[\r\n;]/ /g;
            print $out "$a->{id} = ", (nuAdvActive($parsedReply, $a->{id}) ? "Yes" : "No"), " ; $name$nl";
        }
    }

    print $out "${nl}; all game settings as planets.nu sends them (1 = yes, 0 = no)$nl";
    print $out "[SETTINGS]$nl";
    foreach my $k (sort keys %$set) {
        my $v = $set->{$k};
        next if ref($v);
        next if $k =~ /password/i;
        $v = "" if !defined($v);
        $v =~ s/[\r\n]/ /g;
        print $out "$k = $v$nl";
    }

    print $out "${nl}; hull number in VPA64 (place in HULLSPEC.DAT) = hull number at planets.nu$nl";
    print $out "[HULLS]$nl";
    if (ref($rst->{hulls}) eq 'ARRAY') {
        my %line;
        foreach my $h (@{$rst->{hulls}}) {
            my $slot = $h->{id} <= 105 ? $h->{id} : stateGet($h->{id});
            next if !defined($slot) || $slot eq '';
            $line{$slot} = $h->{id};
        }
        print $out "$_ = $line{$_}$nl" foreach sort { $a <=> $b } keys %line;

        # 0.4.13: hull abilities that change combat (taken from the 'special' text)
        #   G gravitonic   E elusive   S squadron   P planet immunity   I interdictor (0.4.28)
        print $out "${nl}; hull number in VPA64 = abilities: G gravitonic, E elusive, S squadron, P planet immunity, I interdictor$nl";
        print $out "[HULLFLAGS]$nl";
        my %flag;
        foreach my $h (@{$rst->{hulls}}) {
            my $slot = $h->{id} <= 105 ? $h->{id} : stateGet($h->{id});
            next if !defined($slot) || $slot eq '';
            my $sp = defined($h->{special}) ? $h->{special} : '';
            my $f = '';
            $f .= 'G' if $sp =~ /\bGravitonic\b/i;
            $f .= 'E' if $sp =~ /\bElusive\b/i;
            $f .= 'S' if $sp =~ /\bSquadron\b/i;
            $f .= 'P' if $sp =~ /\bPlanet Immunity\b/i;
            $f .= 'I' if $sp =~ /\bInterdict/i;        # 0.4.28: Aggregator Class Interdictor
            $flag{$slot} = $f if $f ne '';
        }
        print $out "$_ = $flag{$_}$nl" foreach sort { $a <=> $b } keys %flag;

        # 0.4.29: the names of the abilities as a short note (VPA64 4.1.30 shows it
        # under the hull in blue): the part of 'special' before " - "
        print $out "${nl}; hull number in VPA64 = names of the special abilities$nl";
        print $out "[HULLSPECIAL]$nl";
        my %spec;
        foreach my $h (@{$rst->{hulls}}) {
            my $slot = $h->{id} <= 105 ? $h->{id} : stateGet($h->{id});
            next if !defined($slot) || $slot eq '';
            my $sp = defined($h->{special}) ? $h->{special} : '';
            $sp =~ s/[\r\n;=]/ /g;
            $sp =~ s/[^\x20-\x7e]//g;
            $sp =~ s/^\s+|\s+$//g;
            next if $sp eq '' && !$h->{cancloak};
            my $t = ($sp =~ /^(.{1,60}?)\s+-\s/) ? $1 : $sp;
            # 0.4.31: cloaking is no 'special' text at planets.nu but a flag
            if ($h->{cancloak} && $t !~ /\bCloak\b/) {
                $t = $t eq '' ? 'Cloak' : "Cloak, $t";
            }
            $t = substr($t, 0, 40);
            $spec{$slot} = $t;
        }
        print $out "$_ = $spec{$_}$nl" foreach sort { $a <=> $b } keys %spec;

        # 0.4.37: planets.nu's whole text of the abilities of each hull (VPA64 4.1.52
        # shows it with the white letter of an ability in the build screen)
        print $out "${nl}; hull number in VPA64 = planets.nu's text of the special abilities$nl";
        print $out "[HULLSPECIALTEXT]$nl";
        my %stxt;
        foreach my $h (@{$rst->{hulls}}) {
            my $slot = $h->{id} <= 105 ? $h->{id} : stateGet($h->{id});
            next if !defined($slot) || $slot eq '';
            my $sp = defined($h->{special}) ? $h->{special} : '';
            $sp =~ s/[\r\n;=]/ /g;
            $sp =~ s/[^\x20-\x7e]//g;
            $sp =~ s/\s+/ /g;
            $sp =~ s/^\s+|\s+$//g;
            next if $sp eq '';
            $stxt{$slot} = substr($sp, 0, 250);
        }
        print $out "$_ = $stxt{$_}$nl" foreach sort { $a <=> $b } keys %stxt;

        # 0.4.40: the hulls the own race can build now (rst.racehulls, as in
        # truehull.dat, but up to 48; 0.4.41: 255) as places in HULLSPEC.DAT; the place in this
        # list is the hull slot of BDATA (build order) and maketurn
        print $out "${nl}; race = hulls the race can build now, slot 1..$MAX_HULLSLOTS (places in HULLSPEC.DAT)$nl";   # 0.4.41: was 1..48
        print $out "[TRUEHULL]$nl";
        {
            my ($pPl, $cut) = hullSlotPlaces($rst->{racehulls});
            print $out "$rst->{player}{raceid} = ", join(',', @$pPl), $nl if @$pPl;
        }

        # 0.4.30: the hulls of each race as places in HULLSPEC.DAT - VPA64 shows them with
        # Alt-B (only to look at) and, since 4.1.78, in the combat simulator (F5).
        # 0.4.42: only the hulls that can be built in this game (was: 'hulls' of the race,
        # all hulls it may have in any game); where that is not known still 'hulls'
        print $out "${nl}; race = hulls the race can build in this game (places in HULLSPEC.DAT)$nl";
        print $out "[RACEHULLS]$nl";
        if (ref($rst->{races}) eq 'ARRAY') {
            foreach my $r (sort { $a->{id} <=> $b->{id} } @{$rst->{races}}) {
                next if !$r->{id} || $r->{id} > 12;
                my @ids = raceGameHulls($rst, $r);
                @ids = split(/\s*,\s*/, $r->{hulls}) if !@ids && defined($r->{hulls});
                next if !@ids;
                my (@l, %seen);
                foreach my $id (@ids) {
                    next if $id !~ /^\d+$/;
                    my $slot = $id <= 105 ? $id : stateGet($id);
                    next if !defined($slot) || $slot eq '' || $seen{$slot}++;
                    push @l, $slot;
                }
                print $out "$r->{id} = ", join(',', @l), $nl if @l;
            }
        }
    }

    # 0.4.30: the user names of the players
    print $out "${nl}; player = user name$nl";
    print $out "[PLAYERS]$nl";
    if (ref($rst->{players}) eq 'ARRAY') {
        foreach my $p (sort { $a->{id} <=> $b->{id} } @{$rst->{players}}) {
            my $n = defined($p->{username}) ? $p->{username} : '';
            $n =~ s/[\r\n;=]/ /g;
            $n =~ s/[^\x20-\x7e]/?/g;
            print $out plKey($parsedReply, $p->{id}), " = ", substr($n, 0, 20), $nl;     # 0.4.45: was the player id
        }
    }

    # 0.4.15: stellar cartography for the map of VPA64 4.1.1
    my $clean = sub { my $t = defined($_[0]) ? $_[0] : ''; $t =~ s/[\r\n,;=]/ /g; $t =~ s/[^\x20-\x7e]/?/g; return substr($t, 0, 20); };
    my $num = sub { my $v = $_[0]; return (defined($v) && $v =~ /^-?\d+(\.\d+)?$/) ? int($v) : 0; };
    print $out "${nl}; star clusters: id = x,y,radius of the core,mass,temperature,name   (radiation reaches to sqrt(mass))$nl";
    print $out "[STARS]$nl";
    if (ref($rst->{stars}) eq 'ARRAY') {
        print $out "$_->{id} = ", join(",", map { $num->($_) } @$_{qw(x y radius mass temp)}), ",", $clean->($_->{name}), $nl
            foreach sort { $a->{id} <=> $b->{id} } @{$rst->{stars}};
    }
    print $out "${nl}; nebula circles: id = x,y,radius,intensity,gas,name$nl";
    print $out "[NEBULAS]$nl";
    if (ref($rst->{nebulas}) eq 'ARRAY') {
        print $out "$_->{id} = ", join(",", map { $num->($_) } @$_{qw(x y radius intensity gas)}), ",", $clean->($_->{name}), $nl
            foreach sort { $a->{id} <=> $b->{id} } @{$rst->{nebulas}};
    }
    print $out "${nl}; black holes: id = x,y,radius of the core,width of one of the 9 bands,name$nl";
    print $out "[BLACKHOLES]$nl";
    if (ref($rst->{blackholes}) eq 'ARRAY') {
        print $out "$_->{id} = ", join(",", map { $num->($_) } @$_{qw(x y coreradius bandradius)}), ",", $clean->($_->{name}), $nl
            foreach sort { $a->{id} <=> $b->{id} } @{$rst->{blackholes}};
    }
    print $out "${nl}; planetoids in debris disks: planet = value of 'debrisdisk' (above 1: radius of the disk around this planetoid)$nl";
    print $out "[DEBRIS]$nl";
    if (ref($rst->{planets}) eq 'ARRAY') {
        print $out "$_->{id} = ", $num->($_->{debrisdisk}), $nl
            foreach sort { $a->{id} <=> $b->{id} } grep { $_->{debrisdisk} && $_->{debrisdisk} > 0 } @{$rst->{planets}};
    }

    # 0.4.17: wormholes and the kind of each starbase for VPA64 4.1.14
    print $out "${nl}; wormholes: id = x,y,target x,target y,stability,turn of the last scan,name   (target 0,0 = other end not known)$nl";
    print $out "[WORMHOLES]$nl";
    if (ref($rst->{wormholes}) eq 'ARRAY') {
        print $out "$_->{id} = ", join(",", map { $num->($_) } @$_{qw(x y targetx targety stability turn)}), ",", $clean->($_->{name}), $nl
            foreach sort { $a->{id} <=> $b->{id} } grep { ref($_) eq 'HASH' && defined($_->{id}) } @{$rst->{wormholes}};
    }
    # 0.4.19: what planets.nu gives with every recorded fight, for the replay in VPA64 4.1.15
    print $out "${nl}; recorded fights, in the order of VCRx.DAT: number = left, then right:$nl";
    print $out ";   beam kill bonus, beam charge rate, torpedo charge rate, torpedo miss percent, crew defense percent$nl";
    print $out "[VCRS]$nl";
    if (ref($rst->{vcrs}) eq 'ARRAY') {
        my $n = 0;
        foreach my $vcr (@{$rst->{vcrs}}) {
            $n++;
            next unless ref($vcr) eq 'HASH';
            my @v;
            foreach my $side (qw(left right)) {
                my $o = ref($vcr->{$side}) eq 'HASH' ? $vcr->{$side} : {};
                push @v, defined($o->{beamkillbonus}) ? $num->($o->{beamkillbonus}) : (($o->{raceid} || 0) == 5 ? 3 : 1);
                push @v, $num->($o->{beamchargerate}) || 1;
                push @v, $num->($o->{torpchargerate}) || 1;
                push @v, defined($o->{torpmisspercent}) && $o->{torpmisspercent} ne '' ? $num->($o->{torpmisspercent}) : 35;
                push @v, $num->($o->{crewdefensepercent});
            }
            print $out "$n = ", join(",", @v), $nl;
        }
    }

    print $out "${nl}; starbases: planet = kind (0 normal, 1 radiation shielded, 2 mining station, 3 command center)$nl";
    print $out "[BASETYPES]$nl";
    if (ref($rst->{starbases}) eq 'ARRAY') {
        print $out "$_->{planetid} = ", $num->($_->{starbasetype}), $nl
            foreach sort { $a->{planetid} <=> $b->{planetid} } grep { ref($_) eq 'HASH' && $_->{planetid} } @{$rst->{starbases}};
    }

    # 0.4.13: combat range of the torpedo types (300 unless planets.nu says otherwise)
    if (ref($rst->{torpedos}) eq 'ARRAY') {
        print $out "${nl}; torpedo type = combat range$nl";
        print $out "[TORPS]$nl";
        foreach my $t (sort { $a->{id} <=> $b->{id} } @{$rst->{torpedos}}) {
            next if $t->{id} < 1 || $t->{id} > 11;
            my $r = $t->{combatrange};
            $r = 300 if !defined($r) || $r !~ /^\d+$/ || $r == 0;
            print $out "$t->{id} = $r$nl";
        }
    }
    close $out;
}

### Open VPA-Inifile
sub stateVPA {
    my $file = shift;
    my $key = shift;
    my $val = shift;
    my $found = 0;
    my $host = 0;

    # Copy existing file, updating it
    open(OUT, "> $file.new") or die "ERROR: cannot create new state file $file.c2u: $!\n";
    if (open(STATE, "< $file.ini")) {
        while (<STATE>) {
            s/[\r\n]*$//;
            if (/^ *#/ || /^ *$/) {						# Kommentar oder Leerzeile
                print OUT "$_\n";
            } elsif (/^(.*?)\s+=\s+(.*)/ && ($key eq $1)) {
                print OUT "$key = ", stateQuote($val), "\n";
                $found = 1;
            } else {
                print OUT "$_\n";
            }
            if ("$_" eq "[HOST]") { $host = 1; }
        }
        close STATE;
    }

    # Print missing keys
    if (!$host && ($file eq "VPA64ADDON")) {
        print OUT "[HOST]\n";
    }
    if (!$found) {
        print OUT "$key = ", stateQuote($val), "\n";
    }
    close OUT;

    # Rename files
    unlink "$file.bak";
    rename "$file.ini", "$file.bak";
    rename "$file.new", "$file.ini" or print "WARNING: cannot rename new state file: $!\n";
}


######################################################################
#
#  Run Host
#
######################################################################

sub doRunHost {
    # Initialized?
    if (stateGet('gameid') eq '') {
        die "ERROR: please download a game first to initialize the directory.\n";
    }

    # Mark turn done
    print "Marking turn done...\n";
    my $reply = httpCall("POST /game/turnready HTTP/1.0\n",
                         httpBuildQuery(gameid => stateGet('gameid'),
                                        playerid => stateGet('playerid'),
                                        ready => "true",
                                        apikey => stateGet('apikey')));
    rhCheckFailure(httpParse($reply));

    # Run host
    print "Running host...\n";
    local $READ_LIMIT = 180;       # the server answers when the host run is over
    $reply = httpCall("POST /game/runhost HTTP/1.0\n",
                      httpBuildQuery(gameid => stateGet('gameid'),
                                     apikey => stateGet('apikey')));
    rhCheckFailure(httpParse($reply));
    print "++ Success ++\n";
}

# 0.4.27: mark the turn done without starting the host
sub doTurnReady {
    if (stateGet('gameid') eq '') {
        die "ERROR: please download a game first to initialize the directory.\n";
    }
    print "Marking turn done...\n";
    my $reply = httpCall("POST /game/turnready HTTP/1.0\n",
                         httpBuildQuery(gameid => stateGet('gameid'),
                                        playerid => stateGet('playerid'),
                                        ready => "true",
                                        apikey => stateGet('apikey')));
    rhCheckFailure(httpParse($reply));
    print "++ Success ++\n";
}

sub rhCheckFailure {
    my $reply = shift;
    if (!(exists($reply->{success}) && $reply->{success})) {
        print "++ Failure ++\n";
        print "Server answer:\n";
        foreach (sort keys %$reply) {
            printf "%-20s %s\n", $_, defined($reply->{$_}) ? $reply->{$_} : '';
        }
        httpFail(httpErrorText($reply));                     # 0.4.43
    }
}

######################################################################
#
#  Serving
#
######################################################################

sub doServe {
    # Parse args
    my $port = 8080;
    my @rsts;
    foreach (@ARGV) {
        if (/^--?port=(\d+)$/) {
            $port = $1;
        } elsif (/^--?help$/) {
            print "Usage:\n";
            print "  $0 serve [--port=PORT] RST...\n\n";
            print "Serves the given result files on a simple web server.\n";
            exit 0;
        } elsif (/^-/) {
            die "serve: unknown option '$_'\n";
        } else {
            push @rsts, $_;
        }
    }

    # Check
    if (!@rsts) {
        die "serve: need some result files\n";
    }

    # Load
    my %rsts;
    my $account = {};
    foreach (@rsts) {
        my $data = readFile($_);
        print "Parsing $_...\n";

        # Remove manually added headers: comments, whitespace, variable declaration
        while ($data =~ s/\A\s*\/\/[^\n]*\n//sg
               || $data =~ s/\A\s*\n//sg
               || $data =~ s/\Avar\s+\S+\s*=\s*//sg)
        { }

        # Some of my test RSTs have "success":"true" instead of "success":true which confuses c2ng
        $data =~ s/"true"/true/g;

        my $rst = jsonParse($data);
        my $id = $rst->{rst}{game}{id};
        my $turn = $rst->{rst}{game}{turn};
        if ($id && $turn) {
            if (exists $rsts{$id}{$turn}) {
                die "$_: duplicate result file; cannot serve these files in one go\n";
            }
            $rsts{$id}{$turn} = $rst;
            print "\tGame $id: $rst->{rst}{game}{name}, turn $rst->{rst}{game}{turn}\n";
        } elsif ($rst->{account}) {
            $account = $rst;
        } else {
            die "$_: not a result or account file\n";
        }
    }

    # Serve
    my $socket = IO::Socket::INET->new(Proto => 'tcp', LocalPort => $port, Listen => 10, Reuse => 1) or die;
    print "Serving...\n";
    while (my $client = $socket->accept()) {
        $client->autoflush(1);
        while (1) {
            # Read request
            my ($method, $url);
            my $line = <$client>;
            if (defined($line) && $line =~ /^(\S+)\s*(\S+)/) {
                $method = uc($1);
                $url = $2;
            } else {
                # Unexpected connection close or syntax error
                last;
            }

            # Parse url
            my %params;
            if ($url =~ s/\?(.*)//) {
                foreach (split /&/, $1) {
                    if (/^(.*?)=(.*)/) {
                        $params{$1} = $2;
                    }
                }
            }
            print "$method $url\n";

            # Read headers
            my %headers = (connection=>'');
            while (defined($line = <$client>)) {
                $line =~ s/[\r\n]+//;
                last if $line eq '';
                if ($line =~ /^(.*?):\s*(.*)/) {
                    $headers{lc($1)} = $2;
                }
            }

            # POST content?
            if ($headers{'content-length'}) {
                my $tmp;
                read $client, $tmp, $headers{'content-length'};
                foreach (split /&/, $tmp) {
                    if (/^(.*?)=(.*)/) {
                        $params{$1} = $2;
                    }
                }
            }

            # Handle request
            my $response = srvHandleRequest(\%rsts, $account, $url, \%params);
            if (defined($response)) {
                print $client $response;
            } else {
                print $client "HTTP/1.0 404 Not found\r\n";
                print $client "Content-Type: text/plain\r\n\r\n";
                print $client "Not found: $url\r\n";
                last;
            }

            # Enable the 'if' to activate persistent connections (disabled by default because we're single-threaded).
            last #if lc($headers{'connection'}) eq 'close';
        }
        $client->close();
    }
    exit 0;
}

sub srvHandleRequest {
    # Handle a single request. Returns the whole request message (or undef).
    my ($rsts, $account, $url, $param) = @_;
    if ($url eq '/') {
        return srvWrapText("\"c2nu server\"");
    } elsif ($url eq '/account/login') {
        return srvWrapText('{"success":true,"apikey":"1234"}');
    } elsif ($url eq '/account/load') {
        return srvWrapText(jsonFormat($account));
    } elsif ($url eq '/account/mygames') {
        my @list;
        foreach (sort keys %$rsts) {
            my $k = getNewest($rsts->{$_});
            push @list, {game => $k->{rst}{game},
                         player => $k->{rst}{player}};
        }
        return srvWrapText(jsonFormat({games=>\@list}));
    } elsif ($url eq '/game/loadturn' && exists $rsts->{$param->{gameid}}) {
        my $k = $rsts->{$param->{gameid}};
        if (exists $param->{turn}) {
            if (exists $k->{$param->{turn}}) {
                return srvWrapText(jsonFormat($k->{$param->{turn}}));
            } else {
                return undef;
            }
        } else {
            return srvWrapText(jsonFormat(getNewest($k)));
        }
    } else {
        return undef;
    }
}

sub srvWrapText {
    # Wrap text in HTTP response
    my $text = shift;
    return sprintf("HTTP/1.0 200 OK\r\n".
                   "Content-Type: application/json\r\n".
                   "Connection: close\r\n".
                   "Content-Length: %d\r\n\r\n".
                   "%s",
                   length($text), $text);
}


######################################################################
#
#  Dumping
#
######################################################################

sub doDump {
    # Read state
    my $body = readFile($opt_rst);
    jsonDump(\*STDOUT, jsonParse($body), "");
}

######################################################################
#
#  UTIL.DAT creation
#
######################################################################

sub utilWrite {
    my $type = shift;
    my $data = shift;
    print UTIL pack("vv", $type, length($data)), $data;
}

#--- Type 51 (Player Score) [PHost 3.4d / 4.0+] ---
# +0  50 BYTEs   Name; player-readable description of this score.
#+50     WORD    Identifier
#                 1      Per-game Score. This is intended to be used by
#                        the "main" scoring program in use for this game
#                        to report "the score".
#                 2      Build points (PAL / PBP)
#                 3      Minefields allowed
#                 4      Minefields laid
#                 5..99  reserved
#                 100+   available
#                 1000   (c2nu) Military Score
#                 1001   (c2nu) Inventory Score
#+52     WORD    Turns-over-limit required to win, -1 if not known.
#+54     DWORD   Win limit, -1 if none
#+58  11 DWORDs  Scores for each player. -1 if not known.

sub utilMakeScore {
    my ($parsedReply, $key, $utilId, $utilName) = @_;
    my @scores = replicate(11, -1);
    foreach (@{$parsedReply->{rst}{scores}}) {
        my $slot = rstMapOwnerToRace($parsedReply, $_->{ownerid});
        $scores[$slot-1] = $_->{$key} if $slot >= 1 && $slot <= 11;
    }
    utilWrite(51, pack("A50vvVV11", $utilName, $utilId, -1, -1, @scores));
}

######################################################################
#
#  RST creation
#
######################################################################

sub rstMakeTimeStamp {
    my $parsedReply = shift;

    # Find timestamp. It has the format
    #  8/12/2011 9:00:13 PM
    #  8/7/2011 1:33:42 PM
    my @time = split m|[/: ]+|, $parsedReply->{rst}{settings}{hoststart};
    if (@time != 7) {
        print "WARNING: unable to figure out a reliable timestamp\n";
        while (@time < 7) {
            push @time, 0;
        }
    } else {
        # Convert to international time format
        if ($time[3] == 12) { $time[3] = 0 }
        if ($time[4] eq 'PM') { $time[3] += 12 }
    }
    return substr(sprintf("%02d-%02d-%04d%02d:%02d:%02d", @time), 0, 18);
}

sub rstWriteHeader {
    #offsets[8] = Winplandata
    my @offsets = @_;
    seek RST, 0, 0;
    print RST pack("V8", @offsets[0 .. 7]), "VER3.501", pack("V3", $offsets[8], 0, $offsets[9]);
}

# Create ship section. Returns whole section as a string.
sub rstPackShips {
    my $parsedReply = shift;
    my $player = shift;
    my @packedShips;
    #my $HullID;
    my $addmission = 0;
    my $addtarget = 0;


    foreach my $ship (@{$parsedReply->{rst}{ships}}) {
        if ($ship->{hullid} > 105) {
            print "rstPackShips: Ship $ship->{id} with hull $ship->{hullid} patched to";  #Patch ship's hullid
            $ship->{hullid} = stateGet($ship->{hullid});
            print " Ship $ship->{hullid}\n"; } #Patch ship's hullid
            
        if ($ship->{ownerid} == $player) {
            my $p = rstPackFields($ship, "v", qw(id));
            $p .= pack("v", rstMapOwnerToRace($parsedReply, $ship->{ownerid}));
            $p .= rstPackFields($ship,
                                "A3v",
                                qw(friendlycode warp));
            $p .= pack("vv",
                       $ship->{targetx} - $ship->{x},
                       $ship->{targety} - $ship->{y});
            $p .= rstPackFields($ship,
                                "v10",
                                qw(x y engineid hullid beamid beams bays torpedoid ammo torps));

            # Mission
            # Quapla Check Unload Money here
            # Plan: If Unload mission += 900 - mission1target += tranfermc - Not for Tow Mission!
            # $ship->{transfertargettype} 1= unload 2=transfer 3=jettissson - need to check?
            $addmission = 0;
            $addtarget = 0;

            if (($ship->{transfermegacredits} > 0) && ($ship->{mission} != 6) &&
                $parsedReply->{rst}{settings}{directtransfermc}) {
                $addmission = 900;
                $addtarget = $ship->{transfermegacredits};
                print "WARNING VPA 3.81 feature: Ship: $ship->{id} extended mission transfer megacredits: $addtarget\n";
            }
            
            if ($ship->{mission} >= 0) {
                # Missions are off-by-one!
                $p .= pack("v", $ship->{mission} + 1 + $addmission);
            } else {
                $p .= pack("v", $ship->{mission});
            }
            $p .= pack("v", rstMapOwnerToRace($parsedReply, $ship->{enemy}));
            $p .= pack("v", $ship->{mission} == 6 ? $ship->{mission1target} :
                            ($ship->{mission} >= 15 && !$addmission) ? $ship->{mission2target} : $addtarget);
#           Set Ship names to Hullname -> make a switch for it?
#            my $newname = gethullname($parsedReply, $ship->{hullid});
#            $p .= rstPackFields($ship, "v3", qw(damage crew clans));
#            $p .= pack("A20", $newname);
#            $p .= rstPackFields($ship, "v5", qw(neutronium tritanium duranium molybdenum supplies));
            $p .= rstPackFields($ship,
                                "v3A20v5",
                                qw(damage crew clans name
                                   neutronium tritanium duranium molybdenum supplies));


            # FIXME: jettison?
            if ($ship->{transfertargettype} == 1) {
                # Unload
                $p .= rstPackFields($ship,
                                    "v7",
                                    qw(transferneutronium transfertritanium
                                       transferduranium transfermolybdenum
                                       transferclans transfersupplies
                                       transfertargetid));
            } elsif ($ship->{transfertargettype} == 3) {
                            # Unload
                $p .= rstPackFieldsJet($ship,
                                    "v7",
                                    qw(transferneutronium transfertritanium
                                       transferduranium transfermolybdenum
                                       transferclans transfersupplies));
            } else {
                $p .= "\0" x 14;
            }
            if ($ship->{transfertargettype} == 2) {
                # Transfer
                $p .= rstPackFields($ship,
                                    "v7",
                                    qw(transferneutronium transfertritanium
                                       transferduranium transfermolybdenum
                                       transferclans transfersupplies
                                       transfertargetid));
            } else {
                $p .= "\0" x 14;
            }

            $p .= pack("v", $ship->{mission} ==   7 ? $ship->{mission1target} : 
                            $ship->{mission} == 907 ? $ship->{mission1target} :
                            $ship->{mission} >= 15  ? $ship->{mission1target} : 0);

            if ($ship->{megacredits} >= 65536) {
              print "WARNING VPA handles max 65K cash: Ship: $ship->{id} has $ship->{megacredits} megacredits. Do not alter.\n";
            }
            $p .= rstPackFields($ship,
                                "v",
                                qw(megacredits));
            push @packedShips, $p;
        }
    }

    pack("v", scalar(@packedShips)) . join('', @packedShips);
}

# Create target section.
sub rstPackTargets {
    my $parsedReply = shift;
    my $player = shift;
    my @packedShips;
    foreach my $ship (@{$parsedReply->{rst}{ships}}) {
        if ($ship->{hullid} > 105) {
            print "rstPackTargets:  Ship $ship->{id} mit hull $ship->{hullid} already patched\n"; } #Patch ship's hullid
        if ($ship->{ownerid} != $player) {
            push @packedShips,
              rstPackFields($ship, "v", qw(id))
                . pack("v", rstMapOwnerToRace($parsedReply, $ship->{ownerid}))
                  . rstPackFields($ship,
                                  "v5A20",
                                  qw(warp x y hullid heading name));
        }
    }
    pack("v", scalar(@packedShips)) . join('', @packedShips);
}

# Create planet section.
sub rstPackPlanets {
    my $parsedReply = shift;
    my $player = shift;
    my @packedPlanets;

    # This field list is dually-used for packing and filtering.
    # A planet is included in the result if it has at least one
    # of those fields with a sensible value.
    my @fields = qw(mines factories defense
                    neutronium tritanium duranium molybdenum
                    clans supplies megacredits
                    groundneutronium groundtritanium groundduranium groundmolybdenum
                    densityneutronium densitytritanium densityduranium densitymolybdenum
                    colonisttaxrate nativetaxrate
                    colonisthappypoints nativehappypoints
                    nativegovernment
                    nativeclans
                    nativetype);
    foreach my $planet (@{$parsedReply->{rst}{planets}}) {
        if ($planet->{friendlycode} ne '???'
            || grep {$planet->{$_} > 0} @fields) {
            # FIXME: mines/factories/defense are after building,
            # supplies are after supply sale,
            # so doing it this way disallows undo in a partial turn!
            my $p = pack("v", rstMapOwnerToRace($parsedReply, $planet->{ownerid}));
            $p .= rstPackFields($planet,
                                "vA3v3V11v9Vv",
                                qw(id friendlycode), @fields);
            $p .= pack("v", $planet->{temp} >= 0 ? 100 - $planet->{temp} : -1);
            $p .= pack("v", $planet->{buildingstarbase});
            push @packedPlanets, $p;
        }
    }
    pack("v", scalar(@packedPlanets)) . join('', @packedPlanets);
}

sub rstPackBases {
    my $parsedReply = shift;
    my $player = shift;
    my @packedBases;
    my @myHulls = @{$parsedReply->{rst}{racehulls}};
    splice(@myHulls, 20) if @myHulls > 20;          # 0.4.40: a classic RST has 20 hull places
    while (@myHulls < 20) { push @myHulls, 0 }
    foreach my $base (@{$parsedReply->{rst}{starbases}}) {
        # Since we're getting allied bases as well, we must filter here
        next if rstGetBaseOwner($base, $parsedReply) != $player;

        my $b = pack("v2", $base->{planetid}, rstMapOwnerToRace($parsedReply, $player));
        $b .= rstPackFields($base,
                            "v6",
                            qw(defense damage enginetechlevel
                               hulltechlevel beamtechlevel torptechlevel));
        $b .= rstPackStock($base->{id}, $parsedReply, 2, sequence(1, 9));
        $b .= rstPackStock($base->{id}, $parsedReply, 1, @myHulls);
        $b .= rstPackStock($base->{id}, $parsedReply, 3, sequence(1, 10));
        $b .= rstPackStock($base->{id}, $parsedReply, 4, sequence(1, 10));
        $b .= rstPackStock($base->{id}, $parsedReply, 5, sequence(1, 10));
        $b .= rstPackFields($base,
                            "v4",
                            qw(fighters targetshipid shipmission mission));
        my $buildSlot = 0;
        if ($base->{isbuilding}) {
            for (0 .. $#myHulls) {
                if ($base->{buildhullid} == $myHulls[$_]) {
                    $buildSlot = $_+1;
                    last;
                }
            }
            if (!$buildSlot) {
                print STDERR "WARNING: base $base->{planetid} is building a ship that you cannot build\n";
            }
        }
        $b .= pack("v", $buildSlot);
        $b .= rstPackFields($base,
                            "v5",
                            qw(buildengineid buildbeamid buildbeamcount buildtorpedoid buildtorpcount));
        $b .= pack("v", 0);
        push @packedBases, $b;
    }
    pack("v", scalar(@packedBases)) . join('', @packedBases);
}

sub rstPackMessages {
    my $parsedReply = shift;
    my $player = shift;
    my $turn = $parsedReply->{rst}{settings}{turn};
    my @result;
    my $text;

    # I have not yet seen all of these.
    my @templates = (
                     "(-r0000)<<< Outbound >>>",            # xx 0 'Outbound', should not appear in inbox
                     "(-h0000)<<< System >>>",              # 1 'System',
                     "(-s%04d)<<< Terraforming >>>",        # 2 'Terraforming',
                     "(-l%04d)<<< Minefield Laid >>>",      # 3 'Minelaying',
                     "(-m%04d)<<< Mine Sweep >>>",          # 4 'Minesweeping',
                     "(-p%04d)<<< Planetside Message >>>",  # 5 'Colony',
                     "(-f%04d)<<< Combat >>>",              # xx 6 'Combat',
                     "(-f%04d)<<< Fleet Message >>>",       # xx 7 'Fleet',
                     "(-s%04d)<<< Ship Message >>>",        # 8 'Ship',
                     "(-n%04d)<<< Intercepted Message >>>", # xx 9 'Enemy Distress Call',
                     "(-x0000)<<< Explosion >>>",           # 10 'Explosion',
                     "(-d%04d)<<< Space Dock Message >>>",  # 11 'Starbase',
                     "(-w%04d)<<< Web Mines >>>",           # 12 'Web Mines',
                     "(-y%04d)<<< Meteor >>>",              # 13 'Meteors',
                     "(-z%04d)<<< Sensor Sweep >>>",        # 14 'Sensor Sweep',
                     "(-z%04d)<<< Bio Scan >>>",            # xx 15 'Bio Scan',
                     "(-e%04d)<<< Distress Call >>>",       # xx 16 'Distress Call',
                     "(-r%X000)<<< Subspace Message >>>",   # 17 'Player',
                     "(-h0000)<<< Diplomacy >>>",           # 18 'Diplomacy',
                     "(-m%04d)<<< Mine Scan >>>",           # 19 'Mine Scan',
                     "(-9%04d)<<< Captain's Log >>>",       # xx  20 'Dark Sense',
                     "(-9%04d)<<< Sub Space Message >>>",   # xx 21 'Hiss'
                );

	# CutScenes
	if (exists $parsedReply->{rst}{cutscenes}) {
		foreach (@{$parsedReply->{rst}{cutscenes}}) {
			$text = "(-m0000)<<< Cut Scenes >>>\n\n",
			$text .= $_->{title}."\n\n";
			$text .= rstFormatMessage($_->{text});
			push @result, rstEncryptMessage($text);		
		}
	}
	
    # LevelTask
    if (exists $parsedReply->{rst}{leveltasks}) {
        foreach (@{$parsedReply->{rst}{leveltasks}}) {
            $text = "(-m0001)<<< ";
            if ($parsedReply->{rst}{leveltaskschanged}) {
                $text .= "NEW ";
            }
            $text .= "Level Tasks >>>\n\n",
            $text .= $_->{tag}.":\n";
            $text .= rstFormatMessage($_->{text});
            push @result, rstEncryptMessage($text);		
        }
    }

    # Build message list
    # 'messages' is regular inbox
    # 'mymessages' is diplomacy messages and outbox since 23/Nov/2011.
    my @messages = @{$parsedReply->{rst}{messages}};
    if (exists $parsedReply->{rst}{mymessages}) {
        push @messages, @{$parsedReply->{rst}{mymessages}};
    }
    foreach my $m (sort {$b->{id} <=> $a->{id}} grep {$_->{turn} == $turn} @messages) {
        my $head = rstFormatMessage("From: $m->{headline}");
        my $body = rstFormatMessage($m->{body});
        my $template = ($m->{messagetype} >= 0 && $m->{messagetype} < @templates ? $templates[$m->{messagetype}] : "(-h0000)<<< Sub Space Message >>>");
        my $msg = sprintf($template, $m->{target}) . "\n\n" . $head . "\n\n" . $body;

        # Nu messages contain a coordinate. To let PCC know that, add it to
        # the message, unless it's already there.
        # Nu often uses '( 1234, 5678 )' for coordiantes. Strip the blanks to
        # make it look better.
        $msg =~ s/\( +(\d+, *\d+) +\)/($1)/g;
        if ($m->{x} && $m->{y} && $msg !~ m|\($m->{x}, *$m->{y}\)|) {
            $msg .= "\n\nLocation: ($m->{x}, $m->{y})";
        }
        push @result, rstEncryptMessage($msg);
    }

    foreach (@{$parsedReply->{rst}{ionstorms}}) {
        $text = "(-i0000)<<< ION Advisory >>>\n",
        $text .= "From: Ion Weather Bureau\n\n";
        $text .= "Ion Disturbance #".$_->{id}."\n\n";
        $text .= "Centered at: (".$_->{x}.", ".$_->{y}.")\n\n";
        $text .= "Voltage : ".$_->{voltage};
        if ($_->{voltage} > 200) { $text .= " (very dangerous)\n";}
        elsif ($_->{voltage} > 150) { $text .= " (dangerous)\n";}
        elsif ($_->{voltage} > 100) { $text .= " (strong)\n";}
        elsif ($_->{voltage} > 50) { $text .= " (moderate)\n";}
        else { $text .= " (harmless)\n";}
        $text .= "Heading : ".$_->{heading}."\n";
        $text .= "Speed   : Warp ".$_->{warp}."\n";
        $text .= "Radius  : ".$_->{radius}."\n\n";
        $text .= "System is ";
        # planets.nu: isgrowing false = the storm grows (the web client shows
        # "strengthening"), true = it weakens
        if (!$_->{isgrowing}) {
            $text .= "growing\n";
            } else {
            $text .= "weakening\n";
            }

        push @result, rstEncryptMessage($text);
    }

    # Minefields
    foreach (@{$parsedReply->{rst}{minefields}}) {
        $text = "(-m0000)<<< Minefield Advisory >>>\n",
        $text .= "From: Intelligence Bureau\n\n";
        $text .= "Turn: ".$_->{infoturn};

        if ($_->{infoturn} == $parsedReply->{rst}{settings}{turn}) {
            $text .= " (current)\n\n";
        } else {
            $text .= " (".($parsedReply->{rst}{settings}{turn}-$_->{infoturn})." turns ago)\n\n";
        }
        #$text .= " (".($_->{infoturn}." turns ago)\n\n"; }

        # ignored fields: friendlycode, radius
        $text .= "ID    : ".$_->{id}."\n";
        $text .= "At    : (".$_->{x}.", ".$_->{y}.")\n";
        $text .= "Owner : ".rstMapOwnerToRace($parsedReply, $_->{ownerid})."\n";
        $text .= "Units : ".$_->{units}." ";
        if ($_->{isweb}) {
            $text .= "web";
        }
        $text .= "mines\n";
        $text .= "Radius: ".$_->{radius}."\n";
        $text .= "FC    : ".$_->{friendlycode}."\n";

        push @result, rstEncryptMessage($text);
    }
    
    # Scores
    $text = MsgMakeScore($parsedReply, "militaryscore", "militarychange", 1000, "Military Score (Nu)");
    push @result, rstEncryptMessage($text);
    $text = MsgMakeScore($parsedReply, "inventoryscore", "inventorychange", 1001, "Inventory Score (Nu)");
    push @result, rstEncryptMessage($text);
    $text = MsgMakeScore($parsedReply, "prioritypoints", "prioritypointchange",   2, "Build Points (Nu)");
    push @result, rstEncryptMessage($text);
    
    @result;
}

sub MsgMakeScore {
    my ($parsedReply, $key, $keychg, $utilId, $utilName) = @_;
    my @scores = replicate(11, -1);
    my @change = replicate(11, -1);
    my @player = replicate(11, "");
    my $Racename = "";
    my $plus = "";
    foreach my $score (@{$parsedReply->{rst}{scores}}) {
        $scores[rstMapOwnerToRace($parsedReply, $score->{ownerid})] = $score->{$key};
        $change[rstMapOwnerToRace($parsedReply, $score->{ownerid})] = $score->{$keychg};
        $player[rstMapOwnerToRace($parsedReply, $score->{ownerid})] = rstMapOwnerToPlayer($parsedReply, $score->{ownerid});
    }
    my $text = "(-c0000)<<< Priority Points >>>\n";
    $text .= "for $utilName\n\n";

    for (my $i = 1; $i < 12; ++$i) {
      $Racename = rstSlotName($parsedReply, $i, 'shortname');
      if (($scores[$i] || 0) > 0) {
        if ($change[$i] >= 0) { 
          $plus = "+"; 
        } else { 
          $change[$i] = $change[$i] * -1;
          $plus = "-"; 
        }
        $text .= "$Racename ($player[$i]): $scores[$i] ($plus $change[$i])\n";
      } else {
        $text .= "$Racename (" . (defined($player[$i]) ? $player[$i] : "-") . "): -\n";
      }
    }

    return $text;
}

sub rstSynthesizeMessages {
    my $parsedReply = shift;
    my $player = shift;
    my @result;
    my $text;
    my $count = 1;
    my $row = 0;
    my $answer;

    # Settings I (from 'game')
    $text = rstSynthesizeMessage("(-h0000)<<< Game Settings (1) >>>",
                                 $parsedReply->{rst}{game},
                                 [name=>"Game Name: %s"],
                                 [id=>"ID: %s"],
                                 [shortdescription=>"Short Description: %s"],
                                 "\n",
                                 [description=>"%s"]);
    # Wordwrap for VPA
    $text =~ s| *<br */?> *| |g;
    $text =~ s|<sub>.*?<\/sub>||g;
    $text =~ s/(?=.{40,})(.{0,40}(?:\r\n?|\n\r?)?)( )/$1$2\n/g;
    push @result, rstEncryptMessage($text) if defined($text);

    # Settings II (from 'game' and NU-Infos)
    $text = rstSynthesizeMessage("(-h0000)<<< Game Settings (2) >>>",
                                 $parsedReply->{rst}{game},
                                 [timetohost         =>"Time to Host: %s"],                                 
                                 [hostdays           =>"Host Days: %s"],
                                 [hosttime           =>"Host Time: %s"],
                                 [nexthost           =>"Next Host: %s"],
                                 "\n",
                                 [masterplanetid     =>"Master Planet Id: %s"], 
                                 [datecreated        =>"Date created: %s"],
                                 [wincondition       =>"Master Planet Id: %s"],                                 
                                 [slots              =>"Slots: %s"], 
                                 "\nc2nu.inf:\n");
    $text .= "User Name: ".stateGet('user')."\n";
    $text .= "Game Number: ".stateGet('gameid')."\n";
    $text .= "c2nu version: $VERSION\n";
    push @result, rstEncryptMessage($text) if defined($text);

    # Settings III (from 'settings')
    $text = rstSynthesizeMessage("(-h0000)<<< Game Settings (3) >>>",
                                 $parsedReply->{rst}{settings},
                                 [turn               => "Turn:                 %s"],
                                 [buildqueueplanetid => "Build Queue Planet:   %s"],
                                 [victorycountdown   => "Victory Countdown:    %s"],
                                 "\n",
                                 [fightorfail        => "FOF Minimum Planets:  %s"],
                                 [fofincrement       => "FOF increment:        %s"],
                                 [fofaccelrate       => "FOF accelerte:        %s"],
                                 [fofbyteam          => "Fight by Team:        %y"],
                                 [fofaccelstartturn  => "FOF Accel Start Turn: %s"],
                                 [fofaccelstartdate  => "FOF Accel Start Date: %s"],

                                 "\n",
                                 [hoststart          => "Host started:   %s"],
                                 [hostcompleted      => "Host completed: %s"]);
    push @result, rstEncryptMessage($text) if defined($text);

    # Host config (from 'settings')
    $text = rstSynthesizeMessage("(-g0000)<<< Host Configuration (1)>>>",
                                 $parsedReply->{rst}{settings},
                                 [cloakfail          => "Odds of cloak failure         %s%%"],
                                 [maxions            => "Ion Storms                    %s"],
                                 [nebulas            => "Nebulas                       %s"],
                                 [stars              => "Stars                         %s"],
                                 [maxwormholes       => "Wormholes                     %s"],
                                 [shipscanrange      => "Ships are visible at          %s"],
                                 [structuredecayrate => "structure decay               %s"],
                                 "\n",
                                 [mapwidth           => "Map width                     %s"],
                                 [mapheight          => "Map height                    %s"],
                                 [sphere             => "Wrap                          %y"],
                                 "\n",
                                 [maxallies          => "Maximum allies                %s"],
                                 [numplanets         => "Number of planets             %s"],
                                 [shiplimit          => "Max number of ships           %s"],
                                 [planetscanrange    => "Planets are visible at        %s"]);
    push @result, rstEncryptMessage($text) if defined($text);

    $text = rstSynthesizeMessage("(-g0000)<<< Host Configuration (2)>>>",
                                 $parsedReply->{rst}{settings},
                                 [campaignmode            => "Campaign Mode                 %y"],
                                 [fascistdoublebeams      => "Fascist Double Beams          %y"],
                                 [starbasefightertransfer => "Starbase Fighter Transfer     %y"],
                                 [superspyadvanced        => "Superspy Advanced             %y"],
                                 [cloakandintercept       => "Cloak and intercept           %y"],
                                 [quantumtorpedos         => "Quantumtorpedos               %y"],
                                 [galacticpower           => "Galacticpower                 %y"],
                                 "\n",
                                 [cloningenabled          => "Cloning enabled               %y"],
                                 [unlimitedfuel           => "unlimited Fuel                %y"],
                                 [unlimitedammo           => "unlimited Ammo                %y"],
                                 "\n",
                                 [nosupplies              => "no Supplies                   %y"],
                                 [nowarpwells             => "no Warpwells                  %y"],
                                 [directtransfermc        => "direct transfer MC            %y"],
                                 [directtransferammo      => "direct transfer Ammo          %y"],
                                 [nuionstorms             => "NU-Ionstorms (Cloud)          %y"]);


    push @result, rstEncryptMessage($text) if defined($text);

#    $text = "(-g0000)<<< Host Configuration ($count)>>>\n\n";
#    foreach ( @$parsedReply->{rst}{settings} ) {
#        $answer = $parsedReply->{rst}{settings}{$_};
#        text .= sprintf($_, ($answer == 1 ? "Yes" : "No") , "\n");
#       row += 1;
#        if (row = 16) {
#            row = 0;
#            $count += 1;
#            push @result, rstEncryptMessage($text) if defined($text);
#            $text = rstSynthesizeMessage("(-g0000)<<< Host Configuration ($count)>>>\n\n";
#        }
#    }

    # HConfig arrays
    foreach ([freefighters=>"Free fighters at starbases", "%3s"],
             [groundattack=>"Ground Attack Kill Ratio", "%3s : 1"],
             [grounddefense=>"Ground Defense Kill Ratio", "%3s : 1"],
             [miningrate=>"Mining rates", "%3s"],
             [taxrate=>"Tax rates", "%3s"])
    {
        my $key = $_->[0];
        my $fmt = $_->[2];
        my $did = 0;
        $text = "(-g0000)<<< Host Configuration >>>\n\n$_->[1]\n";
        foreach my $r (@{$parsedReply->{rst}{races}}) {
            if (exists($r->{$key}) && exists($r->{adjective}) && $r->{id} != 0) {
                $text .= sprintf("  %-15s", $r->{adjective})
                    . sprintf($fmt, $r->{$key})
                    . "\n";
                $did = 1;
            }
        }
        push @result, rstEncryptMessage($text) if $did;
    }

    @result;
}

sub rstSynthesizeMessage {
    my $head = shift;
    my $pHash = shift;
    my $text = "$head\n\n";
    my $did = 0;
    my $gap = 1;
    foreach (@_) {
        if (ref) {
            if (exists $pHash->{$_->[0]}) {
                my $txt = $_->[1];
                if ($pHash->{$_->[0]}) {
                    $txt =~ s/%y/Yes/;
                } else {
                    $txt =~ s/%y/No/;
                }
                $text .= sprintf($txt, $pHash->{$_->[0]}) . "\n";
                $did = 1;
                $gap = 0;
            }
        } else {
            $text .= $_ unless $gap;
            $gap = 1;
        }
    }
    return $did ? $text : undef;
}

sub rstPackShipXY {
    my $parsedReply = shift;
    my $player = shift;
    my @shipxy = replicate(999*4, 0);

    foreach my $ship (@{$parsedReply->{rst}{ships}}) {
        if ($ship->{hullid} > 105) {
            print "rstPackShipXY:  Ship $ship->{id} mit hull $ship->{hullid} already patched\n"; } #Patch ship's hullid
        if ($ship->{id} > 0 && $ship->{id} <= 999) {
            my $pos = ($ship->{id} - 1) * 4;
            $shipxy[$pos]   = $ship->{x};
            $shipxy[$pos+1] = $ship->{y};
            $shipxy[$pos+2] = rstMapOwnerToRace($parsedReply, $ship->{ownerid});
            $shipxy[$pos+3] = $ship->{mass};
        }
    }

    pack("v*", @shipxy);
}

sub rstPackGen {
    my $parsedReply = shift;
    my $player = shift;
    my $ships = shift;
    my $planets = shift;
    my $bases = shift;
    my $timestamp = shift;

    # Find turn number
    my $turn = $parsedReply->{rst}{settings}{turn};

    # Find scores
    my @scores = replicate(44, 0);
    foreach my $p (@{$parsedReply->{rst}{scores}}) {
        my $slot = rstMapOwnerToRace($parsedReply, $p->{ownerid});       # 0.4.45: was the player id <= 11
        if ($slot > 0 && $slot <= 11 && $p->{turn} == $turn) {
            my $pos = ($slot - 1) * 4;
            $scores[$pos] = $p->{planets};
            $scores[$pos+1] = $p->{capitalships};
            $scores[$pos+2] = $p->{freighters};
            $scores[$pos+3] = $p->{starbases};
        }
    }

    return $timestamp
      . pack("v*", @scores)
        . pack("v", rstMapOwnerToRace($parsedReply, $player))
          . "NOPASSWORD          "
            . pack("V*",
                   rstChecksum(substr($ships, 2)),
                   rstChecksum(substr($planets, 2)),
                   rstChecksum(substr($bases, 2)))
              . pack("v", $turn)
                . pack("v", rstChecksum($timestamp));
}

sub rstPackVcrs {
    my $parsedReply = shift;
    my $player = shift;
    my @vcrs;
    # 0.4.21: the picture of each side (was always picture 1, a planet)
    my $pics = hullPictures($parsedReply->{rst}{hulls});
    my @planetPics = (1, 2, 3, 4, 24, 25, 26, 27, 28, 39, 40, 41, 42, 43);
    foreach my $vcr (@{$parsedReply->{rst}{vcrs}}) {
        my $v = pack("v*",
                     $vcr->{seed},
                     0x554E,       # 'NU', signature
                     $vcr->{right}{temperature},
                     $vcr->{battletype},
                     $vcr->{left}{mass},
                     $vcr->{right}{mass});
        foreach (qw(left right)) {
            my $o = $vcr->{$_};
            my $pic;
            if ($_ eq 'right' && $vcr->{battletype} == 1) {
                my $t = $vcr->{right}{temperature} || 0;
                $t = 0 if $t < 0; $t = 100 if $t > 100;
                $pic = $planetPics[int($t * @planetPics / 101)];
            } else {
                $pic = $g_hullPic{$o->{hullid}} || $pics->{$o->{hullid}} || 111;
            }
            $v .= pack("A20v11",
                       $o->{name},
                       $o->{damage},
                       $o->{crew},
                       $o->{objectid},
                       rstMapOwnerToRace($parsedReply, $vcr->{$_ . 'ownerid'}) || $o->{raceid},      # 0.4.45: the player
                       $pic,         # picture (no hull byte: VPA64 reads the whole word as picture)
                       $o->{beamid},
                       $o->{beamcount},
                       $o->{baycount},
                       $o->{torpedoid},
                       $o->{baycount}==0 ? $o->{torpedos} : $o->{fighters},
                       $o->{launchercount});
        }
        $v .= pack("vv", $vcr->{left}{shield}, $vcr->{right}{shield});
        push @vcrs, $v;
    }
    pack("v", scalar(@vcrs)) . join("", @vcrs);
}

sub rstWriteMessages {
    my $nmessages = @_;

    # Write preliminary header
    my $pos = tell(RST);
    print RST 'x' x (($nmessages * 6) + 2);

    # Write messages, generating header
    my $header = pack('v', $nmessages);
    foreach (@_) {
        $header .= pack('Vv', tell(RST)+1, length($_));
        print RST $_;
    }

    # Update header
    my $pos2 = tell(RST);
    seek RST, $pos, 0;
    print RST $header;
    seek RST, $pos2, 0;
}

sub rstFormatMessage {
    # Let's play simple: since our target is PCC2 which can do word wrapping,
    # we don't have to. Just remove the HTML.
    # Added Wordwrapping for use in VPA - Quapla
    # Todo: Set new-Line before each ID#
    my $text = shift;
    $text =~ s|[\s\r\n]+| |g;
    $text =~ s| *<br */?> *|\n|g;
    $text =~ s| ID#|\nID#|g;
    $text =~ s|\. |\.\n|g;
    $text =~ s/(?=.{40,})(.{0,40}(?:\r\n?|\n\r?)?)( )/$1$2\n/g;
    $text;
}

sub rstEncryptMessage {
    my $text = shift;
    my $result;
    for (my $i = 0; $i < length($text); ++$i) {
        my $ch = substr($text, $i, 1);
        if ($ch eq "\n") {
            $result .= chr(26);
        } else {
            $result .= chr((ord($ch) + 13) & 255);      # 0.4.36: wrap high code page 437 bytes
        }
    }
    $result;
}

sub rstPackFields {
    my $hash = shift;
    my $pack = shift;
    my @fields;
    foreach my $field (@_) {
        push @fields, $hash->{$field};
    }
    pack($pack, @fields);
}

sub rstPackFieldsJet {
    my $hash = shift;
    my $pack = shift;
    my @fields;
    foreach my $field (@_) {
        push @fields, $hash->{$field};
    }
    push @fields, 0;
    pack($pack, @fields);
}

sub rstPackStock {
    my $baseId = shift;
    my $parsedReply = shift;
    my $stockType = shift;

    my $pStocks = $parsedReply->{rst}{stock};
    my @result;
    foreach my $id (@_) {
        # Find a stock which matches this slot
        my $found = 0;
        foreach (@$pStocks) {
            if ($_->{starbaseid} == $baseId
                && $_->{stocktype} == $stockType
                && $_->{stockid} == $id)
            {
                $found = $_->{amount};
                last;
            }
        }
        push @result, $found;
    }

    pack("v*", @result);
}

sub rstChecksum {
    my $str = shift;
    my $sum = 0;
    for (my $i = 0; $i < length($str); ++$i) {
        $sum += ord(substr($str, $i, 1));
    }
    $sum;
}

sub rstGetBaseOwner {
    my $base = shift;
    my $parsedReply = shift;
    foreach my $planet (@{$parsedReply->{rst}{planets}}) {
        if ($planet->{id} == $base->{planetid}) {
            return $planet->{ownerid};
        }
    }
    return 0;
}

# 0.4.45: the number every player has in VPA64 (1..11, 12 = Horwasp).  Usually the
# number of his race.  planets.nu games can have a race more than once; then the
# second and later players of that race get a free number, and VPA64 learns the race
# from section [SLOTS] of VPA64NU.INI (VPA64 4.1.85).  We always keep our own race
# number, so the names of the files do not change.  Same result every turn: only the
# list of players counts.  Returns { id => number }; names: { number => n-th of the race }.
sub rstSlots {
    my $parsedReply = shift;
    return $parsedReply->{_slots} if $parsedReply->{_slots};
    my $rst = $parsedReply->{rst};
    my $me = (ref($rst->{player}) eq 'HASH' && $rst->{player}{id}) || 0;
    my @pl = sort { (($b->{id} == $me) <=> ($a->{id} == $me)) || $a->{id} <=> $b->{id} }
             grep { ref($_) eq 'HASH' && $_->{id} } @{$rst->{players} || []};
    my (%slot, %used, %nth, %count, @later, @lost);
    my %played = map { (($_->{raceid} || 0) => 1) } @pl;
    foreach my $p (@pl) {
        my $race = $p->{raceid} || 0;
        if (!$race) { $slot{$p->{id}} = 0; next; }
        my $n = ++$count{$race};
        if ($used{$race}) { push @later, [$p->{id}, $race, $n]; next; }
        $used{$race} = $p->{id};
        $slot{$p->{id}} = $race;
        $nth{$race} = [$race, $n];
    }
    my @free = grep { !$played{$_} } (1 .. 11);
    foreach my $l (@later) {
        my ($id, $race, $n) = @$l;
        my $k = shift @free;
        if (defined $k) { $slot{$id} = $k; $used{$k} = $id; $nth{$k} = [$race, $n]; }
        else            { $slot{$id} = 12; push @lost, $id; }       # never as our own
    }
    $parsedReply->{_slotRace} = \%nth;
    $parsedReply->{_slotLost} = \@lost;
    $parsedReply->{_slots} = \%slot;
    return \%slot;
}

# The number of a player in VPA64 (0 = no such player)
sub rstMapOwnerToRace {
    my ($parsedReply, $ownerId) = @_;
    return rstSlots($parsedReply)->{$ownerId || 0} || 0;
}

# 0.4.45: back from the number in VPA64 to the player id of planets.nu; undef = none or not clear
sub rstMapRaceToOwner {
    my ($parsedReply, $number) = @_;
    my $pSlots = rstSlots($parsedReply);
    my @ids = grep { $pSlots->{$_} == $number } keys %$pSlots;
    return @ids == 1 ? $ids[0] : undef;
}

# 0.4.45: a name of the race for a number in VPA64, e.g. "The Feds 2" for the second player
# of a race.  $key: name, shortname or adjective, $len: room for it
sub rstSlotName {
    my ($parsedReply, $number, $key, $len) = @_;
    rstSlots($parsedReply);
    my ($race, $n) = @{$parsedReply->{_slotRace}{$number} || [$number, 1]};
    my $e = asearch($parsedReply->{rst}{races}, 'id', $race, {});
    my $name = defined($e->{$key}) && $e->{$key} ne '' ? utf8ToLatin1($e->{$key}) : "Player $number";
    $name = substr($name, 0, $len) if $len;
    if ($n > 1) {
        $name = substr($name, 0, $len - 1 - length($n)) if $len;
        $name =~ s/\s+$//;
        $name .= " $n";
    }
    return $name;
}

sub rstMapOwnerToPlayer {
    my $parsedReply = shift;
    my $ownerId = shift;
    foreach my $p (@{$parsedReply->{rst}{players}}) {
        if ($p->{id} == $ownerId) {
            return $p->{username};
        }
    }
    return " ";
}

sub gethullname {
    my $parsedReply = shift;
    my $hullId = shift;
    foreach my $p (@{$parsedReply->{rst}{hulls}}) {
        if ($p->{id} == $hullId) {
            return $p->{name};
        }
    }
    return " ";
}

######################################################################
#
#  Maketurn
#
######################################################################

sub doMakeTurn {
    # 0.4.43: if anything goes wrong below, no older turn file is left to upload
    unlink $opt_trn;

    # Load old state
    print "Reading result...\n";
    my $parsedReply = jsonParse(readFile($opt_rst));
    stateCheckReply($parsedReply);
    my $player = $parsedReply->{rst}{player}{id};
    my $race = rstMapOwnerToRace($parsedReply, $player);

    # Load data
    my $pShips = mktLoadShips($race);
    my $pPlanets = mktLoadPlanets($race);
    my $pBases = mktLoadBases($race);
    mktLoadBase11($race, $pBases, $parsedReply);    # 0.4.14

    # Complete data
    mktCompletePlanets($parsedReply, $pPlanets);
    mktCompleteFlows($parsedReply, $pShips, $pPlanets, $pBases);

    # Nu client uploads:
    # - changed planets
    # - changed ships
    # - changed bases
    # - all stocks if any stock changed
    # - all relations if any relation changed
    # - changed notes
    # To ensure that we always have consistent data at the host, it
    # makes sense to group items.
    # - all bases, planets, stocks, and ships orbiting
    # - planets, ships orbiting
    # - remaining ship groups

    # Ah, crap, just serialize everything into one big blob for now.
    my @turn;
    foreach (@$pPlanets) {
        push @turn, mktPackPlanet($parsedReply, $_);
    }
    foreach (@$pShips) {
        push @turn, mktPackShip($parsedReply, $_);
    }
    foreach (@$pBases) {
        push @turn, mktPackBase($parsedReply, $_);
    }
    push @turn, mktPackStocks($parsedReply, $pBases);

    my $pTurn = [ { type=>"commands",
                    data=>\@turn } ];
    # 0.4.24: diplomacy goes to the server apart from the orders, one request
    # for each relation - the way the planets.nu client saves it.  If the
    # server refuses it, the orders are in all the same.
    foreach (mktPackRelations($parsedReply)) {
        push @$pTurn, { type=>"commands", what=>"diplomacy", data=>[$_] };
    }

    # Save turn
    print "Making $opt_trn...\n";
    open TRN, "> $opt_trn" or die "$opt_trn: $!\n";
    jsonDump(\*TRN, $pTurn, "");
    #foreach (@turn) {
    #    print TRN "$_\n";
    #}
    close TRN;
}

sub doUploadTurn {
    # Load the turn file
    print "Loading turn file...\n";
    my $pTurn = jsonParse(readFile($opt_trn));

    # Process it
    foreach my $cmd (@$pTurn) {
        if ($cmd->{type} eq 'commands') {
            last if $g_uploadFailed;            # 0.4.24: no diplomacy when the orders failed
            mktUploadOneCommand($cmd);
        } else {
            die "ERROR: turn file contains invalid section '$cmd->{type}'\n";
        }
    }
}


sub mktUploadOneCommand {
    my $cmd = shift;
    my $pCommands = $cmd->{data};

    my $query = join('&',
                     httpBuildQuery(gameid => stateGet('gameid'),
                                    playerid => stateGet('playerid'),
                                    turn => stateGet('turn'),
                                    version => '3.02',
                                    savekey => stateGet('savekey'),
                                    apikey => stateGet('apikey'),
                                    saveindex => '2'),
                     @$pCommands,
                     httpBuildQuery(keycount => 8+scalar(@$pCommands)));

    # 0.4.43: the values are URL-encoded by mktPack, like the planets.nu client does
    my $dip = (defined($cmd->{what}) && $cmd->{what} eq 'diplomacy');
    my $what = $dip ? "Diplomacy (" . ($pCommands->[0] =~ /^(\w+)=/ ? $1 : "?") . ")" : "Upload";
    # 0.4.43: when only the diplomacy fails, the orders are in all the same
    my $parsedReply = $dip ? httpTry("POST /game/save HTTP/1.0\n", $query)
                           : httpParse(httpCall("POST /game/save HTTP/1.0\n", $query));
    if (exists($parsedReply->{success}) && $parsedReply->{success}) {
        print "++ $what succeeded ++\n";
    } else {
        print "++ $what failed ++\n";
        print "Server answer:\n";
        foreach (sort keys %$parsedReply) {
            printf "%-20s %s\n", $_, defined($parsedReply->{$_}) ? $parsedReply->{$_} : '';
        }
        if ($dip) {
            print "The orders are uploaded; only this diplomacy change was refused.\n";
            print "Set it in the planets.nu web client instead.\n";
        } else {
            $g_uploadFailed = 1;
            print STDERR "ERROR: " . httpErrorText($parsedReply) . "\n";      # 0.4.43
        }
    }
}


# 0.4.23: diplomacy.  VPA64 (Alt-D) writes the levels the player chose into
# VPA64DIP.INI: "Turn = n" and "race = level" (-1 block communications, 0 none,
# 1 ambassador, 2 safe passage, 3 share intel, 4 full alliance).  Like the
# planets.nu client, only relations that differ from the host's are sent.
sub mktPackRelations {
    my $parsedReply = shift;
    my $rst = $parsedReply->{rst};
    my @result;
    return @result unless ref($rst->{relations}) eq 'ARRAY';
    open(my $in, "<", "VPA64DIP.INI") or return @result;
    my $turn = -1;
    my %want;
    while (my $line = <$in>) {
        $line =~ s/[\r\n]+$//;
        next if $line =~ /^\s*[;\[]/;
        if ($line =~ /^\s*turn\s*=\s*(\d+)/i) { $turn = $1; }
        elsif ($line =~ /^\s*(\d+)\s*=\s*(-?\d+)/) { $want{$1} = $2; }
    }
    close $in;
    if ($turn != $rst->{settings}{turn}) {
        print "VPA64DIP.INI is from turn $turn, not sent.\n" if %want;
        return @result;
    }
    foreach my $r (@{$rst->{relations}}) {
        next if $r->{playertoid} == $rst->{player}{id};
        my $race = rstMapOwnerToRace($parsedReply, $r->{playertoid});
        next unless exists $want{$race};
        my $lvl = $want{$race};
        next if $lvl < -1 || $lvl > 4 || $lvl == ($r->{relationto} || 0);
        print "Diplomacy: player $r->{playertoid} (race $race): level ", ($r->{relationto} || 0), " -> $lvl\n";
        push @result, mktPack("Relation".$r->{id},
                              Id => $r->{id},
                              RelationTo => $lvl,
                              Color => (defined($r->{color}) ? $r->{color} : ""));
    }
    return @result;
}

sub mktPackStocks {
    my $parsedReply = shift;
    my $b = shift;
    my $th = $parsedReply->{rst}{racehulls};

    # Copy stocks
    my @stocks;
    my $lastStockId = 0;
    foreach (@{$parsedReply->{rst}{stock}}) {
        push @stocks, { amount => $_->{amount},
                        builtamount => $_->{builtamount},
                        id => $_->{id},
                        starbaseid => $_->{starbaseid},
                        stockid => $_->{stockid},
                        stocktype => $_->{stocktype} };
        if ($_->{id} >= $lastStockId) {
            $lastStockId = $_->{id};
        }
    }
    my $saveLastStockId = $lastStockId;

    # Populate and update stocks
    foreach my $bb (@$b) {
        my $origBase = asearch($parsedReply->{rst}{starbases}, 'planetid', $bb->{id});

        # Hulls
        foreach my $slot (1 .. @$th) {
            last if $slot > $MAX_HULLSLOTS;                 # 0.4.40: VPA64 knows 48 places (0.4.41: 255)
            next if !defined($bb->{"hull$slot"});           # 0.4.40: place not in the files - stock stays
            mktUpdateStock($origBase->{id}, 1, $th->[$slot - 1], \@stocks, \$lastStockId, $bb->{"hull$slot"});
        }

        # Engines
        foreach my $slot (1 .. 9) {
            mktUpdateStock($origBase->{id}, 2, $slot, \@stocks, \$lastStockId, $bb->{"engine$slot"});
        }

        # Beams
        foreach my $slot (1 .. 10) {
            mktUpdateStock($origBase->{id}, 3, $slot, \@stocks, \$lastStockId, $bb->{"beam$slot"});
        }

        # Torpedo Launchers
        foreach my $slot (1 .. 11) {     # 0.4.14: 11 = Quantum
            mktUpdateStock($origBase->{id}, 4, $slot, \@stocks, \$lastStockId, $bb->{"tube$slot"});
        }

        # Torpedoes. Since these can be moved, the "built" values have been precomputed
        # in the "flows" step. So we just update the stocks.
        foreach my $slot (1 .. 11) {     # 0.4.14
            my $stock = mktFindStock($origBase->{id}, 5, $slot, \@stocks);
            if (defined($stock)) {
                $stock->{amount} = $bb->{"torp$slot"};
                $stock->{builtamount} = $bb->{"torp$slot"."Built"};
            } else {
                if ($bb->{"torp$slot"."Built"}) {
                    push @stocks, { amount => $bb->{"torp$slot"},
                                    starbaseid => $origBase->{id},
                                    builtamount => $bb->{"torp$slot"."Built"},
                                    id => ++$lastStockId,
                                    stockid => $slot,
                                    stocktype => 5 };
                }
            }
        }
    }

    if ($lastStockId != $saveLastStockId) {
        print "Created ", $lastStockId - $saveLastStockId, " stocks.\n";
        print "++ You should fetch your RST anew after uploading this turn. ++\n";
    }

    # Serialize them
    my @result;
    foreach (@stocks) {
        push @result, mktPack("Stock".$_->{id},
                              Id => $_->{id},
                              StarbaseId => $_->{starbaseid},
                              StockType => $_->{stocktype},
                              StockId => $_->{stockid},
                              Amount => $_->{amount},
                              BuiltAmount => $_->{builtamount});
    }
    @result;
}

sub mktUpdateStock {
    my $baseId = shift;
    my $stockType = shift;
    my $stockId = shift;
    my $pStocks = shift;
    my $pLastStockId = shift;
    my $amount = shift;

    my $stock = mktFindStock($baseId, $stockType, $stockId, $pStocks);
    if (defined($stock)) {
        # Update existing stock
        $stock->{builtamount} += $amount - $stock->{amount};
        $stock->{amount} = $amount;
    } else {
        # Make new stock
        if ($amount) {
            push @$pStocks, { amount => $amount,
                              starbaseid => $baseId,
                              builtamount => $amount,
                              id => ++$$pLastStockId,
                              stockid => $stockId,
                              stocktype => $stockType };
        }
    }
}

sub mktFindStock {
    my $baseId = shift;
    my $stockType = shift;
    my $stockId = shift;
    my $pStocks = shift;
    foreach (@$pStocks) {
        if ($_->{starbaseid} == $baseId && $_->{stocktype} == $stockType && $_->{stockid} == $stockId) {
            return $_;
        }
    }
    return undef;
}

sub mktPackBase {
    my $parsedReply = shift;
    my $b = shift;
    my $origBase = asearch($parsedReply->{rst}{starbases}, 'planetid', $b->{id});
    die "ERROR: starbase $b->{id} is not in $opt_rst; fetch the turn again. No turn file written.\n" unless defined($origBase);   # 0.4.43

    my @b;
    if ($b->{buildshiptype}) {
        my $th = $parsedReply->{rst}{racehulls};
        if ($b->{buildshiptype} <= @$th && $b->{buildshiptype} <= $MAX_HULLSLOTS) {   # 0.4.40: slots 21..48 too (0.4.41: 21..255)
            @b = (BuildHullId => $th->[$b->{buildshiptype} - 1],
                  BuildEngineId => $b->{buildengineid},
                  BuildBeamId => $b->{buildbeamid},
                  BuildTorpedoId => $b->{buildtorpedoid},
                  BuildBeamCount => $b->{buildbeamcount},
                  BuildTorpCount => $b->{buildtorpcount},
                  IsBuilding => 'true');
        } else {
            die "ERROR: starbase $b->{id}: Attempt to build an impossible ship\n";
        }
    } else {
        @b = (BuildHullId => 0,
              BuildEngineId => 0,
              BuildBeamId => 0,
              BuildTorpedoId => 0,
              BuildBeamCount => 0,
              BuildTorpCount => 0,
              IsBuilding => 'false');
    }

    mktPack("Starbase".$origBase->{id},
            Id => $origBase->{id},
            Fighters => $b->{fighters},
            Defense => $b->{defense},
            BuiltFighters => $b->{fightersBuilt},
            BuiltDefense => $b->{defense} - $origBase->{defense} + $origBase->{builtdefense},
            HullTechLevel => $b->{hulltechlevel},
            EngineTechLevel => $b->{enginetechlevel},
            BeamTechLevel => $b->{beamtechlevel},
            TorpTechLevel => $b->{torptechlevel},
            HullTechUp => $b->{hulltechlevel} - $origBase->{hulltechlevel} + $origBase->{hulltechup},
            EngineTechUp => $b->{enginetechlevel} - $origBase->{enginetechlevel} + $origBase->{enginetechup},
            BeamTechUp => $b->{beamtechlevel} - $origBase->{beamtechlevel} + $origBase->{beamtechup},
            TorpTechUp => $b->{torptechlevel} - $origBase->{torptechlevel} + $origBase->{torptechup},
            Mission => $b->{mission},
            # 0.4.44: target of "send fighters" (12); newly set it goes to all receivers, as in the client
            mktOptional($origBase, Mission1Target => ($b->{mission} == 12 && $origBase->{mission} != 12) ? 0 : $origBase->{mission1target}),
            ShipMission => $b->{yardshipaction},
            TargetShipId => $b->{yardshipid},
            @b,
            ReadyStatus => $origBase->{readystatus});
}

sub mktPackPlanet {
    my $parsedReply = shift;
    my $p = shift;
    my $origPlanet = asearch($parsedReply->{rst}{planets}, 'id', $p->{id});
    die "ERROR: planet $p->{id} is not in $opt_rst; fetch the turn again. No turn file written.\n" unless defined($origPlanet);   # 0.4.43
    #print ("ID: $p->{id} Supplies: $p->{supplies} SuppliesSold: $p->{suppliesSold}\n");
    mktPack("Planet".$p->{id},
            Id => $p->{id},
            FriendlyCode => $p->{fcode},
            Mines => $p->{mines},
            Factories => $p->{factories},
            Defense => $p->{defense},
            TargetMines => $origPlanet->{targetmines},
            TargetFactories => $origPlanet->{targetfactories},
            TargetDefense => $origPlanet->{targetdefense},
            BuiltMines => $p->{mines} - $origPlanet->{mines} + $origPlanet->{builtmines},
            BuiltFactories => $p->{factories} - $origPlanet->{factories} + $origPlanet->{builtfactories},
            BuiltDefense => $p->{defense} - $origPlanet->{defense} + $origPlanet->{builtdefense},
            MegaCredits => $p->{money},
            Supplies => $p->{supplies},
            SuppliesSold => $p->{suppliesSold},
            Neutronium => $p->{neutronium},
            Molybdenum => $p->{molybdenum},
            Duranium => $p->{duranium},
            Tritanium => $p->{tritanium},
            Clans => $p->{clans},
            ColonistTaxRate => $p->{colonisttaxrate},
            NativeTaxRate => $p->{nativetaxrate},
            BuildingStarbase => ($p->{buildbase} ? "true" : "false"),
            NativeHappyChange => $origPlanet->{nativehappychange},  # let's hope the host calculates this anew.
            ColHappyChange => $origPlanet->{colhappychange},
            ColChange => $origPlanet->{colchange},
            ReadyStatus => $origPlanet->{readystatus},
            # 0.4.44: the planets.nu client sends these with every planet of every race;
            # VPA64 cannot change them, so they go back as they came
            mktOptional($origPlanet,
                        PodHullId => $origPlanet->{podhullid},
                        PodCargo => $origPlanet->{podcargo},
                        PodSpeed => $origPlanet->{podspeed},
                        NativeClans => $origPlanet->{nativeclans},
                        TargetX => $origPlanet->{targetx},
                        TargetY => $origPlanet->{targety},
                        DevelopmentLevel => $origPlanet->{developmentlevel}));
}

# 0.4.44: fields of the planets.nu client which VPA64 does not know (Name => value).
# One that is missing (or null) in the loaded turn is left out, as before 0.4.44.
sub mktOptional {
    my $orig = shift;
    my @result;
    while (@_) {
        my $key = shift;
        my $value = shift;
        push @result, $key => $value if defined($orig->{lc($key)}) && defined($value);
    }
    @result;
}

sub mktPackShip {
    my $parsedReply = shift;
    my $s = shift;
    my $origShip = asearch($parsedReply->{rst}{ships}, 'id', $s->{id});
    die "ERROR: ship $s->{id} is not in $opt_rst; fetch the turn again. No turn file written.\n" unless defined($origShip);   # 0.4.43

    # Name: Nu allows names >20 chars, so try to keep the original name
    my $name;
    if (substr($s->{name} . (' 'x20), 0, 20) eq substr($origShip->{name}, 0, 20)) {
        $name = $origShip->{name};
    } else {
        $name = $s->{name};
    }

    # Mission: undo remapping
    # Adddition for new VPA V3.81 client (30th Anniversary)
    # Mission 6=tow No Cash Transfer in VPA uses Original!
    my $tmc = 0;    
    my $m = $s->{mission} - 1;
    my $hack900 = ($m >= 900);
    my $towidOrig = $s->{towid};
    if ($m >= 900) {
      $m -= 900;      
      if ($m == 6) {
        $tmc = $origShip->{transfermegacredits}; #get cash original transfer fom NU-rst
        print "WARNING VPA 3.81 feature: Ship: $s->{id} transfer megacredits: $tmc from NU-rst (Tow Mission)\n";
      } else {
        $tmc = $s->{towid}; #get cash from Extended Mission
        $s->{towid} = 0;    #nescessary?
        print "VPA 3.81 feature: Ship: $s->{id} MC: $s->{money} unload MC: $tmc to " . (!$s->{unloadid} && $s->{transferid} ? "ship $s->{transferid}" : $s->{unloadid}) . " by extended mission $m\n";
      }     
    }     
    
    my $t1 = $m==7 ? $s->{intid} : $m==6 ? $s->{towid} : 0;
    my $t2 = 0;
    # VPA64 4.0a8: missions from 15 up carry both targets (I -> Mission1Target, T -> Mission2Target).
    # With the megacredit transfer (+900) the T slot holds the amount; then the
    # second target of an unchanged mission is taken from the Nu data.
    if ($m >= 15) {
        $t1 = $s->{intid};
        if (!$hack900) {
            $t2 = $towidOrig;
        } elsif ($m == $origShip->{mission}) {
            $t2 = $origShip->{mission2target} || 0;
        }
    }

    # Transfer
    my @x;
    my $tma = $origShip->{transferammo};   # Restore original Transfer-Ammo

    # 0.4.43: a transfer to another ship.  VPA64 has no megacredits in it; those
    # set in the planets.nu client come as mission+900 with the amount in towid
    # (see unpPackShips) and the target ship in transferid.  They go back as what
    # they were, a transfer to that ship - before, they were jettisoned.
    my $toShip = 0;                        # target ship, 0 = no transfer to a ship
    my $shipMC = 0;
    if (!mktShipHasTransfer($s, 'unload') && !$s->{unloadid}) {
        my $origToShip = ($origShip->{transfertargettype} || 0) == 2 ? $origShip->{transfertargetid} : 0;
        my $origMC = $origShip->{transfermegacredits} || 0;
        if ($hack900 && $tmc > 0) {
            if ($s->{transferid}) {
                $toShip = $s->{transferid};
            } elsif ($origToShip && $tmc == $origMC) {
                $toShip = $origToShip;     # the other cargo was taken back in VPA64, the megacredits not
            }
            $shipMC = $tmc if $toShip;
        } else {
            $toShip = $s->{transferid} if mktShipHasTransfer($s, 'transfer');
            if ($origToShip && $s->{transferid} == $origToShip) {
                # Not visible in VPA64: the original value.  But if it was visible
                # (+900) and is not there any more, it was taken back on board.
                my $visible = $parsedReply->{rst}{settings}{directtransfermc} && $origShip->{mission} != 6 && $m != 6;
                $shipMC = $origMC unless $visible;
                $toShip = $origToShip if $shipMC > 0 || ($tma || 0) > 0;
            }
        }
    }

    # 0.4.44: megacredits for a planet (or jettisoned) set in the planets.nu client
    # which VPA64 cannot show: with a tow mission the T slot holds the towed ship, so
    # there is no mission+900 (see unpPackShips).  The ship's money is already without
    # them.  They stay in the order, or go back on board if the order went elsewhere -
    # before, they went out as 0.
    my $unloadId = $s->{unloadid};
    my $backMC = 0;
    my $origType = $origShip->{transfertargettype} || 0;
    if (($origType == 1 || $origType == 3) && ($origShip->{transfermegacredits} || 0) > 0
        && ($origShip->{mission} == 6 || !$parsedReply->{rst}{settings}{directtransfermc})
        && !($hack900 && $m == 6)) {
        my $origMC = $origShip->{transfermegacredits};
        my $origId = $origType == 1 ? $origShip->{transfertargetid} : 0;
        my $unload = mktShipHasTransfer($s, 'unload') || $tmc > 0;
        # new transfer to a ship made in VPA64, nothing else for the planet: it replaces the old order
        $toShip = $s->{transferid} if !$unload && mktShipHasTransfer($s, 'transfer');
        if ($toShip || ($unload && $unloadId != $origId)) {
            $backMC = $origMC;
            print "WARNING: Ship $s->{id}: $origMC megacredits set for transfer in the web client stay on board, the transfer has a new target\n";
        } else {
            $tmc += $origMC;
            $unloadId = $origId;
            print "Ship $s->{id}: $origMC megacredits set for transfer in the web client are kept\n";
        }
    }

    if (!$toShip && ((mktShipHasTransfer($s, 'unload')) || ($tmc > 0))) {
        if (mktShipHasTransfer($s, 'transfer')) {
            print "WARNING: ship $s->{id} has unload and transfer order at the same time, transfer was ignored\n";
        }
        my $TType;
        if ($unloadId == 0) { $TType = 3; } else { $TType = 1; }
        @x = (TransferNeutronium => $s->{unloadneutronium},
              TransferDuranium => $s->{unloadduranium},
              TransferTritanium => $s->{unloadtritanium},
              TransferMolybdenum => $s->{unloadmolybdenum},
              TransferMegaCredits => $tmc,
              TransferSupplies => $s->{unloadsupplies},
              TransferClans => $s->{unloadclans},
              TransferAmmo => $tma,
              TransferTargetId => $unloadId,
              TransferTargetType => $TType);
    } elsif ($toShip) {
        @x = (TransferNeutronium => $s->{transferneutronium},
              TransferDuranium => $s->{transferduranium},
              TransferTritanium => $s->{transfertritanium},
              TransferMolybdenum => $s->{transfermolybdenum},
              TransferMegaCredits => $shipMC,
              TransferSupplies => $s->{transfersupplies},
              TransferClans => $s->{transferclans},
              TransferAmmo => $tma,
              TransferTargetId => $toShip,
              TransferTargetType => 2);
    } else {
        @x = (TransferNeutronium => 0,
              TransferDuranium => 0,
              TransferTritanium => 0,
              TransferMolybdenum => 0,
              TransferMegaCredits => 0,
              TransferSupplies => 0,
              TransferClans => 0,
              TransferAmmo => 0,
              TransferTargetId => 0,
              TransferTargetType => 0);
    }

    my $enemy = 0;
    if ($s->{enemy}) {
        my $enemyId = rstMapRaceToOwner($parsedReply, $s->{enemy});         # 0.4.45
        if (!defined($enemyId)) {
            print "WARNING: ship $s->{id} has a Primary Enemy which is not in the game; ignored.\n";
        } else {
            $enemy = $enemyId;
        }
    }
    
    # Money adjustment
    if ($origShip->{megacredits} >= 65536) {
      print "WARNING VPA handles max 65K cash: Ship: $s->{id} has $origShip->{megacredits} megacredits. Uses NU ammount.\n";
      $s->{money} = $origShip->{megacredits};
    }
    $s->{money} += $backMC;                 # 0.4.44

    mktPack("Ship".$s->{id},
            Id => $s->{id},
            Name => $name,
            Neutronium => $s->{neutronium},
            Duranium => $s->{duranium},
            Tritanium => $s->{tritanium},
            Molybdenum => $s->{molybdenum},
            MegaCredits => $s->{money},
            Supplies => $s->{supplies},
            Clans => $s->{clans},
            Ammo => $s->{ammo},
            @x,
            TargetX => ($s->{x} + $s->{dx}) & 65535,
            TargetY => ($s->{y} + $s->{dy}) & 65535,
            FriendlyCode => $s->{fcode},
            Warp => $s->{warp},
            Mission => $m,
            Mission1Target => $t1,
            Mission2Target => $t2,
            # 0.4.44: PodHullId is also the full id of a chunnel target above 999; the
            # server uses it only if its last 3 digits are the friendly code
            mktOptional($origShip, PodHullId => $origShip->{podhullid}, PodCargo => $origShip->{podcargo}),
            Enemy => $enemy,
            Waypoints => "",
            ReadyStatus => $origShip->{readystatus}
           );
}


# Complete flows: create suppliesSold (planet), torpXBuilt, fightersBuilt (base)
sub mktCompleteFlows {
    my $parsedReply = shift;
    my $pShips = shift;
    my $pPlanets = shift;
    my $pBases = shift;

    foreach my $p (@$pPlanets) {
        # No Supplies Changes....         
          # Planet: supplies
          my $origPlanet = asearch($parsedReply->{rst}{planets}, 'id', $p->{id});
          $p->{suppliesSold} = $origPlanet->{supplies} - $p->{supplies} + $origPlanet->{suppliessold};

          # Structures - No Change with NOSUPPLIES
          if (not $parsedReply->{rst}{settings}{nosupplies}) {
            foreach (qw(mines factories defense)) {
                $p->{suppliesSold} -= $p->{$_} - $origPlanet->{$_};
            }
          }
          
          # Ship supplies
          foreach my $s (@$pShips) {
              if ($s->{x} == $p->{x} && $s->{y} == $p->{y}) {
                  my $origShip = asearch($parsedReply->{rst}{ships}, 'id', $s->{id});
                  $p->{suppliesSold} += $origShip->{supplies} - $s->{supplies};
              }
          }        
        
        # Base and orbits: ammo
        my $b = asearch($pBases, 'id', $p->{id});
        if (defined($b)) {
            my $origBase = asearch($parsedReply->{rst}{starbases}, 'planetid', $p->{id});

            # Fighters
            $b->{fightersBuilt} = $b->{fighters} - $origBase->{fighters} + $origBase->{builtfighters};

            # Torps
            foreach (1 .. 11) {          # 0.4.14
                my $stock = unpFindStock($origBase->{id}, $parsedReply, 5, $_);
                $b->{"torp$_"."Built"} = $b->{"torp$_"} - $stock->{amount} + $stock->{builtamount};
            }

            # Ships
            foreach my $s (@$pShips) {
                if ($s->{x} == $p->{x} && $s->{y} == $p->{y}) {
                    my $origShip = asearch($parsedReply->{rst}{ships}, 'id', $s->{id});
                    if ($origShip->{bays} > 0) {
                        $b->{fightersBuilt} += $s->{ammo} - $origShip->{ammo};
                    } elsif ($origShip->{torps} > 0) {
                        $b->{"torp".$origShip->{torpedoid}."Built"} += $s->{ammo} - $origShip->{ammo};
                    }
                }
            }
        }
    }
}

# Complete planets: fill in x,y data
sub mktCompletePlanets {
    my $parsedReply = shift;
    my $pPlanets = shift;
    foreach (@$pPlanets) {
        my $origPlanet = asearch($parsedReply->{rst}{planets}, 'id', $_->{id});
        $_->{x} = $origPlanet->{x};
        $_->{y} = $origPlanet->{y};
    }
}

sub mktLoadShips {
    my $race = shift;
    return mktLoadFile("ship$race.dat", $race, 107,
                       "v2A3v19A20v21",
                       qw(id player fcode warp dx dy x y engine hull beam nbeams nbays torp ammo ntubes mission enemy towid
                          damage crew clans name neutronium tritanium duranium molybdenum supplies
                          unloadneutronium unloadtritanium unloadduranium unloadmolybdenum unloadclans unloadsupplies unloadid
                          transferneutronium transfertritanium transferduranium transfermolybdenum transferclans transfersupplies transferid
                          intid money));
}

sub mktLoadPlanets {
    my $race = shift;
    return mktLoadFile("pdata$race.dat", $race, 85,
                       "v2A3v3V11v9Vv3",
                       qw(player id fcode mines factories defense
                          neutronium tritanium duranium molybdenum
                          clans supplies money
                          groundneutronium groundtritanium groundduranium groundmolybdenum
                          densityneutronium densitytritanium densityduranium densitymolybdenum
                          colonisttaxrate nativetaxrate colonisthappypoints nativehappypoints
                          nativegovernment
                          nativeclans
                          nativeracename temperature buildbase));
}

sub mktLoadBases {
    my $race = shift;
    return mktLoadFile("bdata$race.dat", $race, 156,
                       "v78",
                       qw(id player defense damage
                          enginetechlevel hulltechlevel beamtechlevel torptechlevel
                          engine1 engine2 engine3 engine4 engine5 engine6 engine7 engine8 engine9
                          hull1 hull2 hull3 hull4 hull5 hull6 hull7 hull8 hull9 hull10
                          hull11 hull12 hull13 hull14 hull15 hull16 hull17 hull18 hull19 hull20
                          beam1 beam2 beam3 beam4 beam5 beam6 beam7 beam8 beam9 beam10
                          tube1 tube2 tube3 tube4 tube5 tube6 tube7 tube8 tube9 tube10
                          torp1 torp2 torp3 torp4 torp5 torp6 torp7 torp8 torp9 torp10
                          fighters
                          yardshipid
                          yardshipaction
                          mission
                          buildshiptype
                          buildengineid
                          buildbeamid buildbeamcount
                          buildtorpedoid buildtorpcount
                          zero));
}

# Load a file
sub mktLoadFile {
    my $f = shift;
    my $race = shift;
    my $size = shift;
    my $pattern = shift;
    my @result;

    # Open file, read count
    open FILE, "< $f" or die "$f: $!\n";
    binmode FILE;
    my $h;
    my $skip = 0;
    if (read(FILE, $h, 2) != 2) { die "$f: read error\n" }
    $h = unpack("v", $h);
    for (my $i = 0; $i < $h; ++$i) {
        # Read one item
        my $item;
        if (read(FILE, $item, $size) != $size) { die "$f: read error\n" }

        # Parse item into hash
        my @item = unpack($pattern, $item);
        my $thisResult = {};
        foreach (@_) {
            if (!@item) { die }
            $thisResult->{$_} = shift(@item);
        }
        if (@item) { die }

        # Remember item only if it belongs to our race
        if ($thisResult->{player} == $race) {
            push @result, $thisResult
        } else {
            ++$skip;
        }
    }

    # Validate
    my $j;
    my $i = read(FILE, $j, 11);
    if ($i != 0 && $i != 10) { die "$f: invalid file size\n"; }

    close FILE;
    print "Loaded $f ($h entries, $skip skipped).\n";
    return \@result;
}

# Pack data
sub mktPack {
    my $name = shift;
    my $result = "$name=";
    my $first = 1;
    while (@_) {
        my $key = shift;
        my $value = shift;
        if (!defined($value)) {
            # 0.4.43: never send a part of the orders (was: a warning, the rest was missing)
            die "ERROR: internal error, $name/$key is undefined. No turn file written, nothing sent.\n";
        }
        # 0.4.43: names with '=' and '&' the way the planets.nu client sends them
        if ($key eq 'Name') {
            $value =~ s/=/^^^/g;
            $value =~ s/&/~~~/g;
        }
        if ($value =~ s:[|&]:_:g) {
            print "WARNING: '|' or '&' are not allowed with fragile web apps, replaced with '_' on $name/$key\n";
        }
        $result .= "|||" unless $first;
        $result .= $key;
        $result .= ":::";
        # 0.4.43: URL-encoded like encodeURIComponent of the planets.nu client: before,
        # '+' arrived as a space and '%' broke the order.  This also keeps the UTF-8
        # intact: reading the turn file turned umlauts back into code page 437.
        $result .= httpEncode(cp437ToUtf8(nuFilesCp437() ? $value : latin1ToCp437($value)));   # 0.4.36
        $first = 0;
    }
    $result;
}

sub mktShipHasTransfer {
    my $s = shift;
    my $what = shift;
    return $s->{$what."neutronium"} > 0
      || $s->{$what."tritanium"} > 0
        || $s->{$what."duranium"} > 0
          || $s->{$what."molybdenum"} > 0
            || $s->{$what."clans"} > 0
              || $s->{$what."supplies"} > 0;
}


######################################################################
#
#  State file
#
######################################################################

my %stateValues;
my %stateChanged;

sub stateLoad {
    if (open(STATE, "< c2nu.ini")) {
        while (<STATE>) {
            s/[\r\n]*$//;
            next if /^ *#/;
            next if /^ *$/;
            if (/^(.*?)=(.*)/) {
                my $key = $1;
                my $val = $2;
                $val =~ s|\\(.)|stateUnquote($1)|eg;
                $stateValues{$key} = $val;
                $stateChanged{$key} = 0;
            } else {
                print "WARNING: state file line $. cannot be parsed\n";
            }
        }
        close STATE;
    }
}

sub stateSave {
    # Needed?
    my $needed = 0;
    foreach (keys %stateValues) {
        if ($stateChanged{$_}) {
            # print "Must update state file because '$_' has changed.\n";
            $needed = 1;
            last;
        }
    }
    return if !$needed;
    print "Updating state file...\n";

    # Copy existing file, updating it
    open(OUT, "> c2nu.new") or die "ERROR: cannot create new state file c2nu.new: $!\n";
    if (open(STATE, "< c2nu.ini")) {
        while (<STATE>) {
            s/[\r\n]*$//;
            if (/^ *#/ || /^ *$/) {
                print OUT "$_\n";
            } elsif (/^(.*?)=(.*)/ && $stateChanged{$1}) {
                my $key = $1;
                print OUT "$key=", stateQuote($stateValues{$key}), "\n";
                $stateChanged{$key} = 0;
            } else {
                print OUT "$_\n";
            }
        }
        close STATE;
    }

    # Print missing keys
    foreach (sort keys %stateValues) {
        if ($stateChanged{$_}) {
            print OUT "$_=", stateQuote($stateValues{$_}), "\n";
            $stateChanged{$_} = 0;
        }
    }
    close OUT;

    # Rename files
    unlink "c2nu.bak";
    rename "c2nu.ini", "c2nu.bak";
    rename "c2nu.new", "c2nu.ini" or print "WARNING: cannot rename new state file: $!\n";
}

sub stateSet {
    my $key = shift;
    my $val = shift;
    if (!exists($stateValues{$key}) || $stateValues{$key} ne $val) {
        $stateValues{$key} = $val;
        $stateChanged{$key} = 1;
    }
}

sub stateGet {
    my $key = shift;
    if (exists($stateValues{$key})) {
        $stateValues{$key}
    } else {
        "";
    }
}

sub stateQuote {
    my $x = shift;
    $x =~ s/\\/\\\\/g;
    $x =~ s/\n/\\n/g;
    $x =~ s/\r/\\r/g;
    $x =~ s/\t/\\t/g;
    $x =~ s/\t/\\t/g;
    $x =~ s/"/\\"/g;
    $x;
}

sub stateUnquote {
    my $x = shift;
    if ($x eq 'n') {
        return "\n";
    } elsif ($x eq 't') {
        return "\t";
    } elsif ($x eq 'r') {
        return "\r";
    } else {
        return $x;
    }
}

sub stateCookies {
    my @cookie;
    foreach (sort keys %stateValues) {
        if (/^cookie_(.*)/) {
            push @cookie, "$1=$stateValues{$_}";
        }
    }
    join("; ", @cookie);
}

# Check a received reply for consistency, and remember necessary
# items in state file.
sub stateCheckReply {
    my $parsedReply = shift;
    if (!exists $parsedReply->{rst}) {
        die "ERROR: no result file received\n";
    }
    if (!$parsedReply->{rst}{player}{raceid}) {
        # 0.4.9: say why. A game that is still waiting for players has a map but no player data.
        my $game = $parsedReply->{rst}{game};
        if (ref($game) eq 'HASH' && defined($game->{statusname}) && $game->{statusname} eq 'Joining') {
            my @pl = ref($parsedReply->{rst}{players}) eq 'ARRAY' ? @{$parsedReply->{rst}{players}} : ();
            my $open = grep { ($_->{username} || '') eq 'open' } @pl;
            die "ERROR: game '$game->{name}' has not started yet (status: Joining, "
              . ($open ? "$open of " . scalar(@pl) . " slots still open" : "waiting for the host")
              . ").\n       There is no turn for you to unpack before the first host run.\n";
        }
        die "ERROR: result does not contain player name\n";
    }
    # Since 2012/02/10. the player objects no longer contain savekeys.
    # if ($parsedReply->{rst}{player}{savekey} ne $parsedReply->{savekey}) {
    #     die "ERROR: received two different savekeys\n"
    # }
    stateSet('savekey', $parsedReply->{savekey});
    stateSet('player', $parsedReply->{rst}{player}{raceid});     # user-visible player number ("7 = crystal")
    stateSet('playerid', $parsedReply->{rst}{player}{id});       # internal player Id used for everything
    stateSet('turn', $parsedReply->{rst}{settings}{turn});
}

sub doStatus {
    foreach (sort keys %stateValues) {
        my $v = stateQuote($stateValues{$_});
        print "$_ =\n";
        if (length($v) > 70) {
            print "   ", substr($v, 0, 67), "...\n";
        } else {
            print "   ", $v, "\n";
        }
    }
}

######################################################################
#
#  0.4.32: player profiles from planets.nu (VPA64PLAYERS.INI)
#
######################################################################

# planets.nu 'countryid' - the classic alphabetic country list
# (73 France, 80 Germany, 227 Ukraine, 229 United Kingdom, 230 United States)
our @plCountries; BEGIN { @plCountries = ('',
 'Afghanistan','Albania','Algeria','American Samoa','Andorra','Angola','Anguilla',
 'Antarctica','Antigua and Barbuda','Argentina','Armenia','Aruba','Australia',
 'Austria','Azerbaijan','Bahamas','Bahrain','Bangladesh','Barbados','Belarus',
 'Belgium','Belize','Benin','Bermuda','Bhutan','Bolivia','Bosnia and Herzegovina',
 'Botswana','Bouvet Island','Brazil','British Indian Ocean Territory','Brunei',
 'Bulgaria','Burkina Faso','Burundi','Cambodia','Cameroon','Canada','Cape Verde',
 'Cayman Islands','Central African Republic','Chad','Chile','China',
 'Christmas Island','Cocos Islands','Colombia','Comoros','Congo','Congo (DR)',
 'Cook Islands','Costa Rica','Cote d\'Ivoire','Croatia','Cuba','Cyprus',
 'Czech Republic','Denmark','Djibouti','Dominica','Dominican Republic','Ecuador',
 'Egypt','El Salvador','Equatorial Guinea','Eritrea','Estonia','Ethiopia',
 'Falkland Islands','Faroe Islands','Fiji','Finland','France','French Guiana',
 'French Polynesia','French Southern Territories','Gabon','Gambia','Georgia',
 'Germany','Ghana','Gibraltar','Greece','Greenland','Grenada','Guadeloupe','Guam',
 'Guatemala','Guernsey','Guinea','Guinea-Bissau','Guyana','Haiti',
 'Heard and McDonald Islands','Holy See','Honduras','Hong Kong','Hungary',
 'Iceland','India','Indonesia','Iran','Iraq','Ireland','Isle of Man','Israel',
 'Italy','Jamaica','Japan','Jersey','Jordan','Kazakhstan','Kenya','Kiribati',
 'Korea (North)','Korea (South)','Kuwait','Kyrgyzstan','Laos','Latvia','Lebanon',
 'Lesotho','Liberia','Libya','Liechtenstein','Lithuania','Luxembourg','Macau',
 'Macedonia','Madagascar','Malawi','Malaysia','Maldives','Mali','Malta',
 'Marshall Islands','Martinique','Mauritania','Mauritius','Mayotte','Mexico',
 'Micronesia','Moldova','Monaco','Mongolia','Montenegro','Montserrat','Morocco',
 'Mozambique','Myanmar','Namibia','Nauru','Nepal','Netherlands',
 'Netherlands Antilles','New Caledonia','New Zealand','Nicaragua','Niger',
 'Nigeria','Niue','Norfolk Island','Northern Mariana Islands','Norway','Oman',
 'Pakistan','Palau','Palestinian Territory','Panama','Papua New Guinea',
 'Paraguay','Peru','Philippines','Pitcairn','Poland','Portugal','Puerto Rico',
 'Qatar','Reunion','Romania','Russia','Rwanda','Saint Helena',
 'Saint Kitts and Nevis','Saint Lucia','Saint Pierre and Miquelon',
 'Saint Vincent and the Grenadines','Samoa','San Marino','Sao Tome and Principe',
 'Saudi Arabia','Senegal','Serbia','Seychelles','Sierra Leone','Singapore',
 'Slovakia','Slovenia','Solomon Islands','Somalia','South Africa',
 'South Georgia','Spain','Sri Lanka','Sudan','Suriname','Svalbard and Jan Mayen',
 'Swaziland','Sweden','Switzerland','Syria','Taiwan','Tajikistan','Tanzania',
 'Thailand','Timor-Leste','Togo','Tokelau','Tonga','Trinidad and Tobago',
 'Tunisia','Turkey','Turkmenistan','Turks and Caicos Islands','Tuvalu','Uganda',
 'Ukraine','United Arab Emirates','United Kingdom','United States',
 'US Minor Outlying Islands','Uruguay','Uzbekistan','Vanuatu','Venezuela',
 'Vietnam','Virgin Islands (British)','Virgin Islands (US)','Wallis and Futuna',
 'Western Sahara','Yemen','Zambia','Zimbabwe') }

# main time zone of a country (winter time); several zones as a range
our %plTz; BEGIN { %plTz = (
 'Germany'=>'UTC+1','Austria'=>'UTC+1','Switzerland'=>'UTC+1','France'=>'UTC+1',
 'Belgium'=>'UTC+1','Netherlands'=>'UTC+1','Luxembourg'=>'UTC+1','Italy'=>'UTC+1',
 'Spain'=>'UTC+1','Poland'=>'UTC+1','Czech Republic'=>'UTC+1','Slovakia'=>'UTC+1',
 'Hungary'=>'UTC+1','Slovenia'=>'UTC+1','Croatia'=>'UTC+1','Serbia'=>'UTC+1',
 'Denmark'=>'UTC+1','Sweden'=>'UTC+1','Norway'=>'UTC+1',
 'United Kingdom'=>'UTC+0','Ireland'=>'UTC+0','Portugal'=>'UTC+0','Iceland'=>'UTC+0',
 'Ukraine'=>'UTC+2','Finland'=>'UTC+2','Estonia'=>'UTC+2','Latvia'=>'UTC+2',
 'Lithuania'=>'UTC+2','Greece'=>'UTC+2','Romania'=>'UTC+2','Bulgaria'=>'UTC+2',
 'Israel'=>'UTC+2','Turkey'=>'UTC+3','Belarus'=>'UTC+3','Russia'=>'UTC+2..+12',
 'United States'=>'UTC-5..-10','Canada'=>'UTC-3.5..-8','Mexico'=>'UTC-6',
 'Brazil'=>'UTC-3','Argentina'=>'UTC-3','Chile'=>'UTC-3','Japan'=>'UTC+9',
 'Korea (South)'=>'UTC+9','China'=>'UTC+8','Taiwan'=>'UTC+8','Singapore'=>'UTC+8',
 'India'=>'UTC+5:30','Australia'=>'UTC+8..+10','New Zealand'=>'UTC+12',
 'South Africa'=>'UTC+2') }

sub plGet {
    my $path = shift;
    my $reply = httpCall("GET $path HTTP/1.0\n", "", 1);
    return undef if !$reply || $reply->{STATUS} != 200;      # 0.4.43
    my $r = eval { jsonParse($reply->{BODY}) };
    return (ref($r) eq 'HASH') ? $r : undef;
}

sub plDays {
    # days between two dates "YYYY-MM-DD"
    my ($a, $b) = @_;
    require Time::Local;
    my @x = ($a =~ /^(\d+)-(\d+)-(\d+)/);
    my @y = ($b =~ /^(\d+)-(\d+)-(\d+)/);
    return 0 if @x < 3 || @y < 3 || $x[0] < 1970 || $y[0] < 1970;
    my $ta = Time::Local::timegm(0,0,12,$x[2],$x[1]-1,$x[0]);
    my $tb = Time::Local::timegm(0,0,12,$y[2],$y[1]-1,$y[0]);
    return int(($tb - $ta) / 86400 + 0.5);
}

sub plClean {
    my $s = shift;
    $s = '' if !defined($s);
    $s =~ s/[\r\n;=]/ /g;
    $s =~ s/[^\x20-\x7e]/?/g;
    $s =~ s/^\s+|\s+$//g;
    $s;
}

our $plLastHist;
our ($plAnswers, $plAsked) = (0, 0);       # 0.4.43

# 0.4.33: the games one has played together with another player (both
# histories), oldest first: "gameid,year,state,myrace,myrank,hisrace,hisrank,slots,name"
sub plTogether {
    my ($mine, $his, $skip) = @_;
    my %m;
    foreach my $e (@$mine) { my $id = $e->{gameid} || (ref($e->{game}) eq 'HASH' ? $e->{game}{id} : 0); $m{$id} = $e if $id; }
    my @t;
    foreach my $e (@$his) {
        my $g = ref($e->{game}) eq 'HASH' ? $e->{game} : {};
        my $id = $e->{gameid} || $g->{id} || 0;
        next if !$id || $id == $skip || !exists $m{$id};
        my $me = $m{$id};
        my $gs = $g->{status} || 0;
        my $state = (($me->{status} || 0) == 2) ? 'idropped' : (($e->{status} || 0) == 2) ? 'hedropped' :
                    ($gs == 1 || $gs == 2) ? 'running' : 'finished';
        my $year = substr($me->{datejoined} || $e->{datejoined} || '', 0, 4);
        push @t, [$me->{datejoined} || '', join(',', $id, $year, $state, ($me->{raceid} || 0), ($me->{finishrank} || 0),
                                               ($e->{raceid} || 0), ($e->{finishrank} || 0), ($g->{slots} || 0), plClean($g->{name}))];
    }
    map { $_->[1] } sort { $a->[0] cmp $b->[0] } @t;
}

# 0.4.45: the number of a player in the sections of VPA64: the one of the map; those
# without a place of their own follow from 13 on
sub plKey {
    my ($parsedReply, $id) = @_;
    my $slot = rstMapOwnerToRace($parsedReply, $id);
    my @lost = @{$parsedReply->{_slotLost} || []};
    foreach my $i (0 .. $#lost) { return 13 + $i if $lost[$i] == $id; }
    return $slot || $id;
}

sub plProfile {
    # one player: returns the lines of his section (without the header)
    my ($name, $race, $today) = @_;
    my @l = ("Name = " . plClean($name), "Race = $race");
    my $p = plGet("/account/loadprofile?username=" . httpEscape(cp437ToUtf8($name)));   # 0.4.36
    $plAnswers++ if $p && $p->{success};  # 0.4.43
    if (!$p || !$p->{success} || ref($p->{account}) ne 'HASH' || !$p->{account}{id}) {
        push @l, "Error = no profile";
        return @l;
    }
    my $acc = $p->{account};
    sleep 1;
    my $h = plGet("/account/history?accountid=$acc->{id}");
    my @hist = ($h && ref($h->{history}) eq 'ARRAY') ? @{$h->{history}} : ();
    $plLastHist = \@hist;                # 0.4.33: for the games played together

    my $country = ($acc->{countryid} && $acc->{countryid} < @plCountries) ? $plCountries[$acc->{countryid}] : '';
    my $tz = ($country ne '' && exists $plTz{$country}) ? $plTz{$country} : '';
    my $seen = substr($acc->{lastactivity} || '', 0, 10);
    my $turns = $acc->{turns} || 0;
    my $missed = $acc->{turnsmissed} || 0;
    push @l, "Country = $country", "Tz = $tz",
        "Joined = " . substr($acc->{dateadded} || '', 0, 10),
        "LastSeen = $seen", "Turns = $turns", "Missed = $missed",
        "Title = " . plClean($acc->{_title});

    my ($games, $fin, $drop, $run, $wins, $pod, $psum, $pn) = (0) x 8;
    my ($rg, $rf, $rbest, $rw) = (0) x 4;
    my @glines;
    foreach my $e (sort { ($b->{datejoined} || '') cmp ($a->{datejoined} || '') } @hist) {
        my $g = ref($e->{game}) eq 'HASH' ? $e->{game} : {};
        my $gs = $g->{status} || 0;
        my $rank = $e->{finishrank} || 0;
        my $slots = $g->{slots} || 0;
        my $state;
        $games++;
        if (($e->{status} || 0) == 2) {
            $drop++; $state = 'dropped';
        } elsif ($gs == 1 || $gs == 2) {
            $run++; $state = 'running';
        } elsif ($gs == 3 && $rank > 0) {
            $fin++; $state = 'finished';
            $wins++ if $rank == 1;
            $pod++ if $rank <= 3;
            if ($slots > 1) {
                my $v = 100 * ($slots - $rank) / ($slots - 1);
                $v = 0 if $v < 0;
                $v = 100 if $v > 100;
                $psum += $v; $pn++;
            }
        } else {
            $state = 'ended';
        }
        if (($e->{raceid} || 0) == $race) {
            $rg++;
            if ($state eq 'finished') {
                $rf++;
                $rw++ if $rank == 1;
                $rbest = $rank if $rbest == 0 || $rank < $rbest;
            }
        }
        push @glines, join(',', ($g->{id} || $e->{gameid} || 0), ($e->{raceid} || 0), $state,
                           $rank, $slots, ($g->{turn} || 0), plClean($g->{name}))
            if @glines < 12;
    }
    push @l, "Games = $games", "Finished = $fin", "Dropped = $drop", "Running = $run",
        "Wins = $wins", "Podium = $pod", "AvgPlace = " . ($pn ? int($psum / $pn + 0.5) : 0),
        "RaceGames = $rg", "RaceFinished = $rf", "RaceBest = $rbest", "RaceWins = $rw";

    # stars
    my $exp = $turns < 300 ? 0 : $turns < 1000 ? 1 : $turns < 3000 ? 2 : 3;
    my $skill = 0;
    if ($fin >= 3) {
        $skill += 2 if $pod / $fin >= 0.6;
        $skill += 1 if $pod / $fin >= 0.35 && $pod / $fin < 0.6;
        $skill += 1 if $wins / $fin >= 0.3;
        $skill = 2 if $skill > 2;
    }
    my $mp = $turns ? 100 * $missed / $turns : 0;
    my $unrel = ($mp > 5 || $drop >= 2) ? 1 : 0;
    my $stars = 1 + $exp + $skill - $unrel;
    $stars = 1 if $stars < 1;
    $stars = 5 if $stars > 5;

    # verdict
    my @v;
    push @v, $turns < 300 ? 'Newcomer' : $turns < 1000 ? 'Some experience' : $turns < 3000 ? 'Experienced' : 'Veteran';
    push @v, $mp < 2 ? 'very reliable' : $mp < 5 ? 'reliable' : 'misses turns';
    push @v, "$drop drops" if $drop >= 2;
    my $d = plDays($seen, $today);
    push @v, $d <= 0 ? 'active today' : $d <= 3 ? 'active' : $d <= 10 ? "seen $d days ago" : "inactive $d days";
    push @v, $rf == 0 ? 'new to this race' : $rw > 0 ? 'won with this race' : "this race: best $rbest";
    my $verdict = join(', ', @v);
    $verdict = substr($verdict, 0, 70);
    push @l, "Stars = $stars", "Verdict = $verdict";
    my $i = 0;
    push @l, map { $i++; "G$i = $_" } @glines;
    @l;
}

sub doPlayers {
    my $parsedReply = jsonParse(readFile($opt_rst));
    my $rst = $parsedReply->{rst};
    die "No result in $opt_rst\n" if ref($rst) ne 'HASH';
    my @t = gmtime(time);
    my $today = sprintf("%04d-%02d-%02d", $t[5] + 1900, $t[4] + 1, $t[3]);
    my $nl = "\r\n";
    my @out = ("; VPA64 player profiles from planets.nu - written by c2nu.pl $VERSION players",
               "; public profile data only; update: VPA64 Suite (or perl c2nu.pl players)",
               "[INFO]", "Date = $today", "Game = " . ($rst->{game}{id} || 0), "");
    my $first = 1;
    my (@sec, %hist);
    my $myid = $rst->{player}{id} || 0;
    foreach my $p (sort { $a->{id} <=> $b->{id} } @{$rst->{players} || []}) {
        my $name = defined($p->{username}) ? $p->{username} : '';
        my $race = $p->{raceid} || 0;
        my @l;
        if ($name eq '' || $name =~ /^dead/i) {
            @l = ("Name = " . plClean($name), "Race = $race", "Error = no player");
        } else {
            sleep 1 unless $first;
            $first = 0;
            print "Profile of $name...\n";
            $plLastHist = undef;
            $plAsked++;
            @l = plProfile($name, $race, $today);
            $hist{$p->{id}} = $plLastHist if $plLastHist;
        }
        push @sec, [$p->{id}, \@l];
    }
    # 0.4.43: not one valid answer: an error, the old file stays
    httpFail("no valid answer for any player - VPA64PLAYERS.INI not changed") if $plAsked && !$plAnswers;
    # 0.4.33: the games played together with each of the others
    foreach my $s (@sec) {
        my ($id, $l) = @$s;
        if ($id != $myid && $hist{$id} && $hist{$myid}) {
            my @t = plTogether($hist{$myid}, $hist{$id}, $rst->{game}{id} || 0);
            push @$l, "Together = " . scalar(@t);
            my $i = 0;
            push @$l, map { $i++; "T$i = $_" } @t;
        }
        push @out, "[" . plKey($parsedReply, $id) . "]", @$l, "";       # 0.4.45: was the player id
    }
    open my $f, '>', 'VPA64PLAYERS.INI' or die "Cannot write VPA64PLAYERS.INI: $!\n";
    binmode $f;
    print $f join($nl, @out), $nl;
    close $f;
    print "VPA64PLAYERS.INI written.\n";
}

######################################################################
#
#  HTTP
#
######################################################################

# 0.4.43: end with one line "ERROR: ..." and an exit code that is not 0
sub httpFail {
    my $text = shift;
    $text =~ s/\s*[\r\n]+\s*/ /g;
    $text =~ s/\s+$//;
    STDOUT->flush();
    $! = 0;                                 # else die takes the exit code from it
    $? = 0;
    die "ERROR: $text\n";
}

sub httpErrorText {
    my $r = shift;
    my $e = ref($r) eq 'HASH' ? $r->{error} : undef;
    return "the server refused the request" . (defined($e) && !ref($e) && $e ne '' ? ": $e" : " (no reason given)");
}

# 0.4.43: the JSON object of a reply
sub httpParse {
    my $reply = shift;
    my $r = eval { jsonParse($reply->{BODY}) };
    if (ref($r) ne 'HASH') {
        httpFail("the server answered with HTTP status $reply->{STATUS}") if $reply->{STATUS} != 200;
        httpFail("the answer of the server is not valid (no JSON data)");
    }
    $r;
}

# 0.4.43: the same for queries: HTTP errors and success=false are errors, too
sub httpResult {
    my ($reply, $any) = @_;
    my $r = eval { jsonParse($reply->{BODY}) };
    my $refused = ref($r) eq 'HASH' && exists($r->{success})
        && (!$r->{success} || $r->{success} =~ /^false$/i);
    if ($reply->{STATUS} != 200) {
        httpFail("the server answered with HTTP status $reply->{STATUS}"
                 . ($refused && $r->{error} ? ": $r->{error}" : ""));
    }
    httpFail("the answer of the server is not valid (no JSON data)")
        unless ref($r) eq 'HASH' || ($any && ref($r));
    httpFail(httpErrorText($r)) if $refused;
    $r;
}

# 0.4.43: for what goes along with the orders (messages, diplomacy): an error is
# returned as success=0, so that the caller can go on and keep what was not sent.
# After a network error the others are not tried any more.
our $g_netError;
sub httpTry {
    my @args = @_;
    return { success => 0, error => $g_netError } if defined $g_netError;
    my $reply = eval { httpCall(@args) };
    if (!$reply) {
        $g_netError = $@;
        $g_netError =~ s/^ERROR: //;
        $g_netError =~ s/[\r\n]+/ /g;
        return { success => 0, error => $g_netError };
    }
    my $r = eval { httpParse($reply) };
    return $r if $r;
    (my $e = $@) =~ s/^ERROR: |[\r\n]+//g;
    return { success => 0, error => $e };
}

# 0.4.43: where to: ($tls, $host, $port).  A host name alone means https, also
# when an older version has stored it (api=api.planets.nu).
sub httpTarget {
    my $api = stateGet('api');
    if ($api =~ m|^(https?)://([^/:\s]+)(?::(\d+))?(?:/\S*)?$|i) {
        my $tls = lc($1) eq 'https' ? 1 : 0;
        return ($tls, $2, $3 || ($tls ? 443 : 80));
    } elsif ($api =~ m|^([^/:\s]+):(\d+)/?$|) {
        return ($2 == 443 ? 1 : 0, $1, $2);
    } elsif ($api =~ m|^([^/:\s]+)/?$|) {
        return (1, $1, 443);
    }
    httpFail("invalid server name '$api' (--api=HOST, --api=http://HOST:PORT)");
}

# 0.4.43: open the connection.  https with check of certificate and host name;
# there is no way back to http by itself.
sub httpConnect {
    my ($tls, $host, $port) = @_;
    my $ca;
    if ($tls) {
        my $ok = eval { require IO::Socket::SSL; 1 };
        if (!$ok) {
            my ($why) = split /[\r\n]/, $@;
            httpFail("https needs the Perl modules IO::Socket::SSL and Net::SSLeay, which this Perl does not have "
                     . "(the Perl of the VPA64 Suite, folder 'perl', has them). Nothing was sent. [$why]");
        }
        $ca = eval { require Mozilla::CA; Mozilla::CA::SSL_ca_file() };
    }
    my $end = time() + $CONNECT_LIMIT;
    my $ip = inet_aton($host);
    httpFail("unable to resolve host '$host'") unless defined $ip;
    my $sock = IO::Socket::INET->new(Proto => 'tcp', PeerAddr => inet_ntoa($ip), PeerPort => $port,
                                     Timeout => $CONNECT_LIMIT);
    if (!$sock) {
        my $why = $@ || $!;
        $why =~ s/^IO::Socket::INET: (connect: )?//;
        $why = ($1 == 10061 ? "connection refused" : "error $1") if $why =~ /^(\d+)\s*$/;     # Windows
        httpFail("unable to connect to '$host' port $port (limit $CONNECT_LIMIT s): $why");
    }
    if ($tls) {
        my $left = $end - time();
        $left = 1 if $left < 1;
        my $s = IO::Socket::SSL->start_SSL($sock,
                                           Timeout => $left,
                                           SSL_hostname => $host,                          # SNI
                                           SSL_verify_mode => IO::Socket::SSL::SSL_VERIFY_PEER(),
                                           SSL_verifycn_scheme => 'http',
                                           SSL_verifycn_name => $host,
                                           (defined($ca) && -f $ca ? (SSL_ca_file => $ca) : ()));
        if (!$s) {
            my $why = IO::Socket::SSL::errstr();
            $why = "no answer in time" if time() >= $end;
            httpFail("no secure connection (https) to '$host' (limit $CONNECT_LIMIT s): $why. Nothing was sent.");
        }
        $sock = $s;
    }
    $sock->blocking(0);
    $sock;
}

# 0.4.43: after sysread/syswrite gave undef: is it only "not now"? (1 read, 2 write, 0 a real error)
sub httpWants {
    my $tls = shift;
    if ($tls) {
        no warnings 'once';
        my $e = $IO::Socket::SSL::SSL_ERROR || 0;
        return 1 if $e == IO::Socket::SSL::SSL_WANT_READ();
        return 2 if $e == IO::Socket::SSL::SSL_WANT_WRITE();
        return 0;
    }
    return ($!{EAGAIN} || $!{EWOULDBLOCK} || $!{EINTR} || $! == 10035) ? 3 : 0;
}

sub httpCall {
    # Prepare
    my ($head, $body, $silent) = @_;
    my ($tls, $host, $port) = httpTarget();
    my $keks = stateCookies();
    $head .= "Host: $host\n";
    $head .= "Content-Length: " . length($body) . "\n";
    $head .= "Connection: close\n";
    $head .= "Cookie: $keks\n" if $keks ne '';
    $head .= "Content-Type: application/x-www-form-urlencoded; charset=UTF-8\n" if $body ne '';
    # $head .= "User-Agent: $0\n";
    $head =~ s/\n/\r\n/g;                   # 0.4.43: every line (was: only the first)
    $head .= "\r\n";

    # Socket cruft
    print "Calling server...\n"
        unless $silent;
    my $sock = httpConnect($tls, $host, $port);
    my $sel = IO::Select->new($sock);

    # print "\033[36m$head$body\033[0m\n";

    # Send request.  0.4.43: with time limits; alarm does not work with sockets on
    # Windows, so the socket does not block and select waits.
    my $out = $head . $body;
    my $pos = 0;
    my $want = 2;
    while ($pos < length($out)) {
        if (!($want == 1 ? $sel->can_read($READ_LIMIT) : $sel->can_write($READ_LIMIT))) {
            httpFail("the server '$host' did not take the request (limit $READ_LIMIT s)");
        }
        my $n = syswrite($sock, $out, 16384, $pos);
        if (defined $n) {
            $pos += $n;
            $want = 2;
        } else {
            $want = httpWants($tls) or httpFail("connection to '$host' lost while sending");
        }
    }

    # Read reply
    my $in = '';
    my $headEnd = 0;                        # length of the header with its empty line
    my %reply;
    $want = 1;
    while (1) {
        my $n = sysread($sock, $in, 65536, length($in));
        if (!defined $n) {
            $want = httpWants($tls) or last;                  # connection lost
            # nothing there: wait (TLS data already read by the library was given above)
            if (!($want == 2 ? $sel->can_write($READ_LIMIT) : $sel->can_read($READ_LIMIT))) {
                httpFail("no answer from '$host' for $READ_LIMIT s"
                         . ($head =~ /^POST/ ? " (the request was sent; the server may have carried it out)" : ""));
            }
            next;
        }
        last if $n == 0;
        if (!$headEnd && $in =~ /\r?\n\r?\n/) {
            $headEnd = $+[0];
            foreach (split /\r?\n/, substr($in, 0, $headEnd)) {
                if (m|^HTTP/\d+\.\d+ (\d+)|) {
                    $reply{STATUS} = $1;
                } elsif (m|^set-cookie:\s*(.*?)=(.*?);|i) {
                    $reply{"COOKIE-$1"} = $2;
                } elsif (m|^(.*?):\s*(.*)|) {
                    $reply{lc($1)} = $2;
                } elsif ($_ ne '') {
                    print STDERR "Unable to parse reply line '$_'\n";
                }
            }
        }
        last if $headEnd && exists $reply{'content-length'} && length($in) >= $headEnd + $reply{'content-length'};
    }
    close $sock;
    httpFail("no valid HTTP answer from '$host'") unless $headEnd && defined $reply{STATUS};
    my $replybody = substr($in, $headEnd);
    if (exists $reply{'content-length'}) {
        if (length($replybody) < $reply{'content-length'}) {
            httpFail("connection to '$host' lost: " . length($replybody) . " of $reply{'content-length'} bytes received");
        }
        $replybody = substr($replybody, 0, $reply{'content-length'});
    }

    # Check status
    if ($reply{STATUS} != 200) {
        print STDERR "WARNING: HTTP status is $reply{STATUS}.\n";
    }

    # Body might be compressed; decompress it
    if (exists $reply{'content-encoding'} && lc($reply{'content-encoding'}) eq 'gzip') {
        print "Decompressing result...\n"
            unless $silent;
        # VPA64: decompress with Perl's own IO::Uncompress::Gunzip (part of Perl
        # since 5.10); the external 'gzip' program is only needed if that fails.
        my $unpacked;
        my $ok = eval {
            no warnings 'once';
            require IO::Uncompress::Gunzip;
            IO::Uncompress::Gunzip::gunzip(\$replybody => \$unpacked, MultiStream => 1)
                or die "$IO::Uncompress::Gunzip::GunzipError\n";
            1;
        };
        if ($ok && defined($unpacked)) {
            $replybody = $unpacked;
        } else {
            open TMP, "> c2nu.gz" or die "Cannot open temporary file: $!\n";
            binmode TMP;
            print TMP $replybody;
            close TMP;
            $replybody = "";
            open TMP, "gzip -dc c2nu.gz |" or die "Cannot open gzip: $!\n";
            binmode TMP;
            while (1) {
                my $tmp;
                if (!read(TMP, $tmp, 4096)) { last }
                $replybody .= $tmp;
            }
            close TMP;
        }
    }

    $reply{BODY} = $replybody;
    \%reply;
}

sub httpEscape {
    my $x = shift;
    $x =~ s/([&+%\r\n])/sprintf("%%%02X", ord($1))/eg;
    $x =~ s/ /+/g;
    $x;
}

# 0.4.43: like encodeURIComponent in JavaScript
sub httpEncode {
    my $x = shift;
    $x =~ s/([^A-Za-z0-9\-_.!~*'()])/sprintf("%%%02X", ord($1))/eg;
    $x;
}

sub httpBuildQuery {
    my @list;
    while (@_) {
        my $key = shift @_;
        my $val = shift @_;
        push @list, "$key=" . httpEscape($val);
    }
    join('&', @list);
}

######################################################################
#
#  JSON
#
######################################################################

sub jsonParse {
    my $str = shift;
    pos($str) = 0;
    jsonParse1(\$str);
}


# 0.4.36: VPA64 works in the DOS code page 437 (its keyboard gives it, its fonts
# show it); planets.nu in UTF-8.  Every string of the server is turned into
# code page 437 when the JSON is read; what goes back (orders, names, messages,
# profile names) is turned into UTF-8 again.  Before, Latin-1 was used: umlauts
# showed as other letters in VPA64 and arrived wrong on planets.nu.
our %nuL2C; BEGIN { %nuL2C = (0xA0=>' ', 0xA1=>chr(0xAD), 0xA2=>chr(0x9B), 0xA3=>chr(0x9C), 0xA4=>'?', 0xA5=>chr(0x9D), 0xA6=>'|', 0xA7=>'?', 0xA8=>'"', 0xA9=>'(c)', 0xAA=>chr(0xA6), 0xAB=>chr(0xAE), 0xAC=>chr(0xAA), 0xAD=>'-', 0xAE=>'(R)', 0xAF=>'-', 0xB0=>chr(0xF8), 0xB1=>chr(0xF1), 0xB2=>chr(0xFD), 0xB3=>'3', 0xB4=>"'", 0xB5=>chr(0xE6), 0xB6=>'?', 0xB7=>chr(0xFA), 0xB8=>',', 0xB9=>'1', 0xBA=>chr(0xA7), 0xBB=>chr(0xAF), 0xBC=>chr(0xAC), 0xBD=>chr(0xAB), 0xBE=>'3/4', 0xBF=>chr(0xA8), 0xC0=>'A', 0xC1=>'A', 0xC2=>'A', 0xC3=>'A', 0xC4=>chr(0x8E), 0xC5=>chr(0x8F), 0xC6=>chr(0x92), 0xC7=>chr(0x80), 0xC8=>'E', 0xC9=>chr(0x90), 0xCA=>'E', 0xCB=>'E', 0xCC=>'I', 0xCD=>'I', 0xCE=>'I', 0xCF=>'I', 0xD0=>'D', 0xD1=>chr(0xA5), 0xD2=>'O', 0xD3=>'O', 0xD4=>'O', 0xD5=>'O', 0xD6=>chr(0x99), 0xD7=>'x', 0xD8=>'O', 0xD9=>'U', 0xDA=>'U', 0xDB=>'U', 0xDC=>chr(0x9A), 0xDD=>'Y', 0xDE=>'?', 0xDF=>chr(0xE1), 0xE0=>chr(0x85), 0xE1=>chr(0xA0), 0xE2=>chr(0x83), 0xE3=>'a', 0xE4=>chr(0x84), 0xE5=>chr(0x86), 0xE6=>chr(0x91), 0xE7=>chr(0x87), 0xE8=>chr(0x8A), 0xE9=>chr(0x82), 0xEA=>chr(0x88), 0xEB=>chr(0x89), 0xEC=>chr(0x8D), 0xED=>chr(0xA1), 0xEE=>chr(0x8C), 0xEF=>chr(0x8B), 0xF0=>'d', 0xF1=>chr(0xA4), 0xF2=>chr(0x95), 0xF3=>chr(0xA2), 0xF4=>chr(0x93), 0xF5=>'o', 0xF6=>chr(0x94), 0xF7=>chr(0xF6), 0xF8=>'o', 0xF9=>chr(0x97), 0xFA=>chr(0xA3), 0xFB=>chr(0x96), 0xFC=>chr(0x81), 0xFD=>'y', 0xFE=>'?', 0xFF=>chr(0x98)); }
our %nuC2U; BEGIN { %nuC2U = (0x80=>0x00C7, 0x81=>0x00FC, 0x82=>0x00E9, 0x83=>0x00E2, 0x84=>0x00E4, 0x85=>0x00E0, 0x86=>0x00E5, 0x87=>0x00E7, 0x88=>0x00EA, 0x89=>0x00EB, 0x8A=>0x00E8, 0x8B=>0x00EF, 0x8C=>0x00EE, 0x8D=>0x00EC, 0x8E=>0x00C4, 0x8F=>0x00C5, 0x90=>0x00C9, 0x91=>0x00E6, 0x92=>0x00C6, 0x93=>0x00F4, 0x94=>0x00F6, 0x95=>0x00F2, 0x96=>0x00FB, 0x97=>0x00F9, 0x98=>0x00FF, 0x99=>0x00D6, 0x9A=>0x00DC, 0x9B=>0x00A2, 0x9C=>0x00A3, 0x9D=>0x00A5, 0x9E=>0x20A7, 0x9F=>0x0192, 0xA0=>0x00E1, 0xA1=>0x00ED, 0xA2=>0x00F3, 0xA3=>0x00FA, 0xA4=>0x00F1, 0xA5=>0x00D1, 0xA6=>0x00AA, 0xA7=>0x00BA, 0xA8=>0x00BF, 0xA9=>0x2310, 0xAA=>0x00AC, 0xAB=>0x00BD, 0xAC=>0x00BC, 0xAD=>0x00A1, 0xAE=>0x00AB, 0xAF=>0x00BB, 0xB0=>0x2591, 0xB1=>0x2592, 0xB2=>0x2593, 0xB3=>0x2502, 0xB4=>0x2524, 0xB5=>0x2561, 0xB6=>0x2562, 0xB7=>0x2556, 0xB8=>0x2555, 0xB9=>0x2563, 0xBA=>0x2551, 0xBB=>0x2557, 0xBC=>0x255D, 0xBD=>0x255C, 0xBE=>0x255B, 0xBF=>0x2510, 0xC0=>0x2514, 0xC1=>0x2534, 0xC2=>0x252C, 0xC3=>0x251C, 0xC4=>0x2500, 0xC5=>0x253C, 0xC6=>0x255E, 0xC7=>0x255F, 0xC8=>0x255A, 0xC9=>0x2554, 0xCA=>0x2569, 0xCB=>0x2566, 0xCC=>0x2560, 0xCD=>0x2550, 0xCE=>0x256C, 0xCF=>0x2567, 0xD0=>0x2568, 0xD1=>0x2564, 0xD2=>0x2565, 0xD3=>0x2559, 0xD4=>0x2558, 0xD5=>0x2552, 0xD6=>0x2553, 0xD7=>0x256B, 0xD8=>0x256A, 0xD9=>0x2518, 0xDA=>0x250C, 0xDB=>0x2588, 0xDC=>0x2584, 0xDD=>0x258C, 0xDE=>0x2590, 0xDF=>0x2580, 0xE0=>0x03B1, 0xE1=>0x00DF, 0xE2=>0x0393, 0xE3=>0x03C0, 0xE4=>0x03A3, 0xE5=>0x03C3, 0xE6=>0x00B5, 0xE7=>0x03C4, 0xE8=>0x03A6, 0xE9=>0x0398, 0xEA=>0x03A9, 0xEB=>0x03B4, 0xEC=>0x221E, 0xED=>0x03C6, 0xEE=>0x03B5, 0xEF=>0x2229, 0xF0=>0x2261, 0xF1=>0x00B1, 0xF2=>0x2265, 0xF3=>0x2264, 0xF4=>0x2320, 0xF5=>0x2321, 0xF6=>0x00F7, 0xF7=>0x2248, 0xF8=>0x00B0, 0xF9=>0x2219, 0xFA=>0x00B7, 0xFB=>0x221A, 0xFC=>0x207F, 0xFD=>0x00B2, 0xFE=>0x25A0, 0xFF=>0x00A0); }
sub latin1ToCp437 {
    my $s = shift;
    return $s unless defined $s;
    $s =~ s/([\x80-\xFF])/exists $nuL2C{ord $1} ? $nuL2C{ord $1} : '?'/eg;
    $s;
}
sub cp437ToUtf8 {
    my $s = shift;
    return $s unless defined $s;
    $s =~ s{([\x80-\xFF])}{
        my $u = $nuC2U{ord $1};
        $u < 0x800 ? chr(0xC0 + ($u >> 6)) . chr(0x80 + ($u & 63))
                   : chr(0xE0 + ($u >> 12)) . chr(0x80 + (($u >> 6) & 63)) . chr(0x80 + ($u & 63))
    }eg;
    $s;
}
# 0.4.36: game files written before 0.4.36 hold Latin-1 (their names must be
# read that way once); unpack leaves VPA64CP437.FLG
# 0.4.36: one code point (from \uXXXX or &#NNN;) as UTF-8 bytes
sub nuUniToUtf8 {
    my $c = shift;
    return chr($c) if $c < 0x80;
    return chr(0xC0 | ($c >> 6)) . chr(0x80 | ($c & 63)) if $c < 0x800;
    return chr(0xE0 | ($c >> 12)) . chr(0x80 | (($c >> 6) & 63)) . chr(0x80 | ($c & 63));
}

sub nuFilesCp437 { return -e "VPA64CP437.FLG"; }

sub jsonParse1 {
    my $pstr = shift;
    $$pstr =~ m|\G\s*|sgc;
    if ($$pstr =~ m#\G"(([^\\"]+|\\.)*)"#gc) {
        my $s = $1;
        $s =~ s/\\u([0-9A-Fa-f]{4})/nuUniToUtf8(hex($1))/eg;    # 0.4.36: \u00fc -> UTF-8
        $s =~ s|\\(.)|stateUnquote($1)|eg;
        # Nu data is in UTF-8. Translate what we can to latin-1, because
        # PCC does not handle UTF-8 in game files. Doing it here conveniently
        # handles all places with possible UTF-8, including ship names,
        # messages, and notes.
        # 0.4.36: and on into code page 437 (see latin1ToCp437)
        $s = utf8ToLatin1(nuTypo($s));
        $s =~ s/[\xC4-\xF4][\x80-\xBF]+/?/g;          # what is left of UTF-8: no such letter
        latin1ToCp437($s);
    } elsif ($$pstr =~ m|\G([-+]?\d+\.\d*)|gc) {
        $1;
    } elsif ($$pstr =~ m|\G([-+]?\.\d+)|gc) {
        $1;
    } elsif ($$pstr =~ m|\G([-+]?\d+)|gc) {
        $1;
    } elsif ($$pstr =~ m|\Gtrue\b|gc) {
        1
    } elsif ($$pstr =~ m|\Gfalse\b|gc) {
        0
    } elsif ($$pstr =~ m|\Gnull\b|gc) {
        undef
    } elsif ($$pstr =~ m|\G\{|gc) {
        my $result = {};
        while (1) {
            $$pstr =~ m|\G\s*|sgc;
            if ($$pstr =~ m|\G\}|gc) { last }
            elsif ($$pstr =~ m|\G,|gc) { }
            else {
                my $key = jsonParse1($pstr);
                $$pstr =~ m|\G\s*|sgc;
                if ($$pstr !~ m|\G:|gc) { die "JSON syntax error: expecting ':', got '" . substr($$pstr, pos($$pstr), 20) . "'.\n" }
                my $val = jsonParse1($pstr);
                $result->{$key} = $val;
            }
        }
        $result;
    } elsif ($$pstr =~ m|\G\[|gc) {
        my $result = [];
        while (1) {
            $$pstr =~ m|\G\s*|sgc;
            if ($$pstr =~ m|\G\]|gc) { last }
            elsif ($$pstr =~ m|\G,|gc) { }
            else { push @$result, jsonParse1($pstr) }
        }
        $result;
    } else {
        die "JSON syntax error: expecting element, got '" . substr($$pstr, pos($$pstr), 20) . "'.\n";
    }
}

sub jsonDump {
    my $fd = shift;
    my $tree = shift;
    my $prefix = shift;
    my $indent = "$prefix    ";
    if (ref($tree) eq 'ARRAY') {
        # Array.
        if (@$tree == 0) {
            # Empty
            print $fd "[]";
        } elsif (grep {ref or /\D/} @$tree) {
            # Full form
            print $fd "[\n$indent";
            my $i = 0;
            foreach (@$tree) {
                print $fd ",\n$indent" if $i;
                $i = 1;
                jsonDump($fd, $_, $indent);
            }
            print $fd "\n$prefix]";
        } else {
            # Short form
            print $fd "[";
            my $i = 0;
            foreach (@$tree) {
                if ($i > 20) {
                    print $fd ",\n$indent";
                    $i = 0;
                } else {
                    print $fd "," if $i;
                    ++$i;
                }
                jsonDump($fd, $_, $indent);
            }
            print $fd "]";
        }
    } elsif (ref($tree) eq 'HASH') {
        # Hash
        print $fd "{";
        my $i = 0;
        foreach (sort keys %$tree) {
            print $fd "," if $i;
            $i = 1;
            print $fd "\n$indent\"", stateQuote($_), "\": ";
            jsonDump($fd, $tree->{$_}, $indent);
        }
        print $fd "\n$prefix" if $i;
        print $fd "}";
    } else {
        # scalar
        if (!defined($tree)) {
            print $fd "null";
        } elsif ($tree =~ /^-?\d+$/) {
            print $fd $tree;
        } else {
            print $fd '"', stateQuote($tree), '"';
        }
    }
}

sub jsonFormat {
    my $tree = shift;
    if (ref($tree) eq 'ARRAY') {
        # Array.
        if (@$tree == 0) {
            # Empty
            return "[]";
        } else {
            # Full form
            return "[" . join(',', map{jsonFormat($_)} @$tree) . "]";
        }
    } elsif (ref($tree) eq 'HASH') {
        # Hash
        return "{" . join(',', map{'"'.stateQuote($_).'":'.jsonFormat($tree->{$_})} sort keys %$tree) . "}";
    } else {
        # scalar
        if (!defined($tree)) {
            return "null";
        } elsif ($tree =~ /^-?\d+$/) {
            return $tree;
        } else {
            return '"' . stateQuote($tree) . '"';
        }
    }
}

######################################################################
#
#  Utilities
#
######################################################################

sub getNewest {
    my $k = shift;
    my @keys = sort {$b <=> $a} keys %$k;
    $k->{$keys[0]};
}

sub replicate {
    my $n = shift;
    my @result;
    foreach (1 .. $n) { push @result, @_ }
    @result;
}

sub sequence {
    my $a = shift;
    my $b = shift;
    my @result;
    while ($b > 0) {
        push @result, $a++;
        --$b;
    }
    @result;
}

# Array search: given an array, returns the element which has {$key} = $value
sub asearch {
    my $pArray = shift;
    my $key = shift;
    my $value = shift;
    my $default = shift;
    foreach (@$pArray) {
        if ($_->{$key} == $value) {
            return $_
        }
    }
    return $default;
}

sub utf8ToLatin1 {
    my $s = shift;
    $s =~ s/([\xC0-\xC3])([\x80-\xBF])/chr(((ord($1) & 3) << 6) + (ord($2) & 63))/eg;
    $s;
}

sub latin1ToUtf8 {
    my $s = shift;
    $s =~ s/([\x80-\xFF])/chr(0xC0 + (ord($1) >> 6)) . chr(0x80 + (ord($1) & 63))/eg;
    $s;
}

sub readFile {
    my $f = shift;
    open IN, "< $f" or die "$f: $!\n";
    my $body;
    while (1) {
        my $tmp;
        if (!read(IN, $tmp, 4096)) { last }
        $body .= $tmp;
    }
    close IN;
    $body;
}
#end
