//
//  UIWindow+Render.h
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
#ifdef __has_include
# if __has_include( "UIWindow.h")
#  import "UIWindow.h"
# endif
#endif

// we want "import.h" always anyway
#import "import.h"



//
// this callback does the UIView layout, animation unless _frameCallback is set
//
// +----------------------------------+
// | UIWindowDefaultLayoutViews            |
// +----------------------------------+
//           |
//           v
// +-----------------------------------+
// | UIWindowDefaultPrepareRenderQueue |
// +-----------------------------------+
//           |
//           v
// +--------------------------------------+
// | UIWindowDefaultDrawInGraphicsContext |
// +--------------------------------------+
//
// it also takes care of frameDelegate callbacks
//
// - window:willBeginFrame:graphicsContext:
// - window:didEndFrame:graphicsContext:
//
// not id <UIGraphicsContext> context is intentional


MULLE_UI_WINDOW_GLOBAL
UIWindowDisplayBits
   UIWindowDefaultRenderViews( UIPureWindow *self_in,
                             id <UIGraphicsContext> context,
                             struct CGFrameInfo *info,
                             UIWindowDisplayBits displayBits);

struct UIWindowDebugInfo
{
   struct CGFrameInfo  *info;
   NSUInteger          numberOfFrames;
   NSUInteger          activeAnimations;
   NSUInteger          runningAnimations;
   NSUInteger          finishedAnimations;
};


@interface UIWindow( Render)

- (void) renderLayersInFrame:(struct CGFrameInfo *) info
            graphicsContext:(id <UIGraphicsContext>) context;

//
// The window-space region that has to be recomposited for the frame that is
// about to be rendered. CGRectInfinite means "the whole window" (the default
// and the only possible answer when -tracksDirtyRects is NO). CGRectNull means
// "nothing is dirty, skip drawing". This computes and stashes the region for
// the current frame; -currentRenderRegion only reads it back.
//
- (CGRect) renderRegionWithGraphicsContext:(id <UIGraphicsContext>) context
                                  frameInfo:(struct CGFrameInfo *) info;
- (CGRect) currentRenderRegion;

@end

