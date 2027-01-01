#!/usr/bin/env python3
"""A made-up media player on the session bus, for tests and screenshots."""
import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

P = "org.mpris.MediaPlayer2.Player"
START = 42_000_000


class Player(dbus.service.Object):
    playing = True
    data = {
        "org.mpris.MediaPlayer2": {"Identity": "Test player", "CanQuit": False, "CanRaise": False, "HasTrackList": False, "DesktopEntry": "test"},
        P: {"PlaybackStatus": "Playing", "Rate": 1.0, "MinimumRate": 1.0, "MaximumRate": 1.0, "Volume": 0.6, "Position": dbus.Int64(START), "CanGoNext": True,
            "CanGoPrevious": True, "CanPlay": True, "CanPause": True, "CanSeek": True, "CanControl": True,
            "Metadata": dbus.Dictionary({"mpris:trackid": dbus.ObjectPath("/test/1"), "mpris:length": dbus.Int64(185_000_000), "xesam:title": "Paper Lanterns", "xesam:artist": dbus.Array(["The Example Band"], signature="s"), "xesam:album": "Samples"}, signature="sv")},
    }

    @dbus.service.method("org.freedesktop.DBus.Properties", "ss", "v")
    def Get(self, interface, name):
        return self.data[interface][name]

    @dbus.service.method("org.freedesktop.DBus.Properties", "s", "a{sv}")
    def GetAll(self, interface):
        return self.data.get(interface, {})

    @dbus.service.method("org.freedesktop.DBus.Properties", "ssv")
    def Set(self, interface, name, value):
        pass

    @dbus.service.signal("org.freedesktop.DBus.Properties", "sa{sv}as")
    def PropertiesChanged(self, interface, changed, gone):
        pass

    @dbus.service.method(P)
    def PlayPause(self):
        self.playing = not self.playing
        self.data[P]["PlaybackStatus"] = "Playing" if self.playing else "Paused"
        self.PropertiesChanged(P, {"PlaybackStatus": self.data[P]["PlaybackStatus"]}, [])


dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName("org.mpris.MediaPlayer2.test", bus)
Player(bus, "/org/mpris/MediaPlayer2")
GLib.MainLoop().run()
