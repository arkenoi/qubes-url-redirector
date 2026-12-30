.PHONY: help setup chrome chromium firefox clean zip xpi xpi-dom0-asks crx desktop terminal-menu install-all rpm deb

# local stuff
VERSION=v3.1.0

# distribution packages
PKG_NAME=qubes-url-redirector
PKG_VERSION=$(patsubst v%,%,${VERSION})
PKG_RELEASE=1
DEB_ARCH=$(shell dpkg --print-architecture 2>/dev/null || echo amd64)
# staging directory prepended to every installation path
DESTDIR=

# used only by the crx target: the private key that determines CHROME_ID
# (it must match the "key" in chrome/manifest.json) and the browser used to pack
CRX_KEY=
CHROMIUM_BIN=chromium-browser
BUILD_D=build

NATIVE_MANIFEST=qvm_open_in_vm.json
NATIVE_BIN=qvm-open-in-vm-we.py

PACKAGES_D=packages
ZIP_D=${PACKAGES_D}/zip

CHROME_ID=lhlnoacbghnakdblgdmkafbcdhglohen
FIREFOX_ID=qubes-url-redirector@arkenoi

CHROME_CRX=${PACKAGES_D}/chrome-${VERSION}.crx
FIREFOX_XPI=${PACKAGES_D}/firefox-${VERSION}.xpi
DOM0_ASKS_XPI=${PACKAGES_D}/firefox-dom0-asks.xpi

# installation dir
QUR_D=/opt/qubes-url-redirector

CHROME_NATIVE_D=/etc/opt/chrome/native-messaging-hosts
CHROME_EXT_D=/usr/share/google-chrome/extensions

CHROMIUM_NATIVE_D=/etc/chromium/native-messaging-hosts
CHROMIUM_EXT_D=/usr/share/chromium/extensions

FIREFOX_NATIVE_D=/usr/lib/mozilla/native-messaging-hosts
FIREFOX_EXT_D=/usr/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}

DESKTOP_D=/usr/share/applications
DESKTOP_FILES=qubes-url-redirector-open-in-dvm.desktop qubes-url-redirector-open-in-qube.desktop
CHOOSER_BIN=qubes-url-chooser
CHOOSER_DESKTOP=qubes-url-redirector-chooser.desktop

# GTK 3 module that adds the "Open Link in ..." entries to the xfce4-terminal link menu
TERMINAL_MODULE=libqur-terminal-menu.so
MODULE_D=/usr/lib/qubes-url-redirector

BIN_D=/usr/bin
SETUP_BIN=qubes-url-redirector-setup

# macro
INSTALL=install -m644
INSTALL_EXE=install -m755

help:
	@echo make help to show this help
	@echo make chrome to install in Chrome
	@echo make chromium to install in Chromium
	@echo make firefox to install in Firefox
	@echo make xpi to build the unsigned Firefox package
	@echo make xpi-dom0-asks to build the variant that leaves the choice of the qube to dom0
	@echo make crx CRX_KEY=/path/to/key.pem to build the Chrome/ium package
	@echo make zip to build the zip packages of both browsers
	@echo make desktop to add the "Open link in ..." entries to the desktop "Open with" menus
	@echo make terminal-menu to add the \"Open Link in ...\" entries to the xfce4-terminal link menu
	@echo make install-all to install everything
	@echo make rpm or make deb to build a distribution package with everything
	@echo make clean to remove file on disk

setup:
	${INSTALL_EXE} -Dt ${DESTDIR}${QUR_D} common/${NATIVE_BIN}

chrome: setup
	${INSTALL} -Dt ${DESTDIR}${CHROME_EXT_D} chrome/${CHROME_ID}.json
	${INSTALL} -t ${DESTDIR}${QUR_D} ${CHROME_CRX}
	${INSTALL} -Dt ${DESTDIR}${CHROME_NATIVE_D} chrome/NativeMessagingHosts/${NATIVE_MANIFEST}

chromium: setup
	${INSTALL} -Dt ${DESTDIR}${CHROMIUM_EXT_D} chrome/${CHROME_ID}.json
	${INSTALL} -t ${DESTDIR}${QUR_D} ${CHROME_CRX}
	${INSTALL} -Dt ${DESTDIR}${CHROMIUM_NATIVE_D} chrome/NativeMessagingHosts/${NATIVE_MANIFEST}

xpi:
	rm -f ${FIREFOX_XPI}
	cd firefox && zip -x @../${ZIP_D}/exclude.lst -qr ../${FIREFOX_XPI} -9 -X .

# for browsers that can't name another qube: see common/js/variant.js. The same
# sources give the same file.
xpi-dom0-asks:
	rm -rf ${BUILD_D} && mkdir -p ${BUILD_D}
	cp -rL firefox ${BUILD_D}/xpi
	sed -i 's/^const QUR_DOM0_ASKS = false;$$/const QUR_DOM0_ASKS = true;/' ${BUILD_D}/xpi/common/js/variant.js
	grep -qx 'const QUR_DOM0_ASKS = true;' ${BUILD_D}/xpi/common/js/variant.js
	find ${BUILD_D}/xpi -exec touch -d @1500000000 {} +
	rm -f ${DOM0_ASKS_XPI}
	cd ${BUILD_D}/xpi && find . -type f | LC_ALL=C sort | TZ=UTC zip -x @../../${ZIP_D}/exclude.lst -q ../../${DOM0_ASKS_XPI} -9 -X -@
	rm -rf ${BUILD_D}

crx: zip
	@test -n "${CRX_KEY}" || { echo "usage: make crx CRX_KEY=/path/to/key.pem"; exit 1; }
	rm -rf ${BUILD_D}
	mkdir -p ${BUILD_D}/chrome
	unzip -q ${ZIP_D}/chrome-latest.zip -d ${BUILD_D}/chrome
	${CHROMIUM_BIN} --no-message-box --pack-extension=${CURDIR}/${BUILD_D}/chrome --pack-extension-key=${CRX_KEY}
	mv ${BUILD_D}/chrome.crx ${CHROME_CRX}
	rm -rf ${BUILD_D}

firefox: setup
	${INSTALL} -D ${FIREFOX_XPI} ${DESTDIR}${FIREFOX_EXT_D}/${FIREFOX_ID}.xpi
	${INSTALL} -Dt ${DESTDIR}${FIREFOX_NATIVE_D} firefox/native-messaging-hosts/${NATIVE_MANIFEST}

desktop:
	${INSTALL} -Dt ${DESTDIR}${DESKTOP_D} $(addprefix desktop/,${DESKTOP_FILES})
	${INSTALL_EXE} -Dt ${DESTDIR}${QUR_D} desktop/${CHOOSER_BIN}
	sed 's|@CHOOSER@|${QUR_D}/${CHOOSER_BIN}|' desktop/${CHOOSER_DESKTOP}.in > ${DESTDIR}${DESKTOP_D}/${CHOOSER_DESKTOP}
	chmod 644 ${DESTDIR}${DESKTOP_D}/${CHOOSER_DESKTOP}
	${INSTALL_EXE} -d ${DESTDIR}${BIN_D}
	sed 's|@CHOOSER@|${QUR_D}/${CHOOSER_BIN}|; s|@MODULE@|${MODULE_D}/${TERMINAL_MODULE}|' desktop/${SETUP_BIN}.in > ${DESTDIR}${BIN_D}/${SETUP_BIN}
	chmod 755 ${DESTDIR}${BIN_D}/${SETUP_BIN}
	test -n "${DESTDIR}" || update-desktop-database ${DESKTOP_D} || true

terminal-menu:
	mkdir -p ${DESTDIR}${MODULE_D}
	${CC} -O2 -Wall -Wextra -shared -fPIC -Wl,--no-as-needed -Wl,-z,defs \
		-o ${DESTDIR}${MODULE_D}/${TERMINAL_MODULE} desktop/xfce4-terminal/qur-terminal-menu.c \
		-l:libgtk-3.so.0 -l:libgobject-2.0.so.0 -l:libglib-2.0.so.0

# everything, e.g. to build a distribution package: make DESTDIR=/staging/dir install-all
install-all: firefox chromium chrome desktop terminal-menu

rpm:
	rm -rf ${BUILD_D}/rpm
	mkdir -p ${BUILD_D}/rpm/SOURCES ${BUILD_D}/rpm/tmp
	tar -czf ${BUILD_D}/rpm/SOURCES/${PKG_NAME}-${PKG_VERSION}.tar.gz \
		--exclude=./.git --exclude=./${BUILD_D} --exclude='*.pem' --exclude='*.rpm' --exclude='*.deb' --exclude='*.zip' \
		--transform 's|^\.|${PKG_NAME}-${PKG_VERSION}|S' .
	rpmbuild -bb --define "_topdir ${CURDIR}/${BUILD_D}/rpm" --define "_tmppath ${CURDIR}/${BUILD_D}/rpm/tmp" \
		--define "pkg_version ${PKG_VERSION}" --define "pkg_release ${PKG_RELEASE}" \
		rpm/${PKG_NAME}.spec
	cp ${BUILD_D}/rpm/RPMS/*/${PKG_NAME}-${PKG_VERSION}-*.rpm ${PACKAGES_D}/
	rm -rf ${BUILD_D}

deb:
	rm -rf ${BUILD_D}/deb
	${MAKE} DESTDIR=${CURDIR}/${BUILD_D}/deb install-all
	mkdir -p ${BUILD_D}/deb/DEBIAN ${BUILD_D}/deb/usr/share/doc/${PKG_NAME}
	sed 's|@VERSION@|${PKG_VERSION}-${PKG_RELEASE}|; s|@ARCH@|${DEB_ARCH}|' deb/control.in > ${BUILD_D}/deb/DEBIAN/control
	${INSTALL_EXE} deb/postinst deb/postrm ${BUILD_D}/deb/DEBIAN/
	${INSTALL} LICENSE ${BUILD_D}/deb/usr/share/doc/${PKG_NAME}/copyright
	${INSTALL} README.md ${BUILD_D}/deb/usr/share/doc/${PKG_NAME}/
	deb/build-deb.sh ${BUILD_D}/deb ${PACKAGES_D}/${PKG_NAME}_${PKG_VERSION}-${PKG_RELEASE}_${DEB_ARCH}.deb
	rm -rf ${BUILD_D}

clean:
	rm -rf ${DESTDIR}${QUR_D}
	rm -f ${DESTDIR}${MODULE_D}/${TERMINAL_MODULE}

	rm -f $(addprefix ${DESTDIR}${DESKTOP_D}/,${DESKTOP_FILES} ${CHOOSER_DESKTOP})
	rm -f ${DESTDIR}${BIN_D}/${SETUP_BIN}
	test -n "${DESTDIR}" || update-desktop-database ${DESKTOP_D} || true

	rm -f ${DESTDIR}${FIREFOX_NATIVE_D}/${NATIVE_MANIFEST}
	rm -f ${DESTDIR}${FIREFOX_EXT_D}/${FIREFOX_ID}.xpi

	rm -f ${DESTDIR}${CHROME_NATIVE_D}/${NATIVE_MANIFEST}
	rm -f ${DESTDIR}${CHROME_EXT_D}/${CHROME_ID}.json

	rm -f ${DESTDIR}${CHROMIUM_NATIVE_D}/${NATIVE_MANIFEST}
	rm -f ${DESTDIR}${CHROMIUM_EXT_D}/${CHROME_ID}.json

zip:
	rm -f ${ZIP_D}/chrome-latest.zip
	rm -f ${ZIP_D}/firefox-latest.zip
	cd chrome && zip -x @../${ZIP_D}/exclude.lst -qr ../${ZIP_D}/chrome-latest.zip -9 -X .
	cd firefox && zip -x @../${ZIP_D}/exclude.lst -qr ../${ZIP_D}/firefox-latest.zip -9 -X .
