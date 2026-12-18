#import <MulleUIWindow/MulleUIWindow.h>
#import <MulleUIWindow/UIWindow+Render.h>

#include "../fake-ui-application-glue.inc"


//
// A context that behaves like a retained (opaque) framebuffer: it does not
// need a full clear every frame and it can fill a subregion. Only such a
// context may be redrawn partially.
//
@interface TestRetainedContext : FakeContext
@end


@implementation TestRetainedContext

- (BOOL) needsFramebufferClear
{
   return( NO);
}

- (void) fillRect:(CGRect) rect
         hexColor:(NSUInteger) hexColor
{
   // only needs to exist for -respondsToSelector:
}

@end


//
// A context that wants the whole framebuffer cleared every frame (e.g. the
// first frame, or a transparent window).
//
@interface TestClearingContext : FakeContext
@end


@implementation TestClearingContext

- (BOOL) needsFramebufferClear
{
   return( YES);
}

- (void) fillRect:(CGRect) rect
         hexColor:(NSUInteger) hexColor
{
}

@end


static void   showRect( char *label, CGRect r)
{
   if( CGRectIsNull( r))
      mulle_printf( "%s: null\n", label);
   else
      if( CGRectIsInfinite( r))
         mulle_printf( "%s: infinite\n", label);
      else
         mulle_printf( "%s: (%.0f,%.0f,%.0f,%.0f)\n", label,
                        (double) r.origin.x,
                        (double) r.origin.y,
                        (double) r.size.width,
                        (double) r.size.height);
}


int   main( void)
{
   UIWindow             *window;
   UIView               *contentView;
   UIView               *view;
   UIView               *sub;
   TestRetainedContext  *retained;
   TestClearingContext  *clearing;
   struct CGFrameInfo   frameInfo;
   CGRect               frame;
   CGRect               region;

   frame  = CGRectMake( 0, 0, 640, 480);
   window = [[UIWindow alloc] initWithFrame:frame
                            titleUTF8String:"Test"
                                  styleMask:UIWindowStyleMaskNonRetained & ~UIWindowStylePlanes];

   /*
    * Non-opting window: -setNeedsDisplayInRect: must not accumulate a region.
    */
   [window resetDirtyRect];
   [window setNeedsDisplayInRect:CGRectMake( 10, 10, 20, 20)];
   showRect( "untracked", [window dirtyRect]);

   /*
    * Opt in: the first region covers the whole window, then it accumulates.
    */
   [window setTracksDirtyRects:YES];
   showRect( "enabled", [window dirtyRect]);

   [window resetDirtyRect];
   showRect( "reset", [window dirtyRect]);

   [window setNeedsDisplayInRect:CGRectMake( 10, 10, 20, 20)];
   showRect( "one", [window dirtyRect]);

   [window unionDirtyRect:CGRectMake( 30, 30, 20, 20)];
   showRect( "union", [window dirtyRect]);

   /*
    * A view converts its own bounds to window space and bubbles up.
    */
   contentView = [window contentView];
   view        = [UIView viewWithFrame:CGRectMake( 100, 50, 40, 40)];
   [contentView addSubview:view];

   [window resetDirtyRect];
   [view setNeedsDisplayInRect:CGRectMake( 0, 0, 10, 10)];
   showRect( "view", [window dirtyRect]);

   /*
    * Moving a view dirties the old and the new placement.
    */
   [window resetDirtyRect];
   [view setFrame:CGRectMake( 120, 70, 40, 40)];
   showRect( "moved", [window dirtyRect]);

   /*
    * Hiding a view dirties the area it occupied.
    */
   [window resetDirtyRect];
   [view setHidden:YES];
   showRect( "hidden", [window dirtyRect]);

   /*
    * Adding (and removing) a subview dirties the area it appears in (vanished
    * from). Both happen through the view's own geometry notification.
    */
   sub = [UIView viewWithFrame:CGRectMake( 10, 10, 5, 5)];
   [window resetDirtyRect];
   [contentView addSubview:sub];
   showRect( "added", [window dirtyRect]);

   [window resetDirtyRect];
   [contentView removeFromSubviews:sub];
   showRect( "removed", [window dirtyRect]);

   /*
    * A subview can also invalidate its own bounds explicitly.
    */
   [contentView addSubview:sub];
   [window resetDirtyRect];
   [sub setNeedsDisplayInRect:[sub bounds]];
   showRect( "added-explicit", [window dirtyRect]);

   /*
    * The render region for the frame is the dirty rect, but only when the
    * window is opaque and the context retains its color bits.
    */
   retained = [TestRetainedContext new];
   clearing = [TestClearingContext new];

   memset( &frameInfo, 0, sizeof( frameInfo));
   frameInfo.window.frame = frame;
   frameInfo.alpha        = 1.0;

   [window setOpaque:YES];
   [window resetDirtyRect];
   [window unionDirtyRect:CGRectMake( 5, 6, 7, 8)];
   region = [window renderRegionWithGraphicsContext:retained
                                         frameInfo:&frameInfo];
   showRect( "region", region);

   /*
    * Nothing dirty means nothing to draw.
    */
   [window resetDirtyRect];
   region = [window renderRegionWithGraphicsContext:retained
                                         frameInfo:&frameInfo];
   showRect( "empty", region);

   /*
    * A context that clears every frame forces a full redraw.
    */
   [window unionDirtyRect:CGRectMake( 5, 6, 7, 8)];
   region = [window renderRegionWithGraphicsContext:clearing
                                         frameInfo:&frameInfo];
   showRect( "clearing", region);

   /*
    * A non-opaque window is cleared every frame as well.
    */
   [window setOpaque:NO];
   region = [window renderRegionWithGraphicsContext:retained
                                         frameInfo:&frameInfo];
   showRect( "translucent", region);

   [clearing release];
   [retained release];
   [window release];
   return( 0);
}
