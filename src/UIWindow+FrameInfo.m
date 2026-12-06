//
//  UIWindow+FrameInfo.m
//  MulleUIWindow
//
//  Copyright (c) 2025 Nat! - Mulle kybernetiK.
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
#define _GNU_SOURCE

#import "UIWindow+FrameInfo.h"

#import "import-private.h"

#import "UIWindow+Layout.h"
#import "UIWindow+UIResponder.h"
#import "UIWindow+UIEvent.h"
#import "UIView+UIFirstResponder.h"

@interface UIWindow( Private)

- (void) _setFrame:(CGRect) frame;

@end


@implementation UIWindow ( FrameInfo)

- (UIWindowDisplayBits) render_adjustFrameWithFrameInfo:(struct CGFrameInfo *) info
                                            displayBits:(UIWindowDisplayBits) displayBits

{
   // if the window size changed, we need to relayout
   if( ! CGSizeEqualToSize( info->window.frame.size, [self frame].size))
   {
      [self _setFrame:info->window.frame]; // don't trigger property change
      displayBits |= UIWindowDisplayNeedsLayout;
   }

   //
   // Content can move without the window size changing: a scroll view slides its
   // rows under a pointer that never moves. -setNeedsRetracking marks the
   // tracking stale for exactly that, but the only thing that reconciles the
   // hover is a mouse motion event, and a wheel sends none. Ask for the one fake
   // motion that does it - the same request the layout path makes after a
   // relayout. It is drained by the event handling (-executeEventQueue), where
   // accessing the quadtree rebuilds it from the moved geometry and clears the
   // flag again.
   //
   if( _quadtreeNeedsSetup)
      displayBits |= UIWindowDisplayNeedsMouseEvent;

   return( displayBits);
}


- (void) render_setupInitialFirstResponderIfNeeded
{
   id <UIResponder>   responder;

   if( ! _initialFirstResponderState)
   {
      responder = _initialFirstResponder;
      if( ! _initialFirstResponder)
         responder = [[self contentView] nextFirstResponder];
      [responder becomeFirstResponder];
      _initialFirstResponderState = responder ? 1 : -1;
   }
}

@end

