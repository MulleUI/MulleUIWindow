#import <MulleUIWindow/MulleUIWindow.h>
#import <MulleUIView/MulleUIView.h>


//
// A UIView subclass, so that we can install a _cacheLayer (which is a
// protected ivar) and verify the render queue composition.
//
@interface CacheView : UIView
@end


@implementation CacheView

- (void) installCacheLayer:(id <UILayer>) layer
{
   [layer retain];
   [_cacheLayer autorelease];
   _cacheLayer = layer;
}

@end


//
// Build the render queue for a view and count the layers. A cached view
// must produce exactly the cache layer and skip its own layers and all
// of its subviews.
//
static NSUInteger   renderQueueCount( UIView *view)
{
   struct mulle_pointerarray      queue;
   struct UIRenderQueueContext    v;
   NSUInteger                     count;

   v.context  = nil;
   v.xform    = CGAffineTransformMakeIdentity();
   v.clipRect = CGRectMake( -INFINITY, -INFINITY, INFINITY, INFINITY);
   v.alpha    = 1.0;

   mulle_pointerarray_init( &queue, 0, NULL);
   [view createRenderQueue:&queue
                   context:&v];
   count = mulle_pointerarray_get_count( &queue);
   mulle_pointerarray_done( &queue);

   return( count);
}


int   main( void)
{
   CacheView   *view;
   UIView      *subview;
   UINullLayer *cacheLayer;

   view    = [CacheView viewWithFrame:CGRectMake( 0.0, 0.0, 100.0, 100.0)];
   subview = [UIView viewWithFrame:CGRectMake( 10.0, 10.0, 20.0, 20.0)];
   [view addSubview:subview];
   [view layout];

   mulle_printf( "uncached: %tu layer(s)\n", renderQueueCount( view));

   cacheLayer = [[UINullLayer alloc] initWithFrame:CGRectMake( 0.0, 0.0, 100.0, 100.0)];
   [view installCacheLayer:cacheLayer];
   [cacheLayer release];

   mulle_printf( "cached: %tu layer(s)\n", renderQueueCount( view));

   return( 0);
}
