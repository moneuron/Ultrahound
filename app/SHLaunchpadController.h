#import <AppKit/AppKit.h>
#import "SHSearchSnapshot.h"
#import "SHUsage.h"
@interface SHLaunchpadController : NSWindowController
// action: open or reveal; see SHResultActions.
@property(nonatomic,copy) void (^openResult)(NSDictionary *result,NSString *action);
@property(nonatomic,strong) SHUsage *usage;
- (instancetype)init;
- (void)toggle;
- (void)updateSnapshot:(SHSearchSnapshot *)snapshot;
@end
