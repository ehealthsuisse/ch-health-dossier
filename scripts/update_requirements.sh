#!/bin/sh
# Regenerates input/resources/Requirements-fromNarrative.json from the conformance statements of the pages.
#
# The IG Publisher writes Requirements-fromNarrative.json to the repo root only when the statements of the pages
# differ from the input file, and it does not notice statements that were only removed. Without an input file it
# always writes the file, generated from the pages alone. So this script
#   1. removes the input file and builds the IG: the publisher writes the file to the root,
#   2. replaces the actor key extension (see below) and moves the file to input/resources/ (never edit it by hand),
#   3. builds the IG again with it, which must not write a new file (the result is reproducible).
#
# Actor key: the publisher writes the key of each actor in the R6 cross-version extension
# http://hl7.org/fhir/6.0/StructureDefinition/extension-Requirements.actor.key, which the validator rejects in an
# R4 IG ("invalid Version '6.0'"), see https://github.com/HL7/fhir-ig-publisher/issues/1449. The tools extension
# requirements-actorkey carries the same key (valueId on Requirements.actor) and is read back by the publisher.
#
# usage: scripts/update_requirements.sh [publisher arguments, e.g. -tx n/a]
# The publisher jar is publisher.jar in the repo root, or $PUBLISHER_JAR.
set -e
cd "$(dirname "$0")/.."
JAR="${PUBLISHER_JAR:-publisher.jar}"
FILE=Requirements-fromNarrative.json
XVER_ACTOR_KEY=http://hl7.org/fhir/6.0/StructureDefinition/extension-Requirements.actor.key
TOOLS_ACTOR_KEY=http://hl7.org/fhir/tools/StructureDefinition/requirements-actorkey

rm -f "$FILE" "input/resources/$FILE"
java -Xms3550m -Xmx3550m -jar "$JAR" -ig ig.ini "$@"
if [ ! -f "$FILE" ]; then
  echo "The IG Publisher did not write $FILE" >&2
  exit 1
fi
sed "s#\"$XVER_ACTOR_KEY\"#\"$TOOLS_ACTOR_KEY\"#g" "$FILE" > "input/resources/$FILE"
rm "$FILE"

java -Xms3550m -Xmx3550m -jar "$JAR" -ig ig.ini "$@"
if [ -f "$FILE" ]; then
  echo "The second build wrote a different $FILE: compare it with input/resources/$FILE" >&2
  exit 1
fi
echo "input/resources/$FILE is up to date, check output/qa.html"
