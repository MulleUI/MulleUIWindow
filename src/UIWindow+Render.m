//
//  UIWindow+Render.m
//  MulleUIWindow
//
//  Copyright (c) 2021 Nat! - Mulle kybernetiK.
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
#import "UIWindow+Render.h"

#import "import-private.h"

#import "UIWindow+DebugPrivate.h"
#import "UIWindow+Layout.h"
#import "UIWindow+RenderQueue.h"
#import "UIWindow+Styling.h"
#import "UIView+RenderQueue.h"


//
// Called immediately before the window framebuffer is bound (but with the
// graphics context activated), the only sane place to create offscreen
// render caches. The actual cache creation is implemented by MulleUICore,
// here we only trigger it. If no library implements the method, nothing
// happens.
//
static UIWindowDisplayBits
   UIWindowWillRenderFrameCallback( UIPureWindow *self_in,
                                    id <UIGraphicsContext> context,
                                    struct CGFrameInfo *info,
                                    UIWindowDisplayBits displayBits)
{
   UIWindow   *self = MULLE_OBJC_CLASS_CAST( UIWindow, self_in);
   UIView     *view;

   view = [self view];
   if( view && [view respondsToSelector:@selector( updateRenderCachesWithContext:frameInfo:)])
      [view updateRenderCachesWithContext:context
                                frameInfo:info];
   return( displayBits);
}

//#define LAYOUT_ANIMATIONS
//#define RENDER_DEBUG
//#define RENDER_DEBUG_VERBOSE
//#define RENDER_FRAMEINFO_DEBUG

// #define DRAW_FRAMEBUFFER_ID_RECT


//
//
// UIWindow frame chain
//
//    Creates a queue of CALayers from the UIView hierarchy. Layers are
//    setup so they draw themselves into the window coordinate space.
//
//                                                  UIWindow Delegate Views
//  .----------------------------------------.      .---.---.
//  | UIWindow willLayoutWithAbsoluteTime:   |      | B | C |
//  '----------------------------------------'      '---'---'
//                       |
//                       |
//                       v                          UIView hierarchy tree
//  .-----------------------------------------.           .---.
//  | UIView layout                           |           | A |-.
//  '-----------------------------------------'           '---' |
//                       |                                |     |
//                       |                          .---. |     |
//                       v                          | B |<'     v
//  .-----------------------------------------.     '---'     .---.
//  | UIView createRenderQueue:               |               | C |
//  '-----------------------------------------'               '---'
//                       |                                  |
//    From here on the   |                                  |
//    only hierarchy     |                                  |
//    is the order       |                                  |
//    of the layers in   |                                  v
//    the queue.         |
//                       v                          CALayer Render Queue
//  .------------------------------------------.    .---.---.---.---.---.----.
//  | CGAnimation animateObjects:absoluteTime: |    | A1| B1| B2| C1| C2| C3 |
//  '------------------------------------------'    '---'---'---'---'---'----'
//                       |
//                       |
//                       v
//  .-----------------------------------------.
//  | CGContext renderObjects:                  |
//  '-----------------------------------------'
//
// glitch hunt:
//
// a) we sometimes overflow the current frame
// b) we are doublebuffering
// c) the glitch occurs when there is already drawing on the screen
// d) the glitch looks like the buffer is cleared and then not swapped
//
// With the parameters, you should be able to render into a different
// context from the window context, with all the delegate calls intact.
//
// A window must not run two renderFrames concurrently!
// A view calling [(UIWindow *) [self window] context] could get the wrong context
// though. Maybe need a -renderContext ?
// Or should
//

@implementation UIWindow( Render)

@dependency UIWindow( Layout);

// this will or oughta be only called by UIWindow when running init
// it's not clobbered by anything
- (void) initCategory
{
   _frameCallback            = UIWindowDefaultRenderViews;
   _willRenderFrameCallback  = UIWindowWillRenderFrameCallback;
}


//
// Decide what has to be drawn this frame. Anything that cannot be proven
// clean becomes "full" (CGRectInfinite), which is always correct. Only an
// opting-in (-tracksDirtyRects) window on a retained framebuffer can ever
// return something smaller.
//
- (CGRect) computeRenderRegionWithGraphicsContext:(id <UIGraphicsContext>) context
                                        frameInfo:(struct CGFrameInfo *) info
{
   CGRect   frame;
   CGRect   rect;

   if( ! _tracksDirtyRects)
      return( CGRectInfinite);

   // a framebuffer that is cleared every frame must be fully redrawn
   if( [context needsFramebufferClear])
      return( CGRectInfinite);

   //
   // -clearFrame: only calls -clearFramebufferNoColor (which preserves the
   // color bits) under exactly this condition. In every other case the color
   // underneath the region would be gone, so the whole window has to be drawn.
   //
   if( ! ([self isOpaque] || info->alpha != 1.0))
      return( CGRectInfinite);

   // running animations relocate layers without marking a dirty rect
   if( [_preLayoutAnimator numberOfActiveAnimations] ||
       [_postLayoutAnimator numberOfActiveAnimations])
      return( CGRectInfinite);

   // without a way to reset the background of a subregion we can't do less
   if( ! [(id) context respondsToSelector:@selector( fillRect:hexColor:)])
      return( CGRectInfinite);

   rect = _dirtyRect;
   if( CGRectIsNull( rect))
      return( CGRectNull);

   frame        = [self frame];
   frame.origin = CGPointMake( 0.0, 0.0);   // window space
   rect         = CGRectIntersection( rect, frame);
   if( CGRectIsNull( rect) || CGRectIsEmpty( rect))
      return( CGRectNull);

   return( rect);
}


- (CGRect) renderRegionWithGraphicsContext:(id <UIGraphicsContext>) context
                                 frameInfo:(struct CGFrameInfo *) info
{
   _renderRegion      = [self computeRenderRegionWithGraphicsContext:context
                                                           frameInfo:info];
   _renderRegionValid = YES;
   return( _renderRegion);
}


- (CGRect) currentRenderRegion
{
   // if no region was computed for this frame, assume the worst
   return( _renderRegionValid ? _renderRegion : CGRectInfinite);
}


//
// Restore the background color under region. This replaces the framebuffer
// clear for the (retained) window, since only a subregion is being redrawn.
// The layers composited afterwards paint on top of it.
//
- (void) fillRenderRegion:(CGRect) region
          graphicsContext:(id <UIGraphicsContext>) context
{
   id <UIGraphicsDrawing>   drawing;

   drawing = MULLE_OBJC_PROTOCOL_CAST( UIGraphicsDrawing, context);
   [drawing fillRect:region
            hexColor:[self backgroundHexColor]];
}


// use very basic drawing
// render everything line by line
//
// typedef struct CGFrameInfo
// {
//    struct CGWindowInfo    window;
//    CGPixelRect    viewportFrame;    // used for the viewport (use: 0, 0, frameSize)
//    CGFloat                alpha;            // set to 1.0
//    mulle_absolutetime_t   now;              // mulle_absolutetime_t
// } CGFrameInfo;
//
// typedef struct CGWindowInfo
// {
//    CGRect         frame;            // window coordinates frame
//    CGPixelSize    framebufferSize;  // actual pixels (frameSize * pixelRatio)
//    CGVector       UIScale;
//    CGFloat        pixelRatio;
// } CGWindowInfo;

- (void) renderDebugInfo:(struct UIWindowDebugInfo *) p
                 atPoint:(CGPoint) point
                hexColor:(NSUInteger) color
         graphicsDrawing:(id <UIGraphicsDrawing>) context
{
   struct CGFrameInfo    *info;

   assert( p);

   info = p->info;

   mulle_buffer_do( buffer)
   {
      mulle_buffer_sprintf( buffer, "frame              : %s\n",   CGRectUTF8String( info->window.frame));
      mulle_buffer_sprintf( buffer, "framebufferSize    : %s\n",   CGPixelSizeUTF8String( info->window.framebufferSize));
      mulle_buffer_sprintf( buffer, "UIScale            : %s\n",   CGVectorUTF8String( info->window.UIScale));
      mulle_buffer_sprintf( buffer, "pixelRatio         : %.3f\n", info->window.pixelRatio);
      mulle_buffer_sprintf( buffer, "viewportFrame      : %s\n",   CGPixelRectUTF8String( info->viewportFrame));
      mulle_buffer_sprintf( buffer, "alpha              : %.3f\n", info->alpha);
      mulle_buffer_sprintf( buffer, "now                : %.6f\n", info->now);
      mulle_buffer_sprintf( buffer, "activeAnimations   : %td\n",  p->activeAnimations);
      mulle_buffer_sprintf( buffer, "runningAnimations  : %td\n",  p->runningAnimations);
      mulle_buffer_sprintf( buffer, "finishedAnimations : %td\n",  p->finishedAnimations);

      [context drawAtPoint:point
            textUTF8String:mulle_buffer_get_string( buffer)
        fontNameUTF8String:"mono"
                  fontSize:11.0
                  hexColor:color];
   }
}


- (void) render_drawDebug:(struct CGFrameInfo *) info
          graphicsDrawing:(id <UIGraphicsDrawing>) drawing
{
   MulleWindowProfileBegin();

   [super render_drawDebug:info
           graphicsDrawing:drawing];

   if( self->_debuggingFlags & UIWindowDebugRenderFrameInfo)
   {
      struct UIWindowDebugInfo    debugInfo;

      memset( &debugInfo, 0, sizeof( debugInfo));
      debugInfo.info                = info;
      debugInfo.numberOfFrames      = [_renderGraphicsContext numberOfFrames];

      debugInfo.activeAnimations    = [_preLayoutAnimator numberOfActiveAnimations];
      debugInfo.runningAnimations   = [_preLayoutAnimator numberOfRunningAnimations];
      debugInfo.finishedAnimations  = [_preLayoutAnimator numberOfFinishedAnimations];

      debugInfo.activeAnimations   += [_postLayoutAnimator numberOfActiveAnimations];
      debugInfo.runningAnimations  += [_postLayoutAnimator numberOfRunningAnimations];
      debugInfo.finishedAnimations += [_postLayoutAnimator numberOfFinishedAnimations];

      [self renderDebugInfo:&debugInfo
                    atPoint:CGPointMake( 20, 20)
                   hexColor:0xC03000FF
            graphicsDrawing:drawing];
   }

   MulleWindowProfileEnd();
}


- (void) renderLayersInFrame:(struct CGFrameInfo *) info
             graphicsContext:(id <UIGraphicsContext>) context
{
   MulleWindowProfileBegin();

   [context useDefaultFont];

   if( _willRenderLayersCallback)
      (*_willRenderLayersCallback)( self, context, info);

   UIWindowRenderLogVerbose( "rendering layers");
   [context renderObjects:&_renderQueue];
   UIWindowRenderLogVerbose( "drew layers");

   if( _didRenderLayersCallback)
   {
      [context reset];
      (*_didRenderLayersCallback)( self, context, info);
   }

   MulleWindowProfileEnd();
}

//
// The default "_frameCallback" used in UIPureWindowDefaultRawFrameCallback
//
UIWindowDisplayBits
   UIWindowDefaultRenderViews( UIPureWindow *self_in,
                               id <UIGraphicsContext> context,
                               struct CGFrameInfo *info,
                               UIWindowDisplayBits displayBits)
{
   UIWindow              *self = MULLE_OBJC_CLASS_CAST( UIWindow, self_in);
   UIWindowDisplayBits   returnBits;
   CGRect                region;

   UIWindowDisplayBitsLogVerbose( "enters (%s)", UIWindowDisplayBitsUTF8String( displayBits));

   // Cascade: Styling → Layout → Display
   // Each stage implies the next.
   if( displayBits & UIWindowDisplayNeedsStyling)
   {
      [self style];
      displayBits &= ~UIWindowDisplayNeedsStyling;
      displayBits |= UIWindowDisplayNeedsLayout;
   }
   displayBits = UIWindowDefaultLayoutViews( self, info, displayBits);
   displayBits = UIWindowDefaultPrepareRenderQueue( self, context, info, displayBits);
   returnBits  = displayBits & ~0xFFFF;

   //
   // The render queue and the background fill are restricted to the region
   // computed for this frame. For a normal (non -tracksDirtyRects) window
   // that region is CGRectInfinite, so this is the same as always drawing
   // everything. Only an opting-in retained window can produce a smaller
   // region, or CGRectNull (nothing changed) to skip drawing outright.
   //
   region = [self currentRenderRegion];
   if( CGRectIsNull( region))
      UIWindowRenderLogVerbose( "dirty region is empty, skipping draw");
   else
   {
      // the framebuffer was not cleared, so restore the background under the
      // region before the layers are composited on top of it
      if( ! CGRectIsInfinite( region))
         [self fillRenderRegion:region
                graphicsContext:context];

      [self renderLayersInFrame:info
                graphicsContext:context];
   }

   // the next frame starts out clean (this also drops the render region)
   [self resetDirtyRect];

   UIWindowDisplayBitsLogVerbose( "returns (%s)", UIWindowDisplayBitsUTF8String( returnBits));
   return( returnBits);
}

@end
