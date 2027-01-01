# Sourced by build.sh and package.sh. Turns VERSION, such as 1.2.3 or 1.2.3-rc.1, into Xcode settings.
# The build number is the Android version code: major * 10000 + minor * 100 + patch.
VERSION=${VERSION:-0.1.0}
core=${VERSION%%-*}
[[ $core =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Not a version: $VERSION" >&2; exit 2; }
IFS=. read -r major minor patch <<< "$core"
version_settings=("MARKETING_VERSION=$core" "CURRENT_PROJECT_VERSION=$((10#$major * 10000 + 10#$minor * 100 + 10#$patch))")
