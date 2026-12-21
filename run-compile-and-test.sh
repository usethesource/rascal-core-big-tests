#!/bin/env bash

set -euo pipefail

GENERATED_DIR="${1:-../compiled/rascal}"

RASCAL_VERSION=$(mvn help:evaluate -Dexpression=project.version -q -DforceStdout)
echo "*** Rascal version under test: $RASCAL_VERSION"

echo "*** Install Rascal"
mvn install -Drascal.compile.skip -Drascal.tutor.skip -DskipTests -Drascal.package.skip

echo "*** Clean generated dir"
rm -rf "$GENERATED_DIR"/src || true
rm -rf "$GENERATED_DIR"/target || true

echo "*** Compile Rascal [generate Java code]"
java -Xmx4G -jar target/rascal-"$RASCAL_VERSION".jar RascalGenerateSources \
    --generatedDir "|cwd:///$GENERATED_DIR|"

echo "*** Copy project files"
cp compiled-pom.xml "$GENERATED_DIR"/pom.xml
mkdir -p "$GENERATED_DIR"/META-INF
cp compiled-manifest.mf "$GENERATED_DIR"/META-INF/RASCAL.MF

echo "*** Copy test resources"
GENERATED_PARSERS=src/org/rascalmpl/library/lang/rascal/grammar/tests/generated_parsers
mkdir -p "$GENERATED_DIR"/$GENERATED_PARSERS
cp -R $GENERATED_PARSERS/* "$GENERATED_DIR"/$GENERATED_PARSERS/.

# Continue in dir with generated sources
cd "$GENERATED_DIR" || exit

echo "*** Update Rascal runtime dependency to version under test"
mvn versions:use-dep-version -q -Dincludes=org.rascalmpl:rascal -DdepVersion="$RASCAL_VERSION" -DprocessProperties

echo "*** Compile Rascal [compile generated Java]"
mvn compile

echo "*** Test Rascal [run compiled tests]"
mvn test
