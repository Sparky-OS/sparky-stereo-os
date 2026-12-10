// SPDX-License-Identifier: MIT
// Logs every window of a login with its caption, so a row can tell Variety's welcome, privacy notice and Preferences apart.
function ts() { return (Date.now() / 1000).toFixed(3); }
function d(w) { return w ? (w.resourceClass + " caption=" + JSON.stringify(w.caption) + " pid=" + w.pid) : "null"; }
workspace.windowAdded.connect(function (w) { print("WINLOG " + ts() + " ADDED " + d(w)); });
workspace.windowRemoved.connect(function (w) { print("WINLOG " + ts() + " REMOVED " + d(w)); });
