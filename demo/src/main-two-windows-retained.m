#define _GNU_SOURCE

#import "import-private.h"


//
// Two windows with views in them, in code: no AppKit, no nib. Each one holds a
// view in its own color, and both are up at the same time - this is the core
// arrangement AppKit produces for its windows (offscreen buffers drawn on the
// main thread, see UIWindowStyleRetainedOnMainThread).
//
// Both windows draw. What this program does not do is make the first window draw
// a *second* time: it renders its offscreen buffer once and then idles, so the
// offscreen framebuffer is never asked for again. Asking for it again is what
// takes the process down - in the AppKit demo (nibapp, twowindows), where a click
// on a control of the first window is the one that does it:
//
//    nibapp: MulleCG/src/CGContext+Render.m:158:
//    -[CGContext(Render) beginRender:]: Assertion `_renderFramebuffer' failed.
//
// For that second offscreen render, the following were tried here and none of
// them reached the renderer: a didSwapBuffersCallback that changes the view (it
// is never called), a willRenderFrameCallback that sets -setNeedsDisplay (the
// offscreen buffer still renders once), and a thread that does the same. So,
// with only the core, two windows are up but the assert is not reached - the
// click of the AppKit demo is what gets there.
//
#define STYLEMASK   (UIWindowStyleMaskDefault|UIWindowStyleRetainedOnMainThread)
#define FRAMERATE   30.0


static CGColor   firstColor  = CGColorDataRed;
static CGColor   secondColor = CGColorDataGreen;


static UIWindow   *makeWindow( CGRect frame, char *title, CGColor color)
{
   UIWindow   *window;
   UIView     *view;

   window = [UIWindow windowWithFrame:frame
                      titleUTF8String:title
                            styleMask:STYLEMASK];
   assert( window);

   view = [UIView viewWithFrame:[window bounds]];
   [view setBackgroundColor:color];
   [view setAutoresizingMask:UIViewAutoresizingScaleToFill];
   [[window contentView] addSubview:view];

   [window setFrameRate:FRAMERATE];
   return( window);
}


int   main( int argc, char *argv[])
{
   UIApplication   *app;

   app = [UIApplication sharedInstance];
   {
      [app addWindow:makeWindow( CGRectMake( 0.0, 0.0, 420.0, 420.0),
                                 "first",
                                 firstColor)];
      [app addWindow:makeWindow( CGRectMake( 520.0, 0.0, 300.0, 200.0),
                                 "second",
                                 secondColor)];
   }
   return( [app runApp]);
}
