//
//  UIWindow+UITrackingArea.m
//  MulleUIWindow
//
//  Copyright (c) 2023 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#import "UIWindow+UITrackingArea.h"

#import "import-private.h"

#import "UIView+UITrackingArea.h"
#import "UIView+UIWindow.h"
#import "UITrackingArea.h"
#import "UIWindow+DebugPrivate.h"


@implementation UIMouseTrackingEvent

- (void) updateTrackingArea:(UITrackingArea *) area
                       type:(NSUInteger) type
{
   self->_trackingArea = area;
   self->_type         = type;
}


- (void) updateWithInputEvent:(UIInputEvent *) event
{
   self->_inputState   = event->_inputState;
   self->_location     = CGPointMake( INFINITY, 0);
   self->_locationView = nil;
}


- (UIEventType) eventType
{
   return( UIEventTypeTracking);
}

@end


@implementation UIWindow ( UITrackingArea)

# pragma mark - tracking rects

- (void) addTrackingView:(UIView *) view
{
   assert( view);
   assert( [view isKindOfClass:[UIView class]]);
   assert( [view window] == (id <UIWindow>) self || ! [view window]);

   // adding a view a second time is OK, but it won't stak
   if( _mulle_pointerarray_find( &_trackingViews, view) != mulle_not_found_e)
      return;

   [view retain];
   _mulle_pointerarray_add( &_trackingViews, view);

   [self invalidateQuadTree];
}


- (void) removeTrackingView:(UIView *) view
{
   uintptr_t   i;

   assert( [view isKindOfClass:[UIView class]]);

   i = mulle_pointerarray_find( &_trackingViews, view);
   if( i == mulle_not_found_e)
      return;

   [self invalidateTrackingAreasForView:view];

   mulle_pointerarray_remove_in_range( &_trackingViews, mulle_range_make( i, 1));
   [view autorelease];

   [self invalidateQuadTree];
}


- (BOOL) _hasEnteredAreasForView:(UIView *) view
{
   UITrackingArea   *area;

   // don't want to copy stuff, if there is no entered area
   mulle_pointerarray_for( &_enteredAreas, area)
   {
      if( [area view] == view)
         return( YES);
   }
   return( NO);
}


- (void) _removeEnteredAreasForView:(UIView *) view
{
   UITrackingArea              *area;
   struct mulle_pointerarray   areas;
   unsigned int                n;   

   n = mulle_pointerarray_get_count( &_enteredAreas);

   mulle_pointerarray_init( &areas,
                            n,
                            MulleObjCInstanceGetAllocator( self));

   mulle_pointerarray_for( &_enteredAreas, area)
   {
      // stop those over timers
      [area stopHoverTimerWithWindow:self];
      if( [area view] == view)
         [area autorelease];
      else
         mulle_pointerarray_add( &areas, area);
   }

   mulle_pointerarray_reset( &_enteredAreas);
   mulle_pointerarray_absorb_array( &_enteredAreas, &areas);
   mulle_pointerarray_done( &areas);   
}


- (void) invalidateTrackingAreasForView:(UIView *) view
{
   // TODO: tie tracking areas definitetly to views
   assert( view);

   UIWindowMouseTrackingEventLog( nil, "Invalidate areas of %#@", view);

   if( [self _hasEnteredAreasForView:view])
      [self _removeEnteredAreasForView:view];
}


//
// this will be called when the quadtree gets set up
//
- (void) addTrackingAreasOfView:(UIView *) view
{
   NSUInteger       i;
   NSUInteger       n;
   UITrackingArea   *area;
   CGRect           rect;
   CGRect           converted;

   //
   // if we edit the tracking areas, we forget about these
   //
   assert( ! view || [view isKindOfClass:[UIView class]]);
   assert( [view window] == (id <UIWindow>) self || ! [view window]);

   // do this as a "service" for the UIView
   if( [view needsTrackingAreaUpdate])
   {
      [view updateTrackingAreas];
      [view setNeedsTrackingAreaUpdate:NO];
   }

   n = [view numberOfTrackingAreas];
   for( i = 0; i < n; i++)
   {
      area = [view trackingAreaAtIndex:i];
      rect = [area rect];

      // if the rect is zero sized, there is nothing to track
      if( CGRectGetArea( rect) == 0.0)
      {
         UIWindowMouseTrackingEventLog( nil, "ignored area %#@ with empty rect %s", area, CGRectUTF8String( rect));
         continue;
      }

      converted = [view convertRect:rect
                             toView:nil];

      assert( _quadtree);
      mulle_quadtree_insert( _quadtree, converted, area);
   }
}


- (void) setupQuadtree
{
   CGRect       bounds;
   UIView       *view;

   bounds = [self bounds];

#if 0
   NSUInteger   level;
   NSUInteger   extent;

   // TODO: not used, as limits are hardcoded
   level  = 0;
   extent = round( bounds.size.width < bounds.size.height
                   ? bounds.size.width
                   : bounds.size.height);
   while( extent > 2)
   {
      level++;
      extent >>= 1;
   }
#endif

   //
   // 1. create quadtree only, when we get an event ?
   // 2. create quadtree for every frame ?
   // 3. create quadtree only when scene (views with tracking rects change ?)
   // 4. do not create quadtree when scrolling ?
   // 5. cache freed quadtree nodes in a mulle_pointerarray ?
   //
   if( ! _quadtree)
      _quadtree = mulle_quadtree_create( bounds, 10, 10, MulleObjCInstanceGetAllocator( self));
   else
      mulle_quadtree_reset( _quadtree, bounds);

   mulle_pointerarray_for( &_trackingViews, view)
   {
      [self addTrackingAreasOfView:view];
   }
}


- (void *) quadtree
{
   // easy shortcut
   if( mulle_pointerarray_get_count( &_trackingViews) == 0)
   {
      // nothing to rebuild, but the stale mark is still consumed here: the
      // render asks for a fake motion while it is set (see
      // -render_adjustFrameWithFrameInfo:), and an unconsumed mark would ask
      // again on every single frame
      _quadtreeNeedsSetup = NO;
      return( NULL);
   }

   if( ! _quadtree || _quadtreeNeedsSetup)
   {
     [self setupQuadtree];
     _quadtreeNeedsSetup = NO;
   }
   return( _quadtree);
}


//
// Content can move without the window size changing: the wheel scrolling a list
// under a parked pointer is the everyday case. Neither -setNeedsDisplay
// (contents changed) nor -setNeedsLayout (geometry resized) says anything about
// it, so this marks the tracking stale. The next render turns that into a fake
// mouse motion request (-render_adjustFrameWithFrameInfo:), which the event
// handling sends; the hover is then reconciled against the moved geometry and
// the mark is consumed by accessing -quadtree. Cheap and idempotent.
//
- (void) setNeedsRetracking
{
   _quadtreeNeedsSetup = YES;
}


- (void) invalidateQuadTree
{
   [self setNeedsRetracking];
}


static void   collect_hit_areas( CGRect rect, void *payload, void *userinfo)
{
   struct mulle_pointerarray   *array = userinfo;
   UITrackingArea              *area = payload;

   _mulle_pointerarray_add( array, area);
}


//
// Cursors: We don't stack cursors. We have in our quadtree for each area,
// the cursor, which should be in effect. So we don't have to stack anything
// we just ask again.
//
// Global cursor changes (like for drag and drop)
//

- (void) startMouseHoverOverTrackingArea:(UITrackingArea *) area
{
   CGPoint   point;
   UIView    *view;

   assert( _reusableTrackingEvent);

   // so the event needs to exist, but how can it not
   // ergo it contains the proper last mouse position already and since
   // only one area can be active, this must be the correct one

   view  = [area view];
   [view setMouseHovering:YES];

   point = [view convertPoint:[self->_reusableTrackingEvent locationInWindow]
                     fromView:nil];

   [self->_reusableTrackingEvent _setLocation:point
                                      forView:view];
   [self->_reusableTrackingEvent updateTrackingArea:area
                                               type:UIMouseTrackingHoverStartedEventType];
   [[area owner] mouseHoverStarted:_reusableTrackingEvent];
}


- (void) stopMouseHoverOverTrackingArea:(UITrackingArea *) area
{
   [[area view] setMouseHovering:NO];
   [_reusableTrackingEvent updateTrackingArea:area
                                         type:UIMouseTrackingHoverEndedEventType];
   [[area owner] mouseHoverEnded:_reusableTrackingEvent];
}


- (UICursor *) handleTrackingAreaPointerArray:(struct mulle_pointerarray *) areas
                                   inputEvent:(UIInputEvent *) event
                                       inDrag:(BOOL) inDrag
{
   UITrackingAreaOptions       options;
   struct mulle_allocator      *allocator;
   struct mulle_pointerarray   remaining;
   UITrackingArea              *area;
   UIView                      *view;
   UICursor                    *cursor;
   BOOL                        isOutside;
   id                          owner;
   BOOL                        isPhysicalEvent;

   cursor = NULL;

   if( !_reusableTrackingEvent)
      _reusableTrackingEvent = [UIMouseTrackingEvent new];
   [_reusableTrackingEvent updateWithInputEvent:event];

   isPhysicalEvent = [event isPhysicalEvent];

   // first remove all views from enteredViews which are not in views
   // and send them a MouseExited event
   // send MouseMoved: events to all remaining enteredViews

   allocator = _mulle_pointerarray_get_allocator( &_enteredAreas);
   _mulle_pointerarray_init( &remaining, 16, allocator);

   mulle_pointerarray_for( &_enteredAreas, area)
   {
      assert( area);

      options   = [area trackingAreaOptions];
      owner     = [area owner]; // somehat ugly, public ?
      view      = [area view];
      isOutside = _mulle_pointerarray_find( areas, area) == mulle_not_found_e;

      UIWindowMouseTrackingEventLog( nil,
                                     "handling the already entered %#@ with options %#tx (isOutside=%bd)",
                                      area, options, isOutside);
      if( isOutside)
      {
         if( options & UITrackingMouseHover)
         {
            [area stopHoverTimerWithWindow:self]; // this will change view isMouseHovering
            if( [view isMouseHovering])
               [self stopMouseHoverOverTrackingArea:area];
         }

         if( ! (options & UITrackingIgnoreMouseEnteredAndExited))
         {
            [_reusableTrackingEvent updateTrackingArea:area
                                                  type:UIMouseTrackingExitedEventType];
            [owner mouseExited:_reusableTrackingEvent];
         }
         continue;
      }

      // will be sent later by regular event handling code anyway
      if( ! inDrag)
      {
         if( isPhysicalEvent && (options & UITrackingMouseHover))
         {
            [area resetHoverTimerWithWindow:self]; // this will change view isMouseHovering
            if( [view isMouseHovering])
               [self stopMouseHoverOverTrackingArea:area];
         }

         if( options & UITrackingMouseMoved)
         {
            [_reusableTrackingEvent updateTrackingArea:area
                                                  type:UIMouseTrackingMovedEventType];
            [owner mouseMoved:_reusableTrackingEvent];
         }
      }

      // need to get cursors of active regions
      if( options & UITrackingSetCursor)
         cursor = [area cursor];

      // this tracking area is already retained by _enteredAreas
      _mulle_pointerarray_add( &remaining, area);
   }

   //
   // In "remaining" are now the remaining active enteredAreas, where we don't
   // need to do anything, as they already received "entered",
   // all others get an enter event now
   //
   mulle_pointerarray_for( areas, area)
   {
      // can have NULLs
      if( ! area)
         continue;

      if( _mulle_pointerarray_find( &remaining, area) != mulle_not_found_e)
         continue;

      options = [area trackingAreaOptions];

      UIWindowMouseTrackingEventLog( nil,
                                     "handling the non-entered %#@ with options %#tx (isOutside=%bd)",
                                      area, options, isOutside);

      if( ! (options & UITrackingIgnoreMouseEnteredAndExited))
      {
         // prefer recently entered regions
         if( options & UITrackingSetCursor)
            cursor = [area cursor];
         [_reusableTrackingEvent updateTrackingArea:area
                                               type:UIMouseTrackingEnteredEventType];
         owner = [area owner]; // somehat ugly, public ?
         [owner mouseEntered:_reusableTrackingEvent];
      }

      if( options & UITrackingMouseHover)
      {
         [area startHoverTimerWithWindow:self];
      }

      _mulle_pointerarray_add( &remaining, area);
   }

   // we want to make sure, that if we entered an area, only one is running
   // the hover timer, but which one ?

   // release old ones, retain new ones
   mulle_idarray_autorelease_all( &_enteredAreas);
   mulle_idarray_retain_all( &remaining);

   mulle_pointerarray_reset( &_enteredAreas);
   mulle_pointerarray_absorb_array( &_enteredAreas, &remaining);

   return( cursor);
}


- (void) handleTrackingAreaForInputEvent:(UIInputEvent *) event
                                  inDrag:(BOOL) inDrag
{
   CGPoint                     point;
   NSUInteger                  oldCursorGenerationCount;
   struct mulle_pointerarray   areas;
   UICursor                    *cursor;
   unsigned int                n;
   void                        *quadtree;
   void                        *storage[ 16];
   UITrackingArea              **p;
   UITrackingArea              **sentinel;

   //
   // this could be a dragging event though, which needs to be handled
   // without tracking areas (...). But we only handle these events if
   // a button is pressed. We don't send mouseMoved: then though (though
   // there is an option for it, where it might)
   // MEMO: quit waffling about
   //
   quadtree                 = [self quadtree];
   point                    = [event locationInWindow];
   cursor                   = NULL;
   oldCursorGenerationCount = (NSUInteger) -1;  //

   mulle_pointerarray_init_with_static_pointer( &areas,
                                                storage,
                                                sizeof( storage) / sizeof( storage[ 0]),
                                                NULL);
   {
      n = mulle_quadtree_find_point( quadtree,
                                     point,
                                     collect_hit_areas,
                                     &areas);
      UIWindowMouseTrackingEventLog( nil, "Hit %u tracking areas (of %u total)",
                                          n, mulle_quadtree_count( quadtree));

      //
      // we set the cursor shape for the tracking rectangle now, so that
      // mouseEntered: mouseExited: can override later
      //
      // we want to do this reasonably efficiently, here...
      // so we NULL out those areas that are not really hit due to a
      // visibility test, instead of copying..
      //
      if( n)
      {
         p        = (UITrackingArea **) _mulle__pointerarray_get_address( (struct mulle__pointerarray *) &areas, 0);
         sentinel = &p[ n];
         while( p < sentinel)
         {
            if( ! [*p isTrackingActiveAtLocation:point
                                        inWindow:self])
            {
               *p = NULL;
               --n;
            }
            ++p;
         }
      }

      //
      // if we have *no* entered views and *nothing* is hit, then there is nothing
      // to do
      //
      if( n || mulle_pointerarray_get_count( &_enteredAreas))
      {
         /*
          * Need to check that only a visible piece of tracking area is hit
          * for some tracking areas...
          */

         oldCursorGenerationCount = _cursorGenerationCount;
         cursor = [self handleTrackingAreaPointerArray:&areas
                                            inputEvent:event
                                                inDrag:inDrag];
      }
   }
   mulle_pointerarray_done( &areas);

   //
   // if we have no cursor changes due to callbacks
   // then we set the cursor. We don't set the cursor, if
   // oldCursorGenerationCount is -1, as then there can have been no changes
   // due to any tracking areas
   //
   if( oldCursorGenerationCount == _cursorGenerationCount)
   {
      if( cursor == NULL)
         cursor = [self defaultCursor];
      [self setCursor:cursor];
   }
}


struct _collect_areas_into_buf_ctxt
{
   UITrackingArea   **buf;
   NSUInteger       maxAreas;
   NSUInteger       count;
};


static void   collect_areas_into_buf( CGRect rect, void *payload, void *userinfo)
{
   struct _collect_areas_into_buf_ctxt   *ctxt = userinfo;

   if( ctxt->count < ctxt->maxAreas)
      ctxt->buf[ ctxt->count] = (UITrackingArea *) payload;
   ctxt->count++;
}


- (NSUInteger) getTrackingAreasIntersectingRect:(CGRect) rect
                                          areas:(UITrackingArea **) buf
                                       maxAreas:(NSUInteger) maxAreas
{
   struct _collect_areas_into_buf_ctxt   ctxt;
   void                                 *quadtree;

   quadtree = [self quadtree];
   if( ! quadtree)
      return( 0);

   ctxt.buf      = buf;
   ctxt.maxAreas = maxAreas;
   ctxt.count    = 0;

   mulle_quadtree_find_intersecting_rect( quadtree,
                                          rect,
                                          collect_areas_into_buf,
                                          &ctxt);
   return( ctxt.count);
}

@end
