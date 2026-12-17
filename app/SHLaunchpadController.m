#import "SHLaunchpadController.h"
#import "SHMetrics.h"
static NSUserInterfaceItemIdentifier const ItemIdentifier=@"app";
static NSUserInterfaceItemIdentifier const HeaderIdentifier=@"header";
static const CGFloat ItemWidth=136,ItemHeight=146,IconSize=88,MinSpacing=22,LineSpacing=22,HeaderHeight=34;
@interface SHLaunchpadPanel : NSPanel
@property(copy) void (^dismiss)(void);
@property(copy) BOOL (^shortcut)(NSEvent *);
@end
@implementation SHLaunchpadPanel
- (BOOL)canBecomeKeyWindow{return YES;}
- (BOOL)canBecomeMainWindow{return NO;}
- (void)cancelOperation:(id)sender {(void)sender;if(self.dismiss)self.dismiss();}
- (BOOL)performKeyEquivalent:(NSEvent *)event {
 if([self.firstResponder isKindOfClass:NSTextView.class] && [(NSTextView *)self.firstResponder hasMarkedText])return NO;
 return (self.shortcut && self.shortcut(event)) || [super performKeyEquivalent:event];
}
@end
@interface SHLaunchpadBackdropView : NSVisualEffectView
@property(copy) void (^clickedBackground)(void);
@end
@implementation SHLaunchpadBackdropView
- (void)mouseDown:(NSEvent *)event {(void)event;if(self.clickedBackground)self.clickedBackground();}
@end
@interface SHLaunchpadSearchBox : NSView
@property(nonatomic,weak) NSTextField *field;
@end
@implementation SHLaunchpadSearchBox
- (void)mouseDown:(NSEvent *)event {(void)event;if(_field)[self.window makeFirstResponder:_field];}
@end
@interface SHLaunchpadScrollView : NSScrollView
@property(copy) void (^clickedBackground)(void);
@end
@implementation SHLaunchpadScrollView
- (void)mouseDown:(NSEvent *)event {(void)event;if(self.clickedBackground)self.clickedBackground();}
@end
@interface SHLaunchpadHeaderView : NSView
@property(nonatomic,readonly) NSTextField *titleLabel;
@property(nonatomic) CGFloat leadingInset;
@end
@implementation SHLaunchpadHeaderView
- (instancetype)initWithFrame:(NSRect)frame {
 if((self=[super initWithFrame:frame])){
  _titleLabel=[NSTextField labelWithString:@""];
  _titleLabel.font=[NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
  _titleLabel.textColor=NSColor.secondaryLabelColor;
  [self addSubview:_titleLabel];
 }
 return self;
}
- (void)layout {
 [super layout];
 _titleLabel.frame=NSMakeRect(_leadingInset,6,MAX(0,NSWidth(self.bounds)-_leadingInset-16),20);
}
- (void)setLeadingInset:(CGFloat)leadingInset {_leadingInset=leadingInset;self.needsLayout=YES;}
@end
@interface SHLaunchpadItemView : NSView
@property(nonatomic) BOOL hovered;
@property(nonatomic) BOOL selectedState;
@end
@implementation SHLaunchpadItemView
- (instancetype)initWithFrame:(NSRect)frame {
 if((self=[super initWithFrame:frame])){self.wantsLayer=YES;self.layer.cornerRadius=16;self.layer.masksToBounds=YES;}
 return self;
}
- (void)updateAppearance {
 if(_selectedState){
  self.layer.backgroundColor=[NSColor colorWithWhite:1 alpha:0.18].CGColor;
  self.layer.borderWidth=1;self.layer.borderColor=[NSColor colorWithWhite:1 alpha:0.28].CGColor;
 }else if(_hovered){
  self.layer.backgroundColor=[NSColor colorWithWhite:1 alpha:0.09].CGColor;
  self.layer.borderWidth=0;self.layer.borderColor=nil;
 }else{
  self.layer.backgroundColor=nil;self.layer.borderWidth=0;self.layer.borderColor=nil;
 }
}
- (void)setHovered:(BOOL)hovered {if(_hovered!=hovered){_hovered=hovered;[self updateAppearance];}}
- (void)setSelectedState:(BOOL)selectedState {if(_selectedState!=selectedState){_selectedState=selectedState;[self updateAppearance];}}
- (void)resetCursorRects {[self addCursorRect:self.bounds cursor:NSCursor.pointingHandCursor];}
- (NSView *)hitTest:(NSPoint)point {return NSPointInRect(point,self.frame)?self:nil;}
@end
@interface SHLaunchpadItem : NSCollectionViewItem
@property(nonatomic,copy) NSString *appPath;
@end
@implementation SHLaunchpadItem
- (void)loadView {
 SHLaunchpadItemView *view=[[SHLaunchpadItemView alloc] initWithFrame:NSMakeRect(0,0,ItemWidth,ItemHeight)];
 NSImageView *icon=[[NSImageView alloc] initWithFrame:NSMakeRect((ItemWidth-IconSize)/2,ItemHeight-10-IconSize,IconSize,IconSize)];
 icon.imageScaling=NSImageScaleProportionallyUpOrDown;icon.accessibilityElement=NO;[view addSubview:icon];self.imageView=icon;
 NSTextField *name=[NSTextField wrappingLabelWithString:@""];
 name.frame=NSMakeRect(6,6,ItemWidth-12,36);name.alignment=NSTextAlignmentCenter;name.font=[NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
 name.textColor=NSColor.labelColor;name.maximumNumberOfLines=2;name.lineBreakMode=NSLineBreakByTruncatingTail;name.cell.truncatesLastVisibleLine=YES;
 name.accessibilityElement=NO;[view addSubview:name];self.textField=name;
 self.view=view;
}
- (void)setSelected:(BOOL)selected {[super setSelected:selected];((SHLaunchpadItemView *)self.view).selectedState=selected;}
- (void)prepareForReuse {
 [super prepareForReuse];_appPath=nil;self.imageView.image=nil;self.textField.stringValue=@"";
 SHLaunchpadItemView *view=(SHLaunchpadItemView *)self.view;view.hovered=NO;view.selectedState=NO;
}
@end
@interface SHLaunchpadCollectionView : NSCollectionView
@property(copy) void (^selectItem)(NSIndexPath *indexPath);
@property(copy) void (^activateItem)(NSIndexPath *indexPath,BOOL reveal);
@property(copy) void (^hoverItem)(NSIndexPath *indexPath);
@property(copy) void (^clickedBackground)(void);
@property(nonatomic) BOOL scrolling;
@end
@implementation SHLaunchpadCollectionView {NSIndexPath *_pressed;NSTrackingArea *_trackingArea;}
- (BOOL)acceptsFirstResponder{return NO;}
- (void)updateTrackingAreas {
 [super updateTrackingAreas];
 if(_trackingArea)[self removeTrackingArea:_trackingArea];
 _trackingArea=[[NSTrackingArea alloc] initWithRect:NSZeroRect options:NSTrackingMouseMoved|NSTrackingMouseEnteredAndExited|NSTrackingActiveInKeyWindow|NSTrackingInVisibleRect owner:self userInfo:nil];
 [self addTrackingArea:_trackingArea];
}
- (void)mouseMoved:(NSEvent *)event {
 if(_scrolling)return;
 NSPoint point=[self convertPoint:event.locationInWindow fromView:nil];
 NSIndexPath *indexPath=[self indexPathForItemAtPoint:point];
 if(self.hoverItem)self.hoverItem(indexPath);
}
- (void)mouseExited:(NSEvent *)event {(void)event;if(self.hoverItem)self.hoverItem(nil);}
- (void)mouseDown:(NSEvent *)event {
 NSPoint point=[self convertPoint:event.locationInWindow fromView:nil];
 NSIndexPath *indexPath=[self indexPathForItemAtPoint:point];
 if(!indexPath){_pressed=nil;if(self.clickedBackground)self.clickedBackground();return;}
 if(event.clickCount>1)return;
 _pressed=indexPath;if(self.selectItem)self.selectItem(indexPath);
}
- (void)mouseUp:(NSEvent *)event {
 NSIndexPath *pressed=_pressed;_pressed=nil;if(!pressed)return;
 NSPoint point=[self convertPoint:event.locationInWindow fromView:nil];
 NSIndexPath *released=[self indexPathForItemAtPoint:point];
 if(released && [released isEqual:pressed] && self.activateItem)self.activateItem(pressed,(event.modifierFlags&NSEventModifierFlagCommand)!=0);
}
@end
@interface SHLaunchpadController () <NSCollectionViewDataSource,NSCollectionViewDelegateFlowLayout,NSTextFieldDelegate,NSWindowDelegate>
@end
@implementation SHLaunchpadController {
 SHSearchSnapshot *_snapshot;
 NSArray<NSDictionary *> *_allApps,*_recentApps,*_filteredApps;
 BOOL _dirty,_showingRecent;
 NSIndexPath *_selectedIndexPath,*_hoveredIndexPath;
 NSUInteger _columns;
 CGFloat _insetX;
 NSRunningApplication *_previous;
 SHLaunchpadBackdropView *_backdrop;
 NSView *_tint;
 SHLaunchpadSearchBox *_searchBox;
 NSImageView *_glass;
 NSTextField *_field,*_empty;
 SHLaunchpadScrollView *_scroll;
 SHLaunchpadCollectionView *_collectionView;
 NSCollectionViewFlowLayout *_layout;
 NSCache<NSString *,NSImage *> *_icons;
 NSMutableSet<NSString *> *_loadingIcons;
 dispatch_queue_t _iconQueue;
}
- (instancetype)init {
 NSRect initial=NSScreen.mainScreen?NSScreen.mainScreen.frame:NSMakeRect(0,0,1280,800);
 SHLaunchpadPanel *panel=[[SHLaunchpadPanel alloc] initWithContentRect:initial styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
 if(!(self=[super initWithWindow:panel]))return nil;
 _allApps=@[];_recentApps=@[];_filteredApps=@[];_columns=1;_insetX=32;_dirty=YES;
 _icons=NSCache.new;_icons.countLimit=512;_loadingIcons=NSMutableSet.set;
 _iconQueue=dispatch_queue_create("com.ultrahound.launchpad.icons",dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0));
 panel.title=@"Ultrahound";panel.level=NSStatusWindowLevel+1;panel.hidesOnDeactivate=NO;
 panel.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary|NSWindowCollectionBehaviorTransient|NSWindowCollectionBehaviorIgnoresCycle;
 panel.delegate=self;panel.releasedWhenClosed=NO;panel.opaque=NO;panel.backgroundColor=NSColor.clearColor;panel.hasShadow=NO;
 panel.appearance=[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];panel.accessibilityIdentifier=@"ultrahound.launchpad.panel";
 __weak typeof(self) weak=self;
 panel.dismiss=^{[weak dismiss:YES];};
 panel.shortcut=^BOOL(NSEvent *event){return [weak shortcut:event];};
 _backdrop=[[SHLaunchpadBackdropView alloc] initWithFrame:panel.contentView.bounds];
 _backdrop.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
 _backdrop.material=NSVisualEffectMaterialFullScreenUI;_backdrop.blendingMode=NSVisualEffectBlendingModeBehindWindow;_backdrop.state=NSVisualEffectStateActive;
 _backdrop.clickedBackground=^{[weak dismiss:YES];};
 panel.contentView=_backdrop;
 _tint=[[NSView alloc] initWithFrame:_backdrop.bounds];_tint.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;_tint.wantsLayer=YES;
 [_backdrop addSubview:_tint];[self applyTransparency];
 [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(applyTransparency) name:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification object:nil];
 _searchBox=[[SHLaunchpadSearchBox alloc] initWithFrame:NSMakeRect(0,0,340,38)];_searchBox.wantsLayer=YES;
 _searchBox.layer.cornerRadius=10;_searchBox.layer.backgroundColor=[NSColor colorWithWhite:1 alpha:0.10].CGColor;
 _searchBox.layer.borderWidth=1;_searchBox.layer.borderColor=[NSColor colorWithWhite:1 alpha:0.18].CGColor;
 [_backdrop addSubview:_searchBox];
 _glass=[NSImageView imageViewWithImage:[[NSImage imageWithSystemSymbolName:@"magnifyingglass" accessibilityDescription:nil] imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPointSize:14 weight:NSFontWeightRegular]]];
 _glass.contentTintColor=NSColor.secondaryLabelColor;_glass.accessibilityElement=NO;[_searchBox addSubview:_glass];
 _field=[[NSTextField alloc] initWithFrame:NSMakeRect(36,7,292,24)];
 _field.bordered=NO;_field.drawsBackground=NO;_field.focusRingType=NSFocusRingTypeNone;_field.usesSingleLineMode=YES;_field.cell.scrollable=YES;
 _field.font=[NSFont systemFontOfSize:15];_field.textColor=NSColor.labelColor;_field.delegate=self;
 _field.placeholderString=NSLocalizedString(@"Search apps",@"Placeholder and VoiceOver label of the search field in the full-screen app grid");
 _field.accessibilityIdentifier=@"ultrahound.launchpad.input";_field.accessibilityLabel=_field.placeholderString;
 [_searchBox addSubview:_field];_searchBox.field=_field;
 _scroll=[[SHLaunchpadScrollView alloc] initWithFrame:NSZeroRect];
 _scroll.drawsBackground=NO;_scroll.hasVerticalScroller=YES;_scroll.hasHorizontalScroller=NO;_scroll.autohidesScrollers=YES;
 _scroll.clickedBackground=^{[weak dismiss:YES];};
 [_scroll.contentView setPostsBoundsChangedNotifications:YES];
 [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(scrollBoundsChanged:) name:NSViewBoundsDidChangeNotification object:_scroll.contentView];
 [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(liveScrollStarted:) name:NSScrollViewWillStartLiveScrollNotification object:_scroll];
 [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(liveScrollEnded:) name:NSScrollViewDidEndLiveScrollNotification object:_scroll];
 _layout=NSCollectionViewFlowLayout.new;_layout.scrollDirection=NSCollectionViewScrollDirectionVertical;
 _layout.itemSize=NSMakeSize(ItemWidth,ItemHeight);_layout.minimumInteritemSpacing=MinSpacing;_layout.minimumLineSpacing=LineSpacing;
 _collectionView=[[SHLaunchpadCollectionView alloc] initWithFrame:NSZeroRect];
 _collectionView.collectionViewLayout=_layout;_collectionView.backgroundColors=@[NSColor.clearColor];
 _collectionView.selectable=YES;_collectionView.allowsMultipleSelection=NO;_collectionView.allowsEmptySelection=YES;
 _collectionView.dataSource=self;_collectionView.delegate=self;_collectionView.accessibilityIdentifier=@"ultrahound.launchpad.grid";
 _collectionView.accessibilityLabel=NSLocalizedString(@"App Grid",@"Menu bar menu item that opens the full-screen app grid; keep it short");
 [_collectionView registerClass:SHLaunchpadItem.class forItemWithIdentifier:ItemIdentifier];
 [_collectionView registerClass:SHLaunchpadHeaderView.class forSupplementaryViewOfKind:NSCollectionElementKindSectionHeader withIdentifier:HeaderIdentifier];
 _collectionView.selectItem=^(NSIndexPath *indexPath){[weak selectIndexPath:indexPath scroll:NO];};
 _collectionView.activateItem=^(NSIndexPath *indexPath,BOOL reveal){[weak launchIndexPath:indexPath reveal:reveal];};
 _collectionView.hoverItem=^(NSIndexPath *indexPath){[weak setHoveredIndexPath:indexPath];};
 _collectionView.clickedBackground=^{[weak dismiss:YES];};
 _scroll.documentView=_collectionView;[_backdrop addSubview:_scroll];
 _empty=[NSTextField labelWithString:NSLocalizedString(@"No matches",@"Label above the result list")];
 _empty.font=[NSFont systemFontOfSize:18 weight:NSFontWeightMedium];_empty.textColor=NSColor.secondaryLabelColor;_empty.alignment=NSTextAlignmentCenter;_empty.hidden=YES;
 [_backdrop addSubview:_empty];
 [self layoutForScreen:NSScreen.mainScreen?:NSScreen.screens.firstObject];
 return self;
}
- (void)dealloc {
 [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
 [NSNotificationCenter.defaultCenter removeObserver:self];
}
- (void)applyTransparency {
 _tint.layer.backgroundColor=(NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency?[NSColor colorWithWhite:0.11 alpha:1]:[NSColor colorWithWhite:0 alpha:0.42]).CGColor;
}
- (void)scrollBoundsChanged:(NSNotification *)notification {(void)notification;[self setHoveredIndexPath:nil];}
- (void)liveScrollStarted:(NSNotification *)notification {(void)notification;_collectionView.scrolling=YES;[self setHoveredIndexPath:nil];}
- (void)liveScrollEnded:(NSNotification *)notification {(void)notification;_collectionView.scrolling=NO;}
- (void)setHoveredIndexPath:(NSIndexPath *)indexPath {
 if(_hoveredIndexPath==indexPath || [_hoveredIndexPath isEqual:indexPath])return;
 if(_hoveredIndexPath && [self appAtIndexPath:_hoveredIndexPath]){
  SHLaunchpadItem *previous=(SHLaunchpadItem *)[_collectionView itemAtIndexPath:_hoveredIndexPath];
  if(previous)((SHLaunchpadItemView *)previous.view).hovered=NO;
 }
 _hoveredIndexPath=indexPath;
 if(indexPath && [self appAtIndexPath:indexPath]){
  SHLaunchpadItem *current=(SHLaunchpadItem *)[_collectionView itemAtIndexPath:indexPath];
  if(current)((SHLaunchpadItemView *)current.view).hovered=YES;
 }
}
- (void)layoutForScreen:(NSScreen *)screen {
 NSSize size=self.window.contentView.bounds.size;if(size.width<=0 || size.height<=0)return;
 CGFloat topSafe=screen?screen.safeAreaInsets.top:0;
 CGFloat searchW=MIN(340,MAX(220,size.width-64)),searchH=38,topPad=MAX(topSafe,20)+28;
 _searchBox.frame=NSMakeRect(floor((size.width-searchW)/2),size.height-topPad-searchH,searchW,searchH);
 _glass.frame=NSMakeRect(12,floor((searchH-18)/2),18,18);
 NSRect fieldFrame=NSMakeRect(36,floor((searchH-22)/2),searchW-48,22);_field.frame=fieldFrame;
 fieldFrame.origin.y+=_field.firstBaselineOffsetFromTop-NSHeight(_field.bounds)/2-(_field.font.ascender+_field.font.descender)/2;_field.frame=fieldFrame;
 CGFloat scrollH=MAX(0,NSMinY(_searchBox.frame)-20);
 _scroll.frame=NSMakeRect(0,0,size.width,scrollH);
 _empty.frame=NSMakeRect(24,floor(scrollH*0.55),MAX(0,size.width-48),28);
 CGFloat contentW=_scroll.contentSize.width>0?_scroll.contentSize.width:size.width;
 CGFloat sideMargin=MAX(32,floor(contentW*0.06)),maxGrid=MIN(contentW-2*sideMargin,1320);
 NSUInteger cols=(NSUInteger)MAX(1,floor((maxGrid+MinSpacing)/(ItemWidth+MinSpacing)));
 _columns=cols;
 CGFloat gridWidth=cols*ItemWidth+(cols-1)*MinSpacing;
 _insetX=MAX(16,floor((contentW-gridWidth)/2));
 for(NSView *v in [_collectionView visibleSupplementaryViewsOfKind:NSCollectionElementKindSectionHeader])if([v isKindOfClass:SHLaunchpadHeaderView.class])((SHLaunchpadHeaderView *)v).leadingInset=_insetX+8;
 [_layout invalidateLayout];
}
- (void)updateSnapshot:(SHSearchSnapshot *)snapshot {
 if(_snapshot==snapshot)return;
 _snapshot=snapshot;_dirty=YES;
 if(self.window.isVisible)[self refreshApps];
}
- (void)rebuildRecentApps {
 if(!_usage || !_allApps.count){_recentApps=@[];return;}
 NSMutableDictionary<NSString *,NSDictionary *> *byPath=[NSMutableDictionary dictionaryWithCapacity:_allApps.count];
 for(NSDictionary *app in _allApps)if(app[@"path"])byPath[app[@"path"]]=app;
 NSMutableArray<NSDictionary *> *recent=[NSMutableArray arrayWithCapacity:6];
 for(NSDictionary *pref in [_usage preferredForQuery:@""]){
  NSDictionary *app=byPath[pref[@"path"]];
  if(app){[recent addObject:app];if(recent.count==6)break;}
 }
 _recentApps=recent;
}
- (void)refreshApps {
 _allApps=_snapshot?[_snapshot entriesOfType:@"app"]:@[];_dirty=NO;
 [self rebuildRecentApps];
 [self applyFilter];
}
- (NSArray<NSDictionary *> *)appsInSection:(NSInteger)section {
 if(_showingRecent)return section==0?_recentApps:_allApps;
 return section==0?_filteredApps:@[];
}
- (NSDictionary *)appAtIndexPath:(NSIndexPath *)indexPath {
 if(!indexPath || indexPath.section<0 || indexPath.item<0)return nil;
 NSArray<NSDictionary *> *apps=[self appsInSection:indexPath.section];
 return (NSUInteger)indexPath.item<apps.count?apps[(NSUInteger)indexPath.item]:nil;
}
- (BOOL)hasAnyApps {return _showingRecent?(_recentApps.count>0 || _allApps.count>0):_filteredApps.count>0;}
- (NSIndexPath *)firstIndexPath {
 NSInteger sections=_showingRecent?2:1;
 for(NSInteger s=0;s<sections;s++)if([self appsInSection:s].count>0)return [NSIndexPath indexPathForItem:0 inSection:s];
 return nil;
}
- (NSIndexPath *)lastIndexPath {
 NSInteger sections=_showingRecent?2:1;
 for(NSInteger s=sections-1;s>=0;s--){NSUInteger c=[self appsInSection:s].count;if(c>0)return [NSIndexPath indexPathForItem:(NSInteger)(c-1) inSection:s];}
 return nil;
}
- (void)applyFilter {
 NSString *query=[_field.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
 [self setHoveredIndexPath:nil];
 if(query.length){
  _showingRecent=NO;
  _filteredApps=_snapshot?[_snapshot searchApps:query]:@[];
  _selectedIndexPath=_filteredApps.count?[NSIndexPath indexPathForItem:0 inSection:0]:nil;
 }else{
  _showingRecent=_recentApps.count>0;
  _filteredApps=_allApps;
  _selectedIndexPath=nil;
 }
 [_collectionView reloadData];
 [self syncSelectionScroll:NO];
 [_scroll.contentView scrollToPoint:NSZeroPoint];[_scroll reflectScrolledClipView:_scroll.contentView];
 _empty.hidden=!_snapshot || self.hasAnyApps;
}
- (void)syncSelectionScroll:(BOOL)scroll {
 [_collectionView deselectAll:nil];
 if([self appAtIndexPath:_selectedIndexPath]){
  [_collectionView selectItemsAtIndexPaths:[NSSet setWithObject:_selectedIndexPath] scrollPosition:scroll?NSCollectionViewScrollPositionNearestHorizontalEdge:NSCollectionViewScrollPositionNone];
 }
}
- (void)selectIndexPath:(NSIndexPath *)indexPath scroll:(BOOL)scroll {
 if(![self appAtIndexPath:indexPath])return;
 _selectedIndexPath=indexPath;[self syncSelectionScroll:scroll];
}
- (void)toggle {
 double activated=SHTime();
 if(self.window.isVisible && self.window.isKeyWindow){[self dismiss:YES];return;}
 NSRunningApplication *front=NSWorkspace.sharedWorkspace.frontmostApplication;
 if(front && front.processIdentifier!=NSProcessInfo.processInfo.processIdentifier)_previous=front;
 NSScreen *screen=NSScreen.mainScreen?:NSScreen.screens.firstObject;
 NSPoint mouse=NSEvent.mouseLocation;
 for(NSScreen *candidate in NSScreen.screens)if(NSPointInRect(mouse,candidate.frame)){screen=candidate;break;}
 if(screen && !NSEqualRects(self.window.frame,screen.frame))[self.window setFrame:screen.frame display:NO];
 [self layoutForScreen:screen];
 _field.stringValue=@"";
 if(_dirty){[self refreshApps];}
 else{[self rebuildRecentApps];[self applyFilter];}
 [NSApp activateIgnoringOtherApps:YES];[self.window makeKeyAndOrderFront:nil];[self.window makeFirstResponder:_field];
 SHMeasure(@"launchpad_activation",activated);
}
- (void)dismiss:(BOOL)restore {
 if(!self.window.isVisible)return;
 _collectionView.scrolling=NO;[self setHoveredIndexPath:nil];
 for(SHLaunchpadItem *item in _collectionView.visibleItems)((SHLaunchpadItemView *)item.view).hovered=NO;
 [self.window orderOut:nil];
 if(restore && _previous && _previous.processIdentifier!=NSProcessInfo.processInfo.processIdentifier)[_previous activateWithOptions:0];
}
- (void)windowDidResignKey:(NSNotification *)notification {(void)notification;if(self.window.isVisible)[self dismiss:NO];}
- (void)windowDidChangeScreen:(NSNotification *)notification {(void)notification;if(self.window.isVisible)[self layoutForScreen:self.window.screen];}
- (void)launchIndexPath:(NSIndexPath *)indexPath reveal:(BOOL)reveal {
 NSDictionary *app=[self appAtIndexPath:indexPath];
 if(!app){NSBeep();return;}
 NSString *query=_field.stringValue;
 [_usage recordQuery:query result:app];
 [self dismiss:NO];
 if(self.openResult)self.openResult(app,reveal?@"reveal":@"open");
}
- (NSIndexPath *)launchTarget {
 if([self appAtIndexPath:_selectedIndexPath])return _selectedIndexPath;
 return _field.stringValue.length?self.firstIndexPath:nil;
}
- (BOOL)shortcut:(NSEvent *)event {
 NSEventModifierFlags flags=event.modifierFlags&NSEventModifierFlagDeviceIndependentFlagsMask&~(NSEventModifierFlagCapsLock|NSEventModifierFlagNumericPad|NSEventModifierFlagFunction);
 if(event.keyCode==53){[self dismiss:YES];return YES;}
 if((event.keyCode==36 || event.keyCode==76) && (flags&NSEventModifierFlagCommand)){
  NSIndexPath *target=self.launchTarget;
  if(target)[self launchIndexPath:target reveal:YES];else NSBeep();
  return YES;
 }
 return NO;
}
- (void)controlTextDidChange:(NSNotification *)notification {(void)notification;[self applyFilter];}
- (NSIndexPath *)nextIndexPathFrom:(NSIndexPath *)current wrap:(BOOL)wrap {
 if(!current)return self.firstIndexPath;
 NSInteger sections=_showingRecent?2:1,s=current.section,i=current.item;
 NSInteger count=(NSInteger)[self appsInSection:s].count;
 if(i+1<count)return [NSIndexPath indexPathForItem:i+1 inSection:s];
 for(NSInteger next=s+1;next<sections;next++)if([self appsInSection:next].count>0)return [NSIndexPath indexPathForItem:0 inSection:next];
 return wrap?self.firstIndexPath:current;
}
- (NSIndexPath *)previousIndexPathFrom:(NSIndexPath *)current wrap:(BOOL)wrap {
 if(!current)return wrap?self.lastIndexPath:self.firstIndexPath;
 NSInteger s=current.section,i=current.item;
 if(i>0)return [NSIndexPath indexPathForItem:i-1 inSection:s];
 for(NSInteger prev=s-1;prev>=0;prev--){NSUInteger c=[self appsInSection:prev].count;if(c>0)return [NSIndexPath indexPathForItem:(NSInteger)(c-1) inSection:prev];}
 return wrap?self.lastIndexPath:current;
}
- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)selector {
 (void)control;if(textView.hasMarkedText)return NO;
 if(selector==@selector(cancelOperation:)){[self dismiss:YES];return YES;}
 if(selector==@selector(insertNewline:) || selector==@selector(insertNewlineIgnoringFieldEditor:)){
  NSIndexPath *target=self.launchTarget;
  if(target)[self launchIndexPath:target reveal:(NSApp.currentEvent.modifierFlags&NSEventModifierFlagCommand)!=0];else NSBeep();
  return YES;
 }
 if(!self.hasAnyApps)return NO;
 NSInteger cols=(NSInteger)MAX((NSUInteger)1,_columns),sections=_showingRecent?2:1;
 if(selector==@selector(moveDown:)){
  if(!_selectedIndexPath){[self selectIndexPath:self.firstIndexPath scroll:YES];return YES;}
  NSInteger s=_selectedIndexPath.section,i=_selectedIndexPath.item,count=(NSInteger)[self appsInSection:s].count,col=i%cols;
  if(i+cols<count)[self selectIndexPath:[NSIndexPath indexPathForItem:i+cols inSection:s] scroll:YES];
  else if((i/cols)<((count-1)/cols))[self selectIndexPath:[NSIndexPath indexPathForItem:count-1 inSection:s] scroll:YES];
  else if(s+1<sections && [self appsInSection:s+1].count>0){
   NSInteger nextCount=(NSInteger)[self appsInSection:s+1].count;
   [self selectIndexPath:[NSIndexPath indexPathForItem:MIN(col,nextCount-1) inSection:s+1] scroll:YES];
  }else if(sections==1 && count<=cols && i+1<count)[self selectIndexPath:[NSIndexPath indexPathForItem:i+1 inSection:s] scroll:YES];
  return YES;
 }
 if(selector==@selector(moveUp:)){
  if(!_selectedIndexPath){[self selectIndexPath:self.firstIndexPath scroll:YES];return YES;}
  NSInteger s=_selectedIndexPath.section,i=_selectedIndexPath.item,count=(NSInteger)[self appsInSection:s].count,col=i%cols;
  if(i>=cols)[self selectIndexPath:[NSIndexPath indexPathForItem:i-cols inSection:s] scroll:YES];
  else if(s>0 && [self appsInSection:s-1].count>0){
   NSInteger prevCount=(NSInteger)[self appsInSection:s-1].count,lastRowStart=((prevCount-1)/cols)*cols;
   [self selectIndexPath:[NSIndexPath indexPathForItem:MIN(prevCount-1,lastRowStart+col) inSection:s-1] scroll:YES];
  }else if(sections==1 && count<=cols && i>0)[self selectIndexPath:[NSIndexPath indexPathForItem:i-1 inSection:s] scroll:YES];
  return YES;
 }
 if(selector==@selector(insertTab:)){[self selectIndexPath:[self nextIndexPathFrom:_selectedIndexPath wrap:YES] scroll:YES];return YES;}
 if(selector==@selector(insertBacktab:)){[self selectIndexPath:[self previousIndexPathFrom:_selectedIndexPath wrap:YES] scroll:YES];return YES;}
 if(!_field.stringValue.length){
  if(selector==@selector(moveRight:)){[self selectIndexPath:[self nextIndexPathFrom:_selectedIndexPath wrap:NO] scroll:YES];return YES;}
  if(selector==@selector(moveLeft:)){[self selectIndexPath:[self previousIndexPathFrom:_selectedIndexPath wrap:NO] scroll:YES];return YES;}
 }
 return NO;
}
- (NSInteger)numberOfSectionsInCollectionView:(NSCollectionView *)collectionView {(void)collectionView;return _showingRecent?2:1;}
- (NSInteger)collectionView:(NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {(void)collectionView;return (NSInteger)[self appsInSection:section].count;}
- (NSSize)collectionView:(NSCollectionView *)collectionView layout:(NSCollectionViewLayout *)collectionViewLayout referenceSizeForHeaderInSection:(NSInteger)section {
 (void)collectionView;(void)collectionViewLayout;(void)section;
 return _showingRecent?NSMakeSize(0,HeaderHeight):NSZeroSize;
}
- (NSEdgeInsets)collectionView:(NSCollectionView *)collectionView layout:(NSCollectionViewLayout *)collectionViewLayout insetForSectionAtIndex:(NSInteger)section {
 (void)collectionView;(void)collectionViewLayout;
 return NSEdgeInsetsMake(8,_insetX,(_showingRecent && section==0)?24:48,_insetX);
}
- (NSView *)collectionView:(NSCollectionView *)collectionView viewForSupplementaryElementOfKind:(NSCollectionViewSupplementaryElementKind)kind atIndexPath:(NSIndexPath *)indexPath {
 if(![kind isEqual:NSCollectionElementKindSectionHeader])return NSView.new;
 SHLaunchpadHeaderView *header=[collectionView makeSupplementaryViewOfKind:kind withIdentifier:HeaderIdentifier forIndexPath:indexPath];
 header.leadingInset=_insetX+8;
 header.titleLabel.stringValue=indexPath.section==0?NSLocalizedString(@"Recent",@"Section header in the full-screen app grid for recently launched apps; keep it short"):NSLocalizedString(@"All Apps",@"Section header in the full-screen app grid for all installed apps; keep it short");
 return header;
}
- (NSCollectionViewItem *)collectionView:(NSCollectionView *)collectionView itemForRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath {
 SHLaunchpadItem *item=[collectionView makeItemWithIdentifier:ItemIdentifier forIndexPath:indexPath];
 NSDictionary *app=[self appAtIndexPath:indexPath];
 NSString *path=app[@"path"];
 item.appPath=path;item.textField.stringValue=app[@"name"]?:@"";item.view.accessibilityLabel=app[@"name"]?:@"";
 SHLaunchpadItemView *view=(SHLaunchpadItemView *)item.view;
 view.hovered=[_hoveredIndexPath isEqual:indexPath];
 view.selectedState=[_selectedIndexPath isEqual:indexPath];
 NSImage *cached=[_icons objectForKey:path];
 item.imageView.image=cached;
 if(!cached && path.length && ![_loadingIcons containsObject:path]){
  [_loadingIcons addObject:path];__weak typeof(self) weak=self;
  dispatch_async(_iconQueue,^{
   NSImage *icon=[NSWorkspace.sharedWorkspace iconForFile:path];
   if(icon)icon.size=NSMakeSize(IconSize,IconSize);
   dispatch_async(dispatch_get_main_queue(),^{
    SHLaunchpadController *self=weak;if(!self)return;
    [self->_loadingIcons removeObject:path];
    if(!icon)return;
    [self->_icons setObject:icon forKey:path];
    for(SHLaunchpadItem *visible in self->_collectionView.visibleItems)if([visible.appPath isEqual:path])visible.imageView.image=icon;
   });
  });
 }
 return item;
}
@end
