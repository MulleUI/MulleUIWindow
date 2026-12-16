## 0.1.0









* document adding MulleUIWindow as a CMake subproject via FetchContent, replacing the previous clib-only instructions
* document opt-in dirty rectangle tracking (`tracksDirtyRects`, `-setNeedsDisplayInRect:`, `-unionDirtyRect:`, `-dirtyRect`, `-resetDirtyRect`)
* document `-renderRegionWithGraphicsContext:frameInfo:` and `-currentRenderRegion` for per-frame recomposition
* document `-setNeedsRetracking` for marking the tracking quadtree stale when geometry moves but keeps its size
* document the `UIView(RenderCacheFuture)` render-cache hook (`-updateRenderCachesWithContext:frameInfo:`)



* Replace the hard `abort()` in `UIView+RenderQueue` with ``MULLE_OBJC_METHOD_REQUIRES_OVERRIDE(` "outside of UIWindow")`, so calling the render-queue hook without a `UIWindow` reports a clear override requirement instead of crashing
* Use ``MULLE_OBJC_CLASS_CAST`` instead of ``MULLE_OBJC_CLASS_CAST_OR_NIL`` when assigning the window, so an invalid `aWindow` is caught rather than silently treated as nil
* Rework the README "Add"/"Install" sections around mulle-sde and clib, fix the mulle-sde link, and drop the outdated CMake FetchContent instructions






feature: opt-in dirty rectangle tracking for windows


  -unionDirtyRect:, -dirtyRect and -resetDirtyRect. The region is a single
  bounding rect in window space (CGRectNull means "clean").
  into the nearest cached ancestor (invalidating its render cache) and then
  into the window. It degrades to -setNeedsDisplay on a window that does not
  track dirty rectangles.
  opts in and the framebuffer is retained (opaque window, no full clear),
  otherwise the whole window; an empty region skips drawing entirely. The
  region seeds the render queue clipRect (so unchanged subviews are culled)
  and drives a partial background fill (fillRect:hexColor:) instead of the
  full clear.



* a running post-layout animation now implicitly requests the next frame, so animations added by callers that only call `setNeedsDisplay` render instead of silently stalling
* fixes programmatic UI state-transition animations (e.g. hover/press feedback) showing no visible change


feature: add render cache update hook and wrap-around focus traversal

* views with caching enabled are now rendered once into an offscreen framebuffer each frame via a new pre-frame callback, improving performance of static subtrees
* new optional `UIView( RenderCacheFuture)` method `updateRenderCachesWithContext:frameInfo:`, implemented by MulleUICore
* keyboard focus traversal now wraps around at the ends and selects a sensible starting responder when nothing is focused


### 0.0.3

Various small improvements

### 0.0.2





* demos now run windows via `[app runWindow:]` instead of the `UIApplicationRunWindow()` function
* updated test glue with `effectiveWindowStyleMask:` and `haveGraphicsContext` helpers
* added BSD license headers across all source, demo, and test files

### 0.0.1

Various small improvements
