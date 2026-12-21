#!/bin/env bash

set -euo pipefail

RASCAL_DIR="${1:?Provide the location of Rascal as the first argument}"

# This needs to have the name `rascal`, so `|project://rascal/...|` locations work at runtime
GENERATED_DIR="$(pwd)/compile-output/rascal"

cd "$RASCAL_DIR"

RASCAL_VERSION=$(mvn help:evaluate -Dexpression=project.version -q -DforceStdout)
echo "*** Rascal version under test: $RASCAL_VERSION"

echo "*** Install Rascal"
mvn install -Drascal.compile.skip -Drascal.tutor.skip -DskipTests -Drascal.package.skip

echo "*** Compile Rascal [generate Java code]"
rm -rf "$GENERATED_DIR"/src || true
rm -rf "$GENERATED_DIR"/target || true
java -Xmx4G -jar target/rascal-"$RASCAL_VERSION".jar RascalGenerateSources \
  --generatedDir "$GENERATED_DIR"

echo "*** Copy test resources"
# Copy some resources that are accessed using an absolute path in `ParserGeneratorTests`
GENERATED_PARSERS=src/org/rascalmpl/library/lang/rascal/grammar/tests/generated_parsers
mkdir -p "$GENERATED_DIR"/$GENERATED_PARSERS
cp -R "$RASCAL_DIR"/$GENERATED_PARSERS/* "$GENERATED_DIR"/$GENERATED_PARSERS/.

# Continue in dir with generated sources
cd "$GENERATED_DIR"

echo "*** Update Rascal runtime dependency to version under test"
mvn versions:use-dep-version -q -Dincludes=org.rascalmpl:rascal -DdepVersion="$RASCAL_VERSION" -DprocessProperties

echo "*** Compile Rascal [compile generated Java]"
mvn compile

echo "*** Test Rascal [run compiled tests]"
mvn test
