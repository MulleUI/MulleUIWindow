#import <MulleUIWindow/MulleUIWindow.h>
#import <MulleUIView/MulleUIView.h>


//
// A UIView subclass, so that we can install/observe the _cacheLayer (a
// protected ivar) and drive the cache lifecycle directly.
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


- (id <UILayer>) cacheLayer
{
   return( _cacheLayer);
}

@end


//
// Build the render queue for a view and count the layers. A cached view
// produces exactly one layer (the cache layer) and skips its own layers
// and its whole subtree.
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

   mulle_printf( "uncached      : %tu layer(s)\n", renderQueueCount( view));

   cacheLayer = [[UINullLayer alloc] initWithFrame:CGRectMake( 0.0, 0.0, 100.0, 100.0)];
   [view installCacheLayer:cacheLayer];

   mulle_printf( "cached        : %tu layer(s)\n", renderQueueCount( view));

   //
   // 1. opacity animation (postLayout): only alpha changes, geometry stays.
   //    The cache survives and the snapshot just gets the new alpha.
   //
   [view setAlpha:0.5];
   mulle_printf( "alpha 0.5     : %tu layer(s), cache alpha %.1f\n",
                  renderQueueCount( view),
                  (double) [cacheLayer alpha]);
   [view setAlpha:1.0];

   //
   // 2. position animation (origin only, same size): the contentRect is
   //    unchanged, so the cache is kept and the snapshot is simply placed
   //    by the layer transform.
   //
   [view setFrame:CGRectMake( 30.0, 30.0, 100.0, 100.0)];
   [view layout];
   mulle_printf( "origin moved  : %tu layer(s), cache %s\n",
                  renderQueueCount( view),
                  [view cacheLayer] ? "kept" : "gone");

   //
   // 3. content animation inside the cache (e.g. a subview moving): the
   //    view's own geometry is unchanged, so the cache is kept and the
   //    moved subview never reaches the queue. It is frozen in the snapshot.
   //
   [subview setFrame:CGRectMake( 40.0, 40.0, 20.0, 20.0)];
   [view layout];
   mulle_printf( "subview moved : %tu layer(s), cache %s\n",
                  renderQueueCount( view),
                  [view cacheLayer] ? "kept" : "gone");

   //
   // 4. frame animation (preLayout): the view's own rect changes, so the
   //    cache is invalidated during layout and the subtree renders again.
   //
   [view setFrame:CGRectMake( 0.0, 0.0, 200.0, 200.0)];
   [view layout];
   mulle_printf( "frame changed : %tu layer(s), cache %s\n",
                  renderQueueCount( view),
                  [view cacheLayer] ? "kept" : "gone");

   [cacheLayer release];

   return( 0);
}
