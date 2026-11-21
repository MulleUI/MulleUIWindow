#define _GNU_SOURCE

#import "import-private.h"


//
// A window without a size, in code: no AppKit, no nib.
//
// GLFW refuses a window of 0x0 ("Invalid window size 0x0"), the OS window class
// returns nil for it, and the process then dies with SIGSEGV in
// -[UIWindow(Layout) deallocCategory] - reached from the -release in
// -[UIPureWindow initWithOSWindow:offscreenOSWindow:], which runs the dealloc
// chain of an object whose init never ran. See BUGREPORT-window-creation-fails
// in MulleUIPureWindow.
//
// Any failed OS window creation gets there, not just this one - the size is
// simply the easiest way to make one fail.
//
#define STYLEMASK   (UIWindowStyleMaskDefault|UIWindowStyleRetainedOnMainThread)


int   main( int argc, char *argv[])
{
   UIApplication   *app;
   UIWindow        *window;

   app = [UIApplication sharedInstance];
   {
      mulle_printf( "creating a window of 0x0...\n");

      window = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, 0.0, 0.0)
                         titleUTF8String:"no size"
                               styleMask:STYLEMASK];

      mulle_printf( "window: %p\n", window);
      assert( window);
   }
   return( 0);
}
