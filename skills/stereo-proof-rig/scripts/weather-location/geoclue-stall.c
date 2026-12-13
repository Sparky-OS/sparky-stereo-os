/* SPDX-License-Identifier: MIT
 * geoclue-stall.c: preloaded into GeoClue, stops GeoClue with SIGSTOP the first time it is asked to set a client's
 * DesktopId while the file STALL_DIR/arm exists, that is right after GeoClue answered CreateClient; writes
 * STALL_DIR/fired with the time first. Someone else sends SIGCONT. Build: cc -shared -fPIC -o geoclue-stall.so
 * geoclue-stall.c -ldl. GeoClue's generated skeleton sets a property from D-Bus with g_object_set_property().
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static int fired;

void g_object_set_property(void *object, const char *property_name, const void *value)
{
	static void (*real)(void *, const char *, const void *);
	if (!real)
		real = (void (*)(void *, const char *, const void *))dlsym(RTLD_NEXT, "g_object_set_property");
	const char *dir = getenv("STALL_DIR");
	if (!fired && dir && property_name && strcmp(property_name, "desktop-id") == 0) {
		char path[512];
		snprintf(path, sizeof path, "%s/arm", dir);
		if (access(path, F_OK) == 0) {
			fired = 1;
			struct timespec now;
			clock_gettime(CLOCK_REALTIME, &now);
			snprintf(path, sizeof path, "%s/fired", dir);
			FILE *f = fopen(path, "w");
			if (f) {
				fprintf(f, "%ld.%03ld pid %d\n", (long)now.tv_sec, now.tv_nsec / 1000000, (int)getpid());
				fclose(f);
			}
			kill(getpid(), SIGSTOP);
		}
	}
	real(object, property_name, value);
}
