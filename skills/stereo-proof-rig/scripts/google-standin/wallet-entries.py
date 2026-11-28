#!/usr/bin/python3
"""wallet-entries.py: the folders and entry names of the open wallet (kdewallet) through KWallet's D-Bus API; no value."""
from gi.repository import Gio, GLib
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
def call(method, args, reply):
    return bus.call_sync('org.kde.kwalletd6', '/modules/kwalletd6', 'org.kde.KWallet', method, args,
        GLib.VariantType(reply), Gio.DBusCallFlags.NONE, 10000, None).unpack()
handle, = call('open', GLib.Variant('(sxs)', ('kdewallet', 0, 'rig-299')), '(i)')
print('wallet handle', handle)
for folder in call('folderList', GLib.Variant('(is)', (handle, 'rig-299')), '(as)')[0]:
    entries = call('entryList', GLib.Variant('(iss)', (handle, folder, 'rig-299')), '(as)')[0]
    print(f'{folder}: {len(entries)} entries: {sorted(entries)}')
