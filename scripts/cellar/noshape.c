/*
 * SxMcellar: Wine windows without a bounding shape on XWayland.
 *
 * Wine cuts a shape mask out of a see-through (layered) window, such as
 * FL Studio's drag images and splash screen. XWayland draws the cut-out
 * parts black, so those windows got black boxes around them. Loaded with
 * LD_PRELOAD into the cellar's Wine, this drops bounding-shape requests;
 * clip and input shapes go through unchanged.
 *
 * Built on first use with the system C compiler; needs no X headers.
 */
#define _GNU_SOURCE
#include <dlfcn.h>

typedef struct _XDisplay Display;
typedef unsigned long XID;

#define SHAPE_BOUNDING 0

typedef void (*mask_fn)(Display *, XID, int, int, int, XID, int);
typedef void (*rects_fn)(Display *, XID, int, int, int, void *, int, int, int);
typedef void (*region_fn)(Display *, XID, int, int, int, void *, int);
typedef void (*shape_fn)(Display *, XID, int, int, int, XID, int, int);

void XShapeCombineMask(Display *dpy, XID win, int kind, int x, int y, XID src, int op)
{
    static mask_fn real;
    if (kind == SHAPE_BOUNDING)
        return;
    if (!real)
        real = (mask_fn)dlsym(RTLD_NEXT, "XShapeCombineMask");
    if (real)
        real(dpy, win, kind, x, y, src, op);
}

void XShapeCombineRectangles(Display *dpy, XID win, int kind, int x, int y, void *rects, int n, int op, int order)
{
    static rects_fn real;
    if (kind == SHAPE_BOUNDING)
        return;
    if (!real)
        real = (rects_fn)dlsym(RTLD_NEXT, "XShapeCombineRectangles");
    if (real)
        real(dpy, win, kind, x, y, rects, n, op, order);
}

void XShapeCombineRegion(Display *dpy, XID win, int kind, int x, int y, void *region, int op)
{
    static region_fn real;
    if (kind == SHAPE_BOUNDING)
        return;
    if (!real)
        real = (region_fn)dlsym(RTLD_NEXT, "XShapeCombineRegion");
    if (real)
        real(dpy, win, kind, x, y, region, op);
}

void XShapeCombineShape(Display *dpy, XID win, int kind, int x, int y, XID src, int src_kind, int op)
{
    static shape_fn real;
    if (kind == SHAPE_BOUNDING)
        return;
    if (!real)
        real = (shape_fn)dlsym(RTLD_NEXT, "XShapeCombineShape");
    if (real)
        real(dpy, win, kind, x, y, src, src_kind, op);
}
