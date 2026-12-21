#!/bin/bash

# via https://github.com/argoproj/argo-helm/blob/main/scripts/renovate-bump-version.sh

depName="${1}"
if [ -z "${depName}" ]; then
  echo "Missing argument 'depName'" >&2
  exit 1
fi

newVersion="${2}"
newDigest="${3:-}"
if [ -z "${newVersion}" ]; then
  if [ -z "${newDigest}" ]; then
    echo "Missing argument 'newVersion' or 'newDigest'" >&2
    exit 1
  fi
  # digest-only updates (e.g. a re-pushed tag) have no new version. For grouped updates, depName lists
  # all dependencies of the group, but newDigest only belongs to the first one, so don't mention the digest.
  newVersion="latest digest"
fi

echo "Changed dep name is: $depName to $newVersion"

depType="${4:-}"
currentVersion="${5:-}"

# The kind test matrix in ci.yaml contains the three latest Kubernetes minor versions. Renovate only updates
# the patch versions of the older two. If the newest version receives a minor update, rotate the list:
# the previous middle version becomes the oldest and the previous newest one becomes the middle version.
if [ "${depName}" = "kindest/node" ]; then
  workflow=".github/workflows/ci.yaml"

  if [ "${depType}" = "k8s-newest" ] && [ -n "${currentVersion}" ] && [ "${currentVersion%.*}" != "${newVersion%.*}" ]; then
    middleVersion=$(grep -A1 "renovate: k8s-version=k8s-middle" "${workflow}" | grep -oE "[0-9]+\.[0-9]+\.[0-9]+")

    echo "Rotating the kind test matrix to: ${middleVersion}, ${currentVersion}, ${newVersion}"

    sed -i -E "/renovate: k8s-version=k8s-oldest/{n;s/[0-9]+\.[0-9]+\.[0-9]+/${middleVersion}/}" "${workflow}"
    sed -i -E "/renovate: k8s-version=k8s-middle/{n;s/[0-9]+\.[0-9]+\.[0-9]+/${currentVersion}/}" "${workflow}"
  fi

  # the workflow isn't part of any chart, so there's no chart version to bump
  exit 0
fi

docker run --rm -v "${PWD}:/root/workspace" ghcr.io/chgl/kube-powertools:v2.7.10@sha256:d045afd834ecd1d5ddac03cd5186ff14b7f1f8a7704ca875f785dd1f74f0956e /root/workspace/.github/renovate-bump-version.sh "${depName}" "${newVersion}"
