#!/usr/bin/env bash

# The Windows libraries of .github/dependencies/windows, prebuilt. vcpkg builds them from source,
# the GNU ones through autotools under MSYS2, which took most of an hour; so they are built once
# per list, exported with vcpkg's own toolchain file, attached to a release of VCPKG_BUNDLE_REPO,
# and every machine after that downloads them.
#
# Usage: ./vcpkg-windows.sh fetch - this list's bundle into VCPKG_DIR (gitignored)
#        ./vcpkg-windows.sh build - build this list's bundle and attach it, unless its release is
#                                   there; needs the runner's vcpkg in C:\vcpkg and gh logged in
#
# No-op on non-Windows.

. .cicd-config

if [[ "$OS" != "Windows_NT" ]]; then
    exit 0
fi

set -e

# One line, whatever line ends a checkout gave the list, so every machine names the same bundle
PACKAGES=`grep -v '^#' .github/dependencies/windows | tr -d '\r' | tr '\n' ' '`
BUNDLE=vcpkg-$VCPKG_TRIPLET
ASSET=$BUNDLE.zip
# Named by the list and the triplet: a change to either is another bundle
TAG=$BUNDLE-`echo "$PACKAGES$VCPKG_TRIPLET" | sha256sum | cut -c1-12`

if [[ $1 == "fetch" ]]; then
    if [[ `cat $VCPKG_DIR/.tag 2>/dev/null` == "$TAG" ]]; then
        echo "[vcpkg] Already fetched: $TAG"
        exit 0
    fi
    URL=https://github.com/$VCPKG_BUNDLE_REPO/releases/download/$TAG/$ASSET
    echo "[vcpkg] Downloading $URL"
    mkdir -p 3rd
    # A public repo's asset needs nothing; a private one's only comes through gh, logged in
    if ! curl -fL --retry 3 -o 3rd/$ASSET "$URL" \
        && ! gh release download "$TAG" --repo "$VCPKG_BUNDLE_REPO" --pattern $ASSET --dir 3rd --clobber; then
        rm -f 3rd/$ASSET
        echo "[vcpkg] ERROR: no bundle for this list yet, or a private repo and gh not logged in -" \
            "./vcpkg-windows.sh build makes it, as CI does" >&2
        exit 1
    fi
    # Windows' own tar reads a zip, Git Bash's does not. Unpacked aside, then moved whole, the
    # export's top folder taken off where it has one
    STAGE=3rd/vcpkg-unpacked
    rm -rf $STAGE $VCPKG_DIR
    mkdir -p $STAGE
    /c/Windows/System32/tar.exe -xf 3rd/$ASSET -C $STAGE
    ROOT=$STAGE
    if [[ -d $STAGE/$BUNDLE ]]; then
        ROOT=$STAGE/$BUNDLE
    fi
    mv $ROOT $VCPKG_DIR
    rm -rf $STAGE 3rd/$ASSET
    echo "$TAG" > $VCPKG_DIR/.tag
    echo "[vcpkg] Fetched $TAG into $VCPKG_DIR"
elif [[ $1 == "build" ]]; then
    if gh release view "$TAG" --repo "$VCPKG_BUNDLE_REPO" > /dev/null 2>&1; then
        echo "[vcpkg] $TAG is there already"
        exit 0
    fi
    # The build tools at the target's triplet too: the default host triplet builds each again,
    # debug and release, which was half the hour
    export VCPKG_DEFAULT_HOST_TRIPLET=$VCPKG_TRIPLET
    SPECS=`printf "%s:$VCPKG_TRIPLET " $PACKAGES`
    /c/vcpkg/vcpkg.exe install $SPECS
    mkdir -p 3rd
    /c/vcpkg/vcpkg.exe export $SPECS --zip --output=$BUNDLE --output-dir=3rd
    # Another run building the same list may have attached it first: that one is as good
    if ! gh release create "$TAG" 3rd/$ASSET --repo "$VCPKG_BUNDLE_REPO" --prerelease --title "$TAG" \
        --notes "Windows libraries for ./vcpkg-windows.sh fetch: $PACKAGES"; then
        gh release view "$TAG" --repo "$VCPKG_BUNDLE_REPO" > /dev/null
    fi
    rm -f 3rd/$ASSET
    echo "[vcpkg] Attached $TAG to $VCPKG_BUNDLE_REPO"
else
    echo "Usage: ./vcpkg-windows.sh <fetch|build>"
    exit 1
fi
