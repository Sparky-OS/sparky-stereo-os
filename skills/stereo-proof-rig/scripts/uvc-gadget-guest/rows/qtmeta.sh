#!/bin/bash
# Queue row 1155 on the rig: Qt Multimedia's PipeWire audio backend reads the session's "default" metadata. A program that
# lists audio devices parses default.audio.sink; Qt 6.11.2 skipped a member in front of "name" with
# spa_json_next(&it, nullptr), which writes through its second argument (QTBUG-152298, fixed upstream by 5d5bb219c3).
# Red: the program dies with SIGSEGV on qt6-multimedia +stereo3d21; green: it lists the devices on +stereo3d22.
# The value is written with pw-metadata as the person; WirePlumber's own value has only "name" (the control row).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
B=/tmp/qt-audio-probe
mkdir -p "$B/src"
cat >"$B/src/main.cpp" <<'CPP'
// lists the audio outputs through Qt Multimedia, waits for the session's default metadata, then prints the default
#include <QAudioDevice>
#include <QCoreApplication>
#include <QMediaDevices>
#include <QTimer>
#include <cstdio>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    std::printf("audio outputs at start %d\n", int(QMediaDevices::audioOutputs().size()));
    std::fflush(stdout);
    QTimer::singleShot(2000, &app, [&app] {
        std::printf("after 2 s: audio outputs %d, default [%s]\n", int(QMediaDevices::audioOutputs().size()),
                    QMediaDevices::defaultAudioOutput().id().constData());
        app.quit();
    });
    return app.exec();
}
CPP
cat >"$B/src/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.22)
project(qt-audio-probe CXX)
find_package(Qt6 REQUIRED COMPONENTS Core Multimedia)
add_executable(qt-audio-probe main.cpp)
target_link_libraries(qt-audio-probe PRIVATE Qt6::Core Qt6::Multimedia)
CMAKE
cmake -S "$B/src" -B "$B/build" -G Ninja >"$B/cmake.log" 2>&1 && ninja -C "$B/build" >"$B/build.log" 2>&1 ||
	{ tail -n 20 "$B/cmake.log" "$B/build.log"; exit 1; }
chmod -R a+rX "$B"
echo "sink nodes: $(P pw-dump 2>/dev/null | grep -c '"media.class": "Audio/Sink"')"
for value in '{"name":"rig-sink"}' '{"priority":1,"name":"rig-sink"}' '{"props":{"a":1,"b":[1,2]},"name":"rig-sink"}'; do
	P pw-metadata -n default 0 default.audio.sink "$value" Spa:String:JSON >/dev/null 2>&1
	stored=$(P pw-metadata -n default 0 default.audio.sink 2>/dev/null | sed -n "s/.*value:'\([^']*\)'.*/\1/p")
	rc=0
	out=$(P env QT_AUDIO_BACKEND=pipewire timeout 20 "$B/build/qt-audio-probe" 2>&1) || rc=$?
	case $value in '{"name"'*) name=qt-pipewire-metadata-name-only ;; '{"priority"'*) name=qt-pipewire-metadata-number-first ;; *) name=qt-pipewire-metadata-object-first ;; esac
	sig=none
	[ "$rc" -gt 128 ] && sig=SIG$(kill -l $((rc - 128)))
	[ "$rc" = 0 ]
	row "$name" $? "default.audio.sink holds [$stored]; the program ended with $rc (signal $sig): $(echo "$out" | tail -n 2 | tr '\n' ' ' | cut -c1-200)"
	if [ "$rc" -gt 128 ] && [ -z "${traced:-}" ]; then
		# where it died: the installed library's debug symbols from the set's folders, then gdb's backtrace
		v=$(dpkg-query -W -f='${Version}' libqt6multimedia6)
		for d in /sets/*/libqt6multimedia6-dbgsym_"${v}"_amd64.deb; do [ -e "$d" ] && dpkg -i "$d" >/dev/null 2>&1 && break; done
		echo "backtrace ($(dpkg-query -W -f='${Package} ${Version}' libqt6multimedia6-dbgsym 2>/dev/null || echo 'no debug symbols')):"
		P env QT_AUDIO_BACKEND=pipewire gdb -q -batch -ex run -ex bt "$B/build/qt-audio-probe" 2>&1 | grep -E '^#[0-9]' | head -n 6 | cut -c1-200
		traced=1
	fi
done
P pw-metadata -n default -d 0 default.audio.sink >/dev/null 2>&1 || true
