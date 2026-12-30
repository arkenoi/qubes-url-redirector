/*
 * Copyright (C) 2017,2018 Raffaele Florio <raffaeleflorio@protonmail.com>
 *
 * This file is part of qubes-url-redirector.
 *
 * qubes-url-redirector is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * qubes-url-redirector is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with qubes-url-redirector.  If not, see <http://www.gnu.org/licenses/>.
 */

const QUR = (function () {
    "use strict";

    const dep = [
        "settings",
        "whitelist"
    ];

    let readyResolve = null;
    const ready = new Promise(function (resolve) {
        readyResolve = resolve;
    });

    const action = browser.action || browser.browserAction;

    const _QUR = {
        ready,
        /* is there any URL, listed or not, that isn't opened here? */
        isRedirecting () {
            const {settings, whitelist} = _QUR;
            const OPEN_HERE = settings.ACTION.OPEN_HERE;
            const defaultOpenHere = settings.getDefaultAction() === OPEN_HERE;
            const listOpenHere = settings.getListAction() === OPEN_HERE || whitelist.isEmpty();
            return !(defaultOpenHere && listOpenHere);
        },
        fatal (error) {
            console.error(error);
            action.setIcon({path: "common/logo_disabled.png"});
        }
    };

    return new Proxy(_QUR, {
        set (target, prop, value) {
            target[prop] = value;

            const i = dep.indexOf(prop);
            if (i >= 0) {
                dep.splice(i, 1);
            }
            if (dep.length === 0) {
                action.setIcon({path: "common/logo.png"});
                readyResolve(true);
            }

            return true;
        }
    });
}());
