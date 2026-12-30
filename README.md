# qubes-url-redirector v3.1.0
This is a browser extension, aimed to improve surfing security. It's written for Qubes OS using standard WebExtension APIs and it allows you to manage which qube is responsible to open URLs. Obviously redirection happens before any TCP connection is opened. Furthermore, through context menu entries, you can open a specific link in a custom way.

It has a settings page embedded in browser where you customize default behavior and it supports a URL list based on Javascript's RegExp, in this way there is a lot of flexibility to define which URLs are handled differently. Settings page is also accessible through the browser's toolbar button.

This is a fork of [raffaeleflorio/qubes-url-redirector](https://github.com/raffaeleflorio/qubes-url-redirector) with different defaults. It has its own extension IDs (and its own Chrome/ium package key), so it's a distinct add-on from the upstream one.

## Defaults
Out of the box nothing is blocked or redirected and no welcome page is shown:
- **Default action** (URLs that don't match the list): *Open here*.
- **Action for listed URLs**: *Open in a disposable qube*. So the URL list is a **blacklist**, initially empty.

Both actions are configurable (open here, disposable qube, default qube, block only). To get the old whitelist behavior set the action for listed URLs to *Open here* and the default action to something else.

# Screenshots
**Settings**
![settings](https://raw.githubusercontent.com/raffaeleflorio/qubes-url-redirector/master/common/screenshots/settings.png)
**Menus with a default qube setted**<br>
![menus](https://raw.githubusercontent.com/raffaeleflorio/qubes-url-redirector/master/common/screenshots/menus.png)

You can see more screenshots in the `common/screenshots` directory.

# How to install

## Packages (everything at once)
The simplest way is a distribution package, to install in the template:
```
qubes-url-redirector/cloned/repo $ make rpm     # Fedora: packages/qubes-url-redirector-*.rpm
qubes-url-redirector/cloned/repo $ make deb     # Debian: packages/qubes-url-redirector_*.deb
```
```
# dnf install ./qubes-url-redirector-*.rpm
# apt install ./qubes-url-redirector_*.deb
```
The package contains the extension for Firefox, Chromium and Chrome with its native messaging application, the desktop "Open link in ..." handlers, the link chooser and the xfce4-terminal menu module (see below). `make deb` works also on Fedora (without `dpkg-deb` the archive is assembled with `ar` and `tar`); `make rpm` needs `rpmbuild` and `gcc`.

The browsers pick the extension up at their next start. The chooser and the terminal menu are settings of the user, so they are enabled in every qube where you want them with:
```
$ qubes-url-redirector-setup enable
```
`disable` undoes it, `status` shows the current state.

The rest of this section describes the installation without a package.
After the beta there will be a signed rpm package. Now you need to follow these steps.

## Clone the repo
```
$ git clone https://github.com/arkenoi/qubes-url-redirector.git
```

## Check the signatures (it's optional, but strongly recommended):
Every upstream commit (up to v3.0.1_beta) is signed by the original author; the commits of this fork are not. You can get the upstream key [from raffaeleflorio.github.io](https://raffaeleflorio.github.io/resources/pgp.asc) or [from pgp.mit.edu](https://pgp.mit.edu/pks/lookup?op=get&search=0x0deff00a47cf317f). The **fingerprint** is: _6F1B 35D5 4A43 864C 62D3  ACC3 0DEF F00A 47CF 317F_. The fingerprint is also available in multiple keyserver.

Import the key and verify its fingerprint in gpg:
```
$ gpg --import /path/to/the/key
$ gpg -k --fingerprint "Raffaele Florio"
```

To check **every** commit signature:
```
qubes-url-redirector/cloned/repo $ git log --show-signature
```

To limit the check to *a_number* of commits:
```
qubes-url-redirector/cloned/repo $ git log --show-signature -*a_number*
```

## Firefox installation
```
qubes-url-redirector/cloned/repo $ make xpi
qubes-url-redirector/cloned/repo # make firefox
```
The package built by `make xpi` is not signed by Mozilla. It's accepted by Firefox builds that allow unsigned add-ons in the system directories (e.g. the Fedora and Debian ones) or with `xpinstall.signatures.required` set to `false` (ESR, Developer Edition, Nightly). Otherwise load it from `about:debugging`.

## Variant that leaves the choice to dom0
`make xpi-dom0-asks` builds `packages/firefox-dom0-asks.xpi`, for browsers whose qube may not name another one, such as those of [Fata Morgana](https://github.com/arkenoi/fata-morgana). It has a single target: the native application always gets `@default` as `vmname`, and the policy in dom0 has to ask. The entry in the menu of links is *Open in another qube...*.

## Chrome/ium package
The `packages/chrome-*.crx` package is built with `make crx CRX_KEY=/path/to/key.pem`. The key determines the extension ID: with a different key you have to update `CHROME_ID` in the Makefile, the `key` in `chrome/manifest.json`, the name of `chrome/<id>.json` and the origin in `chrome/NativeMessagingHosts/qvm_open_in_vm.json`.

## Chrome installation
`qubes-url-redirector/cloned/repo # make chrome`

## Chromium installation
`qubes-url-redirector/cloned/repo # make chromium`

---

That's all! :D
If you encounter some problems, don't hesitate to contact me!

## Desktop "Open with" entries (optional)
`qubes-url-redirector/cloned/repo # make desktop`

It registers two handlers of `http` and `https` links, independent of the extension and of any browser:
- **Open link in disposable qube**: runs `qvm-open-in-dvm`.
- **Open link in Qube**: runs `qvm-open-in-vm @default`, so the target qube is chosen in the dom0 prompt. It needs an `ask` rule for `qubes.OpenURL` in the dom0 policy (the default one has it).

They are listed wherever an application lets you choose how to open a link ("Open with", "Open link with..."). The default handler of the links isn't changed.

### Link chooser
Most applications don't let you choose: they open the links with the default handler. `make desktop` installs also a chooser that, set as the default handler, asks every time whether to open the link here, in a disposable qube or in another qube:
```
$ /opt/qubes-url-redirector/qubes-url-chooser --set-default
```
The previous default handler is remembered in `~/.config/qubes-url-redirector/browser` and it's the browser used by "Open here". `--unset-default` restores it. On Xfce the chooser becomes also the preferred web browser (`~/.config/xfce4/helpers.rc`), because Xfce opens the links with it rather than with the default handler. The setting is per user, so it has to be done in every qube where you want the chooser.

To install everything only for the current user:
```
$ make desktop QUR_D=~/.local/share/qubes-url-redirector DESKTOP_D=~/.local/share/applications
```

### xfce4-terminal link menu
`qubes-url-redirector/cloned/repo # make terminal-menu`

It builds (only a C compiler is needed, no GTK headers) and installs a small GTK 3 module that adds **Open Link in Disposable Qube** and **Open Link in Qube** to the menu shown by xfce4-terminal when an `http`/`https` link is right clicked. It's inactive in every other application. To install it for the current user: `make terminal-menu MODULE_D=~/.local/lib/qubes-url-redirector`.

The module has to be loaded by GTK. To try it in a single terminal:
```
$ GTK_MODULES=/usr/lib/qubes-url-redirector/libqur-terminal-menu.so xfce4-terminal --disable-server
```
To enable it permanently on Xfce, add its path to the `/Gtk/Modules` property of the `xsettings` channel (a colon separated list).

xfce4-terminal has no plugin interface: the module relies on how the terminal builds that menu (checked with version 1.2.0). If a new version changes it, the entries don't appear.

# Supported browser
- Firefox (Manifest V2, blocking `webRequest`).
- Chrome/ium 111 onwards (Manifest V3, `declarativeNetRequest`).

## Differences in Chrome/ium
Manifest V3 doesn't allow an extension to inspect and block requests with its own code, so settings and URL list are translated into `declarativeNetRequest` rules (see `chrome/backend/dnr.js`). The redirection still happens before any connection is opened. Consequently:
- RegExp entries have to be valid [RE2](https://github.com/google/re2/wiki/Syntax) expressions (no lookaheads or backreferences) with a limited complexity. An unsupported entry is refused when you add it.
- The number of entries is limited by the browser (about 500).
- Only `http`, `https`, `ws` and `wss` URLs are handled.
- A blocked or redirected tab shows the extension page with the URL, as in Firefox, but it's the page that asks to open the URL in the other qube. Reloading it doesn't open the URL again.
- "Open here" in the context menu permits the navigation to the clicked URL, in the new tab, until its load is complete.
- Google's redirection URLs (`/url?...`) aren't unwrapped.

## Schemes compatibility table
| scheme | Firefox | Chrome/ium |
|---|---|---|
| http | supported | supported |
| https | supported | supported |
| ws | supported | supported |
| wss | supported | supported |
| file | not supported | not supported |

# Additional info

## Other software and the system default browser
This extension is also useful with software different than browser. Its policy, in fact, will be respected by every program (e.g. Thunderbird) that opens URLs through a browser (with the add-on installed).
Furthermore every software that uses the system default browser, specified with XDG (or an equivalent standard for default application), doesn't need any configuration.
