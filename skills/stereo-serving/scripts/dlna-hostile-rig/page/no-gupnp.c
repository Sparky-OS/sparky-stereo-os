/* no-gupnp (row 888, continuation 4, the page's row Q13): preloaded into the daemon, GUPnP's context manager cannot be made,
 * so the daemon cannot search for televisions and says so; the page must show that line. Nothing else changes.
 * Build: cc -shared -fPIC -O2 -o no-gupnp.so no-gupnp.c */
#include <stddef.h>
#include <stdio.h>

void *gupnp_context_manager_create_full(int uda_version, int family, unsigned short port)
{
    (void)uda_version, (void)family, (void)port;
    fprintf(stderr, "no-gupnp: gupnp_context_manager_create_full refused on purpose\n");
    return NULL;
}
