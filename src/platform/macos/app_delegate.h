// app_delegate.h
// NSApplicationDelegate for CadGoose: the menu-bar icon and its menu. Split out of main.mm along its seams.

#import <Cocoa/Cocoa.h>

extern bool g_mcpMode;

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSStatusItem* statusItem;
@property (nonatomic, strong) NSMenuItem* muteMenuItem;
- (void)setupMenubar;
- (void)toggleMute:(id)sender;
- (void)updateMuteMenuItem;
@end
