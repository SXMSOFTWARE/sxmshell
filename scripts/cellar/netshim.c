/*
 * SxMcellar: only the computer's own network adapters for Wine.
 *
 * Wine shows a Windows program every network interface Linux has. Docker,
 * virtual machines and VPNs add and remove interfaces of their own (veth*,
 * docker0, br-*, virbr*, tun*, wg* ...), with new hardware addresses each
 * time. A program that ties its unlock to the machine, as FL Studio does,
 * then sees another machine from one start to the next and falls back to
 * its trial. Loaded with LD_PRELOAD into the cellar's Wine, this leaves
 * those interfaces out of the two lists Wine builds its adapters from
 * (if_nameindex and getifaddrs). Connections are not affected: the kernel
 * still routes through every interface.
 *
 * Built on first use with the system C compiler.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>

static const char *const virtual_prefixes[] = {
    "veth", "docker", "br-", "virbr", "vnet", "tun", "tap", "wg", "tailscale", "zt", "lxc", "lxd",
    "podman", "cni", "flannel", "cali", "vboxnet", "vmnet", "ifb", "dummy", "kube", "nordlynx",
    "proton", "ppp", "vxlan", "genev", "sit", "gre", "ip6tnl", "erspan", NULL
};

static int hidden_name(const char *name)
{
    if (!name)
        return 0;
    for (int i = 0; virtual_prefixes[i]; i++)
        if (!strncmp(name, virtual_prefixes[i], strlen(virtual_prefixes[i])))
            return 1;
    return 0;
}

/* ---- if_nameindex: a new list of our own, freed by our if_freenameindex */

typedef struct if_nameindex *(*nameindex_fn)(void);
typedef void (*freenameindex_fn)(struct if_nameindex *);

struct if_nameindex *if_nameindex(void)
{
    static nameindex_fn real;
    static freenameindex_fn real_free;
    if (!real)
        real = (nameindex_fn)dlsym(RTLD_NEXT, "if_nameindex");
    if (!real_free)
        real_free = (freenameindex_fn)dlsym(RTLD_NEXT, "if_freenameindex");
    if (!real || !real_free)
        return NULL;
    struct if_nameindex *all = real();
    if (!all)
        return NULL;
    size_t n = 0;
    while (all[n].if_index || all[n].if_name)
        n++;
    struct if_nameindex *out = calloc(n + 1, sizeof(*out));
    if (!out) {
        real_free(all);
        return NULL;
    }
    size_t k = 0;
    for (size_t i = 0; i < n; i++) {
        if (hidden_name(all[i].if_name))
            continue;
        out[k].if_index = all[i].if_index;
        out[k].if_name = strdup(all[i].if_name ? all[i].if_name : "");
        k++;
    }
    real_free(all);
    return out;
}

void if_freenameindex(struct if_nameindex *list)
{
    if (!list)
        return;
    for (size_t i = 0; list[i].if_index || list[i].if_name; i++)
        free(list[i].if_name);
    free(list);
}

/* ---- getifaddrs: the same list with those entries unlinked. freeifaddrs
 * needs the first entry the C library gave, so that is remembered. */

typedef int (*getifaddrs_fn)(struct ifaddrs **);
typedef void (*freeifaddrs_fn)(struct ifaddrs *);

#define KEEP 64
static struct { struct ifaddrs *shown, *real; } kept[KEEP];
static pthread_mutex_t kept_lock = PTHREAD_MUTEX_INITIALIZER;

int getifaddrs(struct ifaddrs **ifap)
{
    static getifaddrs_fn real;
    static freeifaddrs_fn real_free;
    if (!real)
        real = (getifaddrs_fn)dlsym(RTLD_NEXT, "getifaddrs");
    if (!real_free)
        real_free = (freeifaddrs_fn)dlsym(RTLD_NEXT, "freeifaddrs");
    if (!real || !real_free)
        return -1;
    struct ifaddrs *all = NULL;
    int r = real(&all);
    if (r != 0 || !all) {
        *ifap = all;
        return r;
    }
    struct ifaddrs *head = NULL, **link = &head;
    for (struct ifaddrs *a = all; a; a = a->ifa_next) {
        if (hidden_name(a->ifa_name))
            continue;
        *link = a;
        link = &a->ifa_next;
    }
    *link = NULL;
    if (!head) {
        /* Nothing but virtual interfaces: better all than none. Relink
         * them as the C library made them. */
        real_free(all);
        return real(ifap);
    }
    if (head != all) {
        int slot = -1;
        pthread_mutex_lock(&kept_lock);
        for (int i = 0; i < KEEP; i++)
            if (!kept[i].real) {
                kept[i].real = all;
                kept[i].shown = head;
                slot = i;
                break;
            }
        pthread_mutex_unlock(&kept_lock);
        if (slot < 0) {
            /* Nowhere to remember it: hand out the whole list unchanged
             * rather than lose track of the memory. */
            real_free(all);
            return real(ifap);
        }
    }
    *ifap = head;
    return 0;
}

void freeifaddrs(struct ifaddrs *ifa)
{
    static freeifaddrs_fn real_free;
    if (!real_free)
        real_free = (freeifaddrs_fn)dlsym(RTLD_NEXT, "freeifaddrs");
    if (!real_free || !ifa)
        return;
    struct ifaddrs *real = ifa;
    pthread_mutex_lock(&kept_lock);
    for (int i = 0; i < KEEP; i++)
        if (kept[i].real && kept[i].shown == ifa) {
            real = kept[i].real;
            kept[i].real = kept[i].shown = NULL;
            break;
        }
    pthread_mutex_unlock(&kept_lock);
    real_free(real);
}
