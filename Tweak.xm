#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <CoreText/CoreText.h>

// Rootless 偏好設定路徑
#define PLIST_PATH @"/var/jb/var/mobile/Library/Preferences/com.yourname.ipados15clock.plist"
#define NOTIFY_NAME "com.yourname.ipados15clock/ReloadPrefs"

static BOOL kEnabled = YES;
static NSInteger kSelectedModel = 0;

// 機型枚舉定義
typedef NS_ENUM(NSInteger, iPadModelType) {
    iPadModel_Auto = 0,          // 自動偵測
    iPadModel_Air3_Pro105,       // iPad Air 3 / Pro 10.5"
    iPadModel_iPad6_Pro97,       // iPad 6 / Pro 9.7"
    iPadModel_iPad7_8_9,         // iPad 7 / 8 / 9
    iPadModel_Mini5,             // iPad mini 5
    iPadModel_Pro11_All,         // iPad Pro 11" (1/2/3/4 代)
    iPadModel_Pro129_New,        // iPad Pro 12.9" (3/4/5/6 代)
    iPadModel_Pro129_Old,        // iPad Pro 12.9" (1/2 代)
    iPadModel_Mini6,             // iPad mini 6
    iPadModel_Air4_5             // iPad Air 4 / 5
};

// 儲存各機型的時鐘與間距參數結構
typedef struct {
    CGFloat timeFontSize;        // 時間字體大小 (iOS 15 經典細體)
    CGFloat dateFontSize;        // 日期字體大小
    CGFloat topPaddingPortrait;  // 直向頂部距離
    CGFloat topPaddingLandscape; // 橫向頂部距離
    CGFloat timeDateSpacing;     // 時間與日期之間的間距
    BOOL hasFaceID;              // 是否為全面屏 Face ID 機型 (用於顯示鎖頭圖示)
} ClockLayoutConfig;

// 根據選擇的機型返回對應的 iPadOS 15 精確排版參數
static ClockLayoutConfig GetConfigForModel(iPadModelType model) {
    ClockLayoutConfig config;
    
    // 若為自動偵測，根據螢幕原生解析度判斷
    if (model == iPadModel_Auto) {
        CGSize screenSize = [UIScreen mainScreen].nativeBounds.size;
        CGFloat maxDim = MAX(screenSize.width, screenSize.height);
        
        if (maxDim == 2732) model = iPadModel_Pro129_New;
        else if (maxDim == 2388) model = iPadModel_Pro11_All;
        else if (maxDim == 2360) model = iPadModel_Air4_5;
        else if (maxDim == 2266) model = iPadModel_Mini6;
        else if (maxDim == 2224) model = iPadModel_Air3_Pro105;
        else if (maxDim == 2160) model = iPadModel_iPad7_8_9;
        else model = iPadModel_iPad6_Pro97;
    }

    switch (model) {
        case iPadModel_Pro129_New: // Pro 12.9" (3/4/5/6 gen)
            config = (ClockLayoutConfig){88.0, 23.0, 78.0, 56.0, 4.0, YES};
            break;
        case iPadModel_Pro129_Old: // Pro 12.9" (1/2 gen - 有 Home 鍵)
            config = (ClockLayoutConfig){88.0, 23.0, 64.0, 48.0, 4.0, NO};
            break;
        case iPadModel_Pro11_All:  // Pro 11" (1/2/3/4 gen)
            config = (ClockLayoutConfig){82.0, 21.0, 74.0, 52.0, 3.0, YES};
            break;
        case iPadModel_Air4_5:     // Air 4 / 5 (全面屏)
            config = (ClockLayoutConfig){82.0, 21.0, 72.0, 50.0, 3.0, YES};
            break;
        case iPadModel_Mini6:      // Mini 6 (緊湊全面屏)
            config = (ClockLayoutConfig){76.0, 19.5, 66.0, 44.0, 2.0, YES};
            break;
        case iPadModel_Air3_Pro105:// Air 3 / Pro 10.5"
            config = (ClockLayoutConfig){80.0, 21.0, 60.0, 45.0, 3.0, NO};
            break;
        case iPadModel_iPad7_8_9:  // iPad 7 / 8 / 9
            config = (ClockLayoutConfig){80.0, 21.0, 60.0, 45.0, 3.0, NO};
            break;
        case iPadModel_Mini5:      // Mini 5
            config = (ClockLayoutConfig){74.0, 19.0, 52.0, 38.0, 2.0, NO};
            break;
        case iPadModel_iPad6_Pro97:// iPad 6 / Pro 9.7"
        default:
            config = (ClockLayoutConfig){78.0, 20.5, 58.0, 44.0, 3.0, NO};
            break;
    }
    return config;
}

// 讀取設定檔
static void LoadPreferences() {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:PLIST_PATH];
    if (prefs) {
        kEnabled = prefs[@"enabled"] ? [prefs[@"enabled"] boolValue] : YES;
        kSelectedModel = prefs[@"ipadModel"] ? [prefs[@"ipadModel"] integerValue] : 0;
    }
}

// ----------------------------------------------------------------------------
// 1. 恢復 iPadOS 15 鎖屏時鐘樣式與直橫向適配
// ----------------------------------------------------------------------------
@interface SBFLockScreenDateView : UIView
@property (nonatomic, strong) UILabel *classicTimeLabel;
@property (nonatomic, strong) UILabel *classicDateLabel;
@property (nonatomic, strong) NSTimer *clockUpdateTimer;
- (void)updateClassicClockLayoutAndText;
@end

%hook SBFLockScreenDateView

%property (nonatomic, strong) UILabel *classicTimeLabel;
%property (nonatomic, strong) UILabel *classicDateLabel;
%property (nonatomic, strong) NSTimer *clockUpdateTimer;

- (void)didMoveToWindow {
    %orig;
    if (!kEnabled) return;

    if (!self.classicTimeLabel) {
        // 建立 iOS 15 經典細體時間標籤
        self.classicTimeLabel = [[UILabel alloc] init];
        self.classicTimeLabel.textColor = [UIColor whiteColor];
        self.classicTimeLabel.textAlignment = NSTextAlignmentCenter;
        self.classicTimeLabel.layer.shadowColor = [UIColor blackColor].CGColor;
        self.classicTimeLabel.layer.shadowOpacity = 0.25;
        self.classicTimeLabel.layer.shadowRadius = 4.0;
        self.classicTimeLabel.layer.shadowOffset = CGSizeMake(0, 1);
        [self addSubview:self.classicTimeLabel];

        // 建立 iOS 15 經典日期標籤
        self.classicDateLabel = [[UILabel alloc] init];
        self.classicDateLabel.textColor = [UIColor whiteColor];
        self.classicDateLabel.textAlignment = NSTextAlignmentCenter;
        self.classicDateLabel.layer.shadowColor = [UIColor blackColor].CGColor;
        self.classicDateLabel.layer.shadowOpacity = 0.25;
        self.classicDateLabel.layer.shadowRadius = 3.0;
        self.classicDateLabel.layer.shadowOffset = CGSizeMake(0, 1);
        [self addSubview:self.classicDateLabel];

        // 每秒更新一次時間確保精準
        self.clockUpdateTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                                 target:self
                                                               selector:@selector(updateClassicClockLayoutAndText)
                                                               userInfo:nil
                                                                repeats:YES];
    }
    [self updateClassicClockLayoutAndText];
}

- (void)layoutSubviews {
    %orig;
    if (!kEnabled) {
        if (self.classicTimeLabel) self.classicTimeLabel.hidden = YES;
        if (self.classicDateLabel) self.classicDateLabel.hidden = YES;
        for (UIView *subview in self.subviews) {
            if (subview != self.classicTimeLabel && subview != self.classicDateLabel) {
                subview.hidden = NO;
            }
        }
        return;
    }

    // 隱藏 iPadOS 16 原生粗體時鐘與小工具視圖
    for (UIView *subview in self.subviews) {
        if (subview != self.classicTimeLabel && subview != self.classicDateLabel) {
            subview.hidden = YES;
            subview.alpha = 0.0;
        }
    }

    self.classicTimeLabel.hidden = NO;
    self.classicDateLabel.hidden = NO;
    [self updateClassicClockLayoutAndText];
}

%new
- (void)updateClassicClockLayoutAndText {
    if (!kEnabled || !self.classicTimeLabel) return;

    ClockLayoutConfig cfg = GetConfigForModel((iPadModelType)kSelectedModel);
    
    // 判斷目前是否為橫向 (Landscape)
    CGSize boundsSize = self.bounds.size;
    if (boundsSize.width == 0) {
        boundsSize = [UIScreen mainScreen].bounds.size;
    }
    BOOL isLandscape = boundsSize.width > boundsSize.height;

    // 格式化時間 (24小時或12小時制跟隨系統)
    NSDate *now = [NSDate date];
    NSDateFormatter *timeFormatter = [[NSDateFormatter alloc] init];
    [timeFormatter setDateFormat:[NSDateFormatter dateFormatFromTemplate:@"j:mm" options:0 locale:[NSLocale currentLocale]]];
    
    // 移除 AM/PM 保持 iPadOS 15 鎖屏純淨數字風格
    NSString *timeStr = [[timeFormatter stringFromDate:now] stringByReplacingOccurrencesOfString:@"AM" withString:@""];
    timeStr = [timeStr stringByReplacingOccurrencesOfString:@"PM" withString:@""];
    timeStr = [timeStr stringByReplacingOccurrencesOfString:@"上午" withString:@""];
    timeStr = [timeStr stringByReplacingOccurrencesOfString:@"下午" withString:@""];
    timeStr = [timeStr stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];

    // 格式化日期
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setLocalizedDateFormatFromTemplate:@"MMMMdEEEE"];
    NSString *dateStr = [dateFormatter stringFromDate:now];

    // 設定字體 (iPadOS 15 經典細體 UIFontWeightLight)
    self.classicTimeLabel.font = [UIFont systemFontOfSize:cfg.timeFontSize weight:UIFontWeightLight];
    self.classicDateLabel.font = [UIFont systemFontOfSize:cfg.dateFontSize weight:UIFontWeightRegular];

    self.classicTimeLabel.text = timeStr;
    self.classicDateLabel.text = dateStr;

    // 計算直向與橫向的精確座標
    CGFloat topY = isLandscape ? cfg.topPaddingLandscape : cfg.topPaddingPortrait;
    CGFloat width = boundsSize.width;

    [self.classicTimeLabel sizeToFit];
    [self.classicDateLabel sizeToFit];

    CGFloat timeHeight = self.classicTimeLabel.frame.size.height;
    CGFloat dateHeight = self.classicDateLabel.frame.size.height;

    self.classicTimeLabel.frame = CGRectMake(0, topY, width, timeHeight);
    self.classicDateLabel.frame = CGRectMake(0, topY + timeHeight + cfg.timeDateSpacing, width, dateHeight);
}

%end

// ----------------------------------------------------------------------------
// 2. 全面屏 Face ID iPad 恢復頂部鎖頭圖示 (ProudLock)
// ----------------------------------------------------------------------------
@interface SBUIProudLockIconView : UIView
@end

%hook SBUIProudLockIconView

- (void)didMoveToWindow {
    %orig;
    if (!kEnabled) return;
    ClockLayoutConfig cfg = GetConfigForModel((iPadModelType)kSelectedModel);
    if (cfg.hasFaceID) {
        self.hidden = NO;
        self.alpha = 1.0;
    }
}

- (void)setHidden:(BOOL)hidden {
    if (kEnabled && GetConfigForModel((iPadModelType)kSelectedModel).hasFaceID) {
        %orig(NO); // 強制在全面屏 iPad 鎖屏上顯示鎖頭圖示
        return;
    }
    %orig;
}

- (void)layoutSubviews {
    %orig;
    if (!kEnabled) return;
    ClockLayoutConfig cfg = GetConfigForModel((iPadModelType)kSelectedModel);
    if (cfg.hasFaceID && self.superview) {
        // 確保鎖頭位於螢幕正上方中央，不會與時間重疊
        CGFloat parentWidth = self.superview.bounds.size.width;
        if (parentWidth > 0) {
            CGRect frame = self.frame;
            frame.origin.x = (parentWidth - frame.size.width) / 2.0;
            frame.origin.y = 22.0;
            self.frame = frame;
        }
    }
}

%end

%hook CSProudLockViewController
- (BOOL)_canShowWhileLocked {
    return YES;
}
%end

// ----------------------------------------------------------------------------
// 3. 勿擾模式 (Do Not Disturb / Focus) 恢復 iPadOS 15 樣式，避免遮擋時鐘
// ----------------------------------------------------------------------------
@interface CSFocusActivityView : UIView
@end

%hook CSFocusActivityView

- (void)layoutSubviews {
    %orig;
    if (!kEnabled) return;

    ClockLayoutConfig cfg = GetConfigForModel((iPadModelType)kSelectedModel);
    BOOL isLandscape = [UIScreen mainScreen].bounds.size.width > [UIScreen mainScreen].bounds.size.height;
    
    CGFloat clockBottomY = (isLandscape ? cfg.topPaddingLandscape : cfg.topPaddingPortrait) + cfg.timeFontSize + cfg.dateFontSize + 28.0;
    
    CGRect frame = self.frame;
    if (frame.origin.y < clockBottomY) {
        frame.origin.y = clockBottomY;
        self.frame = frame;
    }
}

%end

// 調整通知列表頂部邊距，為 iOS 15 時鐘與勿擾模式留出充足空間
%hook CSCombinedListViewController
- (UIEdgeInsets)_listViewDefaultContentInsets {
    UIEdgeInsets insets = %orig;
    if (kEnabled) {
        ClockLayoutConfig cfg = GetConfigForModel((iPadModelType)kSelectedModel);
        BOOL isLandscape = [UIScreen mainScreen].bounds.size.width > [UIScreen mainScreen].bounds.size.height;
        CGFloat minTopInset = (isLandscape ? cfg.topPaddingLandscape : cfg.topPaddingPortrait) + cfg.timeFontSize + cfg.dateFontSize + 65.0;
        if (insets.top < minTopInset) {
            insets.top = minTopInset;
        }
    }
    return insets;
}
%end

// 通知回調：當用戶在設定頁面更改選項時即時生效
static void PreferencesChangedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    LoadPreferences();
    dispatch_async(dispatch_get_main_queue(), ^{
        for (UIWindow *window in [UIApplication sharedApplication].windows) {
            [window setNeedsLayout];
            [window layoutIfNeeded];
        }
    });
}

%ctor {
    LoadPreferences();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                    NULL,
                                    PreferencesChangedCallback,
                                    CFSTR(NOTIFY_NAME),
                                    NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
}
