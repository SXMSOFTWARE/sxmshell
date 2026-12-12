/*
 * SxMcellar: Wine windows without a bounding shape on XWayland.
 *
 * Wine cuts a shape out of a see-through (layered) window, such as FL
 * Studio's drag images and splash screen. XWayland draws the cut-out parts
 * black, so those windows got black boxes around them. Loaded with
 * LD_PRELOAD into the cellar's Wine, this drops those cut-outs: bounding
 * shapes of more than one rectangle, and bounding masks.
 *
 * An empty shape is how Wine hides a window (an empty window region), and
 * a mask of None or a single rectangle only resets or trims one; those go
 * through, or a hidden window shows up as a white panel. Clip and input
 * shapes always go through.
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

void XShapeCombineMask(Display *dpy, XID win, int kind, int x, int y, XID src, int op)
{
    static mask_fn real;
    if (kind == SHAPE_BOUNDING && src != 0)
        return;
    if (!real)
        real = (mask_fn)dlsym(RTLD_NEXT, "XShapeCombineMask");
    if (real)
        real(dpy, win, kind, x, y, src, op);
}

void XShapeCombineRectangles(Display *dpy, XID win, int kind, int x, int y, void *rects, int n, int op, int order)
{
    static rects_fn real;
    if (kind == SHAPE_BOUNDING && n > 1)
        return;
    if (!real)
        real = (rects_fn)dlsym(RTLD_NEXT, "XShapeCombineRectangles");
    if (real)
        real(dpy, win, kind, x, y, rects, n, op, order);
}
