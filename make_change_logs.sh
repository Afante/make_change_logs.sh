#!/bin/bash
# make_change_logs.sh v1.0.0
#
# Run: make_change_logs.sh > CHANGELOG.md
#

split_lines() {
    sed -r 's%([^A-Z ][.]+) ([A-Z])%\1\n\2%g'
}

dispatch_logs() {
    while read -r LINE ; do
        if echo "$LINE" | grep -Eqsi '^(Add|Create)' ; then
            echo "- $LINE" >> $TMPDIR/Added
        elif echo "$LINE" | grep -Eqsi '^(Fix|Change|Correct|Rename|Enhance)' ; then
            echo "- $LINE" >> $TMPDIR/Fixed
        elif echo "$LINE" | grep -Eqsi '^(Remove|Delete)' ; then
            echo "- $LINE" >> $TMPDIR/Removed
        elif echo "$LINE" | grep -Eqsi '^Deprecate' ; then
            echo "- $LINE" >> $TMPDIR/Deprecated
        elif echo "$LINE" | grep -Eqsi '^(Merge |Try|chore:)' ; then
            :
        else
            echo "- $LINE" >> $TMPDIR/Other
        fi
    done
}

print_section() {
    local SECTION
    SECTION="$1"
    if [ -s $TMPDIR/$SECTION ] ; then
        echo "### $SECTION"
        echo
        cat $TMPDIR/$SECTION | sort | uniq
        echo
    fi
}

TMPDIR=`mktemp -d`
trap "rm -r $TMPDIR" EXIT

echo "# Changelog"
echo 
echo "All notable changes to this project will be documented in this file."
echo
echo '> **Note:** This changelog is generated from commit messages by'
echo '> make_change_logs.sh > CHANGELOG.md'
echo '> Do not edit manually; changes belong in commit messages.'

echo
NEXTTAG=
while read THISTAG ; do
    git log $THISTAG..$NEXTTAG --pretty=format:%s > $TMPDIR/LOG

    if [ `grep -E -v '^\s*$' $TMPDIR/LOG | wc -l` -eq 0 ] ; then
        continue
    fi

    : > $TMPDIR/Added
    : > $TMPDIR/Fixed
    : > $TMPDIR/Removed
    : > $TMPDIR/Deprecated
    : > $TMPDIR/Other

    if [ -z "$NEXTTAG" ] ; then
        echo "## [Unreleased]"
    else
        TAGDATE=$( date -d "$( git show -q --date=iso tags/$NEXTTAG | head -n 1 | grep -E '^Date:' | sed -r 's%^Date:\s*%%g')" +'%Y-%m-%d' )
        echo "## $NEXTTAG - $TAGDATE"
    fi
    echo
    
    cat $TMPDIR/LOG | split_lines | dispatch_logs
    
    print_section Added
    print_section Fixed
    print_section Removed
    print_section Deprecated
    print_section Other
    echo
    NEXTTAG=$THISTAG
done < <( (
    echo $(git rev-list --max-parents=0 HEAD)
    git tag | grep -E '^v'
) | tac )
