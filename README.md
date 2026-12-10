# MulleUIWindow

#### Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.


See live on stream how it progresses: [Twitch](https://www.twitch.tv/mulle_kybernetik_tv/). Every Wednesday at 14:00-18:00 CEST.


![candycrash demo](demo/candycrash.png)

There is no actual "drawing" code in MulleUIWindow. Use "MulleGraphics" for
drawing. See "MulleUIControl" for widgets.

![mulle tiny logo](mulle-tiny-logo-255x256.png)





| Release Version                                       | Release Notes  | AI Documentation
|-------------------------------------------------------|----------------|---------------
| ![Mulle kybernetiK tag](https://img.shields.io/github/tag/MulleUI/MulleUIWindow.svg) [![Build Status](https://github.com/MulleUI/MulleUIWindow/workflows/CI/badge.svg)](//github.com/MulleUI/MulleUIWindow/actions) | [RELEASENOTES](RELEASENOTES.md) | [DeepWiki for MulleUIWindow](https://deepwiki.com/MulleUI/MulleUIWindow)




## Documentation & Guides

* [API Summary](asset/dox/api/toc)
* [Coder Guide](asset/howto/coder/mulle-ui-tracking)
* [Debugger Guide](asset/howto/debugger/mulle-ui-tracking)
* [Verifier Guide](asset/howto/verifier/mulle-ui-window)

## Usage

`UIWindow` is the top of the view hierarchy. Create one, attach it to the
application and run the event loop. All rendering happens in the `CALayer`s
that make up the window's views:

``` objc
#import <MulleUIWindow/MulleUIWindow.h>

int  main( void)
{
   UIApplication  *app;
   UIWindow       *window;

   app = [UIApplication sharedInstance];

   window = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, 400.0, 300.0)
                      titleUTF8String:"Hello, MulleUIWindow"
                            styleMask:UIWindowStyleMaskDefault];

   [window setBackgroundColor:CGColorMakeWhite()];

   [app addWindow:window];
   return( [app runApp]);
}
```

There is no drawing code in MulleUIWindow itself: the window routes input
events through the responder chain and owns the views that make up its
content. If `UIWindowStylePlanes` is set, the window provides overlay
`UIWindowPlane`s — a `UIWindowPlane` is just a `UIView` — for content, menu,
tooltip, alert and drag-and-drop that stack on top of each other;
`contentPlane` is the window's `contentView`.

## Build the demo

The `demo/` folder is a [mulle-sde](https://mulle-sde.github.io/) project:

``` sh
cd demo
mulle-sde craft
```

# Introduction to MulleUIWindow Framework

The MulleUIWindow framework separates concerns between event handling
(UIWindow, UIView) and drawing (CALayer).

## UIWindow

UIWindow is the root container of an application's user interface:

- Manages the overall screen real estate
- Coordinates the display of content
- Routes events to the views below it

## UIView

UIViews form a hierarchy of interactive containers:

- Handle user interactions and respond to events
- Manage the layout of their subviews
- Update their visual representation based on user actions

A UIView does no drawing itself, that is delegated to its CALayers.

## CALayer

CALayer is solely dedicated to drawing and rendering:

- No handling of user interactions or event interpretation
- Efficient rendering and animation capabilities

## Key Architectural Points

1. **Clear Separation of Responsibilities**:
   - UIView: interaction and layout
   - CALayer: drawing and animation

2. **Process Design**:
   The animation and drawing of layers can run in a separate render thread.
   This limits callbacks to view code and keeps a clear boundary between
   visual rendering and logical operations.

## Component Hierarchy

```
UIWindow (at the top)
  |
  +-- UIView (contentPlane)
  |   |
  |   +-- CALayer 1
  |   +-- CALayer 2
  |
  +-- UIView (menuPlane)
      |
      +-- CALayer 3
      +-- CALayer 4
```

### You are here

![Overview](overview.dot.svg)





## Add





### Add MulleUIWindow as a cmake subproject

In your code include its header:

``` c
#include <MulleUIWindow/MulleUIWindow.h>
```

Add MulleUIWindow and its dependencies to your `CMakeLists.txt` with
[FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html):

``` cmake
include( FetchContent)

include_directories( SYSTEM "${CMAKE_BINARY_DIR}/include")

set( STDTHREADS_TAG "master" CACHE STRING "branch or tag to fetch stdthreads from")

FetchContent_Declare( STDTHREADS
   GIT_REPOSITORY 
   GIT_TAG        "${STDTHREADS_TAG}")
FetchContent_MakeAvailable( STDTHREADS)

set( PTHREAD_TAG "master" CACHE STRING "branch or tag to fetch pthread from")

FetchContent_Declare( PTHREAD
   GIT_REPOSITORY 
   GIT_TAG        "${PTHREAD_TAG}")
FetchContent_MakeAvailable( PTHREAD)

set( MULLE__CORE_TAG "master" CACHE STRING "branch or tag to fetch mulle-core from")

FetchContent_Declare( MULLE__CORE
   GIT_REPOSITORY https://github.com/mulle-core/mulle-core.git
   GIT_TAG        "${MULLE__CORE_TAG}")
FetchContent_MakeAvailable( MULLE__CORE)

set( MULLE__CORE__ALL__LOAD_TAG "master" CACHE STRING "branch or tag to fetch mulle-core-all-load from")

FetchContent_Declare( MULLE__CORE__ALL__LOAD
   GIT_REPOSITORY https://github.com/mulle-core/mulle-core-all-load.git
   GIT_TAG        "${MULLE__CORE__ALL__LOAD_TAG}")
FetchContent_MakeAvailable( MULLE__CORE__ALL__LOAD)

set( MULLE__OBJC__RUNTIME_TAG "master" CACHE STRING "branch or tag to fetch mulle-objc-runtime from")

FetchContent_Declare( MULLE__OBJC__RUNTIME
   GIT_REPOSITORY https://github.com/mulle-objc/mulle-objc-runtime.git
   GIT_TAG        "${MULLE__OBJC__RUNTIME_TAG}")
FetchContent_MakeAvailable( MULLE__OBJC__RUNTIME)

set( MULLE__OBJC__DEBUG_TAG "master" CACHE STRING "branch or tag to fetch mulle-objc-debug from")

FetchContent_Declare( MULLE__OBJC__DEBUG
   GIT_REPOSITORY https://github.com/mulle-objc/mulle-objc-debug.git
   GIT_TAG        "${MULLE__OBJC__DEBUG_TAG}")
FetchContent_MakeAvailable( MULLE__OBJC__DEBUG)

set( MULLE__OBJC__CC_TAG "master" CACHE STRING "branch or tag to fetch mulle-objc-cc from")

FetchContent_Declare( MULLE__OBJC__CC
   GIT_REPOSITORY https://github.com/mulle-cc/mulle-objc-cc.git
   GIT_TAG        "${MULLE__OBJC__CC_TAG}")
FetchContent_MakeAvailable( MULLE__OBJC__CC)

set( MULLEOBJC_TAG "master" CACHE STRING "branch or tag to fetch MulleObjC from")

FetchContent_Declare( MULLEOBJC
   GIT_REPOSITORY https://github.com/mulle-objc/MulleObjC.git
   GIT_TAG        "${MULLEOBJC_TAG}")
FetchContent_MakeAvailable( MULLEOBJC)

set( MULLEOBJCTIMEFOUNDATION_TAG "master" CACHE STRING "branch or tag to fetch MulleObjCTimeFoundation from")

FetchContent_Declare( MULLEOBJCTIMEFOUNDATION
   GIT_REPOSITORY https://github.com/MulleFoundation/MulleObjCTimeFoundation.git
   GIT_TAG        "${MULLEOBJCTIMEFOUNDATION_TAG}")
FetchContent_MakeAvailable( MULLEOBJCTIMEFOUNDATION)

set( ZLIB_TAG "master" CACHE STRING "branch or tag to fetch zlib from")

FetchContent_Declare( ZLIB
   GIT_REPOSITORY https://github.com/madler/zlib.git
   GIT_TAG        "${ZLIB_TAG}")
FetchContent_MakeAvailable( ZLIB)

set( MULLE__GFX_TAG "master" CACHE STRING "branch or tag to fetch mulle-gfx from")

FetchContent_Declare( MULLE__GFX
   GIT_REPOSITORY https://github.com/mulle-gfx/mulle-gfx.git
   GIT_TAG        "${MULLE__GFX_TAG}")
FetchContent_MakeAvailable( MULLE__GFX)

set( MULLEUIBASE_TAG "master" CACHE STRING "branch or tag to fetch MulleUIBase from")

FetchContent_Declare( MULLEUIBASE
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIBase.git
   GIT_TAG        "${MULLEUIBASE_TAG}")
FetchContent_MakeAvailable( MULLEUIBASE)

set( MULLEUIAPPLICATION_TAG "master" CACHE STRING "branch or tag to fetch MulleUIApplication from")

FetchContent_Declare( MULLEUIAPPLICATION
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIApplication.git
   GIT_TAG        "${MULLEUIAPPLICATION_TAG}")
FetchContent_MakeAvailable( MULLEUIAPPLICATION)

set( MULLETHREAD_TAG "master" CACHE STRING "branch or tag to fetch MulleThread from")

FetchContent_Declare( MULLETHREAD
   GIT_REPOSITORY https://github.com/MulleFoundation/MulleThread.git
   GIT_TAG        "${MULLETHREAD_TAG}")
FetchContent_MakeAvailable( MULLETHREAD)

set( MULLEINVOCATIONQUEUE_TAG "master" CACHE STRING "branch or tag to fetch MulleInvocationQueue from")

FetchContent_Declare( MULLEINVOCATIONQUEUE
   GIT_REPOSITORY https://github.com/MulleFoundation/MulleInvocationQueue.git
   GIT_TAG        "${MULLEINVOCATIONQUEUE_TAG}")
FetchContent_MakeAvailable( MULLEINVOCATIONQUEUE)

set( MULLEUIPUREWINDOW_TAG "master" CACHE STRING "branch or tag to fetch MulleUIPureWindow from")

FetchContent_Declare( MULLEUIPUREWINDOW
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIPureWindow.git
   GIT_TAG        "${MULLEUIPUREWINDOW_TAG}")
FetchContent_MakeAvailable( MULLEUIPUREWINDOW)

set( MULLEUIVIEW_TAG "master" CACHE STRING "branch or tag to fetch MulleUIView from")

FetchContent_Declare( MULLEUIVIEW
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIView.git
   GIT_TAG        "${MULLEUIVIEW_TAG}")
FetchContent_MakeAvailable( MULLEUIVIEW)

set( MULLECA_TAG "master" CACHE STRING "branch or tag to fetch MulleCA from")

FetchContent_Declare( MULLECA
   GIT_REPOSITORY https://github.com/MulleUI/MulleCA.git
   GIT_TAG        "${MULLECA_TAG}")
FetchContent_MakeAvailable( MULLECA)

set( MULLE__OBJC__TOOLS_TAG "master" CACHE STRING "branch or tag to fetch mulle-objc-tools from")

FetchContent_Declare( MULLE__OBJC__TOOLS
   GIT_REPOSITORY https://github.com/mulle-objc/mulle-objc-tools.git
   GIT_TAG        "${MULLE__OBJC__TOOLS_TAG}")
FetchContent_MakeAvailable( MULLE__OBJC__TOOLS)

set( MULLEUIWINDOW_TAG "master" CACHE STRING "branch or tag to fetch MulleUIWindow from")

FetchContent_Declare( MULLEUIWINDOW
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIWindow.git
   GIT_TAG        "${MULLEUIWINDOW_TAG}")
FetchContent_MakeAvailable( MULLEUIWINDOW)

target_link_libraries( ${PROJECT_NAME} PUBLIC MulleUIWindow)
```

Or add to your mulle-sde project with:

``` sh
mulle-sde add github:MulleUI/MulleUIWindow
```

## Install

Use [mulle-sde](https://mulle-sde.github.io/) to build and install MulleUIWindow and all dependencies:

``` sh
mulle-sde install --prefix /usr/local \
   https://github.com/MulleUI/MulleUIWindow/archive/latest.tar.gz
```

### Manual Installation

Install the requirements:

| Requirements                                 | Description
|----------------------------------------------|-----------------------
| [MulleUIPureWindow](https://github.com/MulleUI/MulleUIPureWindow)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [MulleUIView](https://github.com/MulleUI/MulleUIView)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [MulleCA](https://github.com/MulleUI/MulleCA)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [mulle-objc-tools](https://github.com/mulle-objc/mulle-objc-tools)             | 📒 Lists mulle-objc runtime information contained in executables.

Download the latest [tar](https://github.com/MulleUI/MulleUIWindow/archive/refs/tags/latest.tar.gz) or [zip](https://github.com/MulleUI/MulleUIWindow/archive/refs/tags/latest.zip) archive and unpack it.

Install **MulleUIWindow** into `/usr/local` with [cmake](https://cmake.org):

``` sh
PREFIX_DIR="/usr/local"
cmake -B build                               \
      -DMULLE_SDK_PATH="${PREFIX_DIR}"       \
      -DCMAKE_INSTALL_PREFIX="${PREFIX_DIR}" \
      -DCMAKE_PREFIX_PATH="${PREFIX_DIR}"    \
      -DCMAKE_BUILD_TYPE=Release &&
cmake --build build --config Release &&
cmake --install build --config Release
```


## Author

[Nat!](https://mulle-kybernetik.com/weblog) for Mulle kybernetiK  



