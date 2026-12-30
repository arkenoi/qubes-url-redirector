/*
 * Copyright (C) 2026 qubes-url-redirector fork contributors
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

/*
 * true: the qube that opens a URL is always chosen in the question of dom0, and
 * the extension offers a single target. It's set by "make xpi-dom0-asks", for
 * browsers that can't name another qube.
 */
const QUR_DOM0_ASKS = false;
