cmake_minimum_required(VERSION 3.16)

project(nbfc-plasma VERSION 0.2.0 LANGUAGES C CXX)

set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Qml)

# Explicit Qt policies (new behaviour): QTP0001 puts the module's resources
# under /qt/qml/ (on the QML import path), QTP0004 generates an extra qmldir
# for each directory with QML files of the module. Older Qt6 releases do not
# know the qt_policy command; they then keep their default policies (warnings
# only).
if(COMMAND qt_policy)
  qt_policy(SET QTP0001 NEW)
  qt_policy(SET QTP0004 NEW)
endif()

# Determine Qt6's QML import directory relative to the install prefix
# (contains the distro lib arch, e.g. lib/x86_64-linux-gnu/qt6/qml).
execute_process(COMMAND qmake6 -query QT_INSTALL_QML
  OUTPUT_VARIABLE QT6_QML_ABS OUTPUT_STRIP_TRAILING_WHITESPACE)
execute_process(COMMAND qmake6 -query QT_INSTALL_PREFIX
  OUTPUT_VARIABLE QT6_PREFIX_ABS OUTPUT_STRIP_TRAILING_WHITESPACE)
if(QT6_QML_ABS STREQUAL "" OR QT6_PREFIX_ABS STREQUAL "")
  message(FATAL_ERROR "qmake6 not found — install the Qt6 development package")
endif()
string(REPLACE "${QT6_PREFIX_ABS}/" "" QT6_QML_REL "${QT6_QML_ABS}")

qt_add_qml_module(nbfcplasma
  URI org.nbfc.plasma
  # Mirror the target path so qmllint's import path resolves (no warning).
  OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/org/nbfc/plasma"
  VERSION 1.0
  SOURCES
    src/nbfc_client.cpp
    src/nbfc_client.h
    # Vendored nbfc client library (update_nbfc_lib.sh); C sources compile
    # with the C compiler — project() above enables the C language.
    src/nbfc.c
    src/nbfc.h
    src/nxjson.c
    src/nxjson.h
    src/log.h
  QML_FILES
    package/contents/ui/main.qml
    package/contents/ui/FanControl.qml
)

target_include_directories(nbfcplasma PRIVATE src)

# The plugin depends on libnbfcplasma.so at runtime; $ORIGIN as RPATH lets
# the dynamic linker load both libraries from the same directory.
set_target_properties(nbfcplasma nbfcplasmaplugin PROPERTIES INSTALL_RPATH "$ORIGIN")

# qt_add_qml_module does not install the module itself; qmldir and the
# libraries belong in the import directory Qt6 searches.
set(NBFC_QML_DIR ${QT6_QML_REL}/org/nbfc/plasma)

install(TARGETS nbfcplasma nbfcplasmaplugin DESTINATION ${NBFC_QML_DIR})
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/org/nbfc/plasma/qmldir
  DESTINATION ${NBFC_QML_DIR})
install(FILES package/contents/ui/FanControl.qml
  DESTINATION ${NBFC_QML_DIR}/package/contents/ui)

install(FILES package/metadata.json
  DESTINATION share/plasma/plasmoids/org.nbfc.plasma)

# The fan icon ships with the plasmoid package (main.qml loads it relative)
# and is also exposed as a hicolor theme icon ("nbfc") for the widget list.
install(FILES package/contents/images/nbfc.png
  DESTINATION share/plasma/plasmoids/org.nbfc.plasma/contents/images)
install(FILES package/contents/images/nbfc.png
  DESTINATION share/icons/hicolor/256x256/apps)

# KPackage (structure "Plasma/Applet") resolves the mainscript file definition
# "ui/main.qml" against the contents prefix path "contents/", so the plasmoid
# package must expose its QML as contents/ui/ — not package/contents/ui/.
install(FILES package/contents/ui/main.qml package/contents/ui/FanControl.qml
  DESTINATION share/plasma/plasmoids/org.nbfc.plasma/contents/ui)