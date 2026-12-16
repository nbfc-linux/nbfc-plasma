#!/bin/sh
# Print the project version; source of truth is the project() line in CMakeLists.txt
grep -oP "(?<=^project\(nbfc-plasma VERSION )[^ )]+" "$(dirname "$0")/CMakeLists.txt"