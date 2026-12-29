//
//  ViewController.m
//  StaticTableView
//
//  Created by raul on 08/10/2024.
//  Liquid Glass Design Selector added for custom BHTikTok++ build.
//

#import "ViewController.h"
#import "CountryTable.h"
#import "LiveActions.h"
#import "PlaybackSpeed.h"
#import <objc/message.h>

typedef NS_ENUM(NSInteger, BHDesignStyle) {
    BHDesignStyleClassic = 0,
    BHDesignStyleLiquidGlass = 1,
    BHDesignStyleAMOLED = 2,
};

@interface ViewController ()
@property (nonatomic, strong) UITableView *staticTable;
@property (nonatomic, strong) UIVisualEffectView *glassBackdropView;
@property (nonatomic, strong) CAGradientLayer *glassAmbientGradient;
@property (nonatomic, strong) UISegmentedControl *designSegmentedControl;
@property (nonatomic, assign) BOOL isAdditionalCellVisible;
@property (nonatomic, assign) UIImage *devImage;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    // Subtle ambient gradient layer visible behind Liquid Glass blur
    self.glassAmbientGradient = [CAGradientLayer layer];
    self.glassAmbientGradient.frame = self.view.bounds;
    self.glassAmbientGradient.colors = @[
        (__bridge id)[UIColor colorWithRed:0.06 green:0.14 blue:0.28 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.03 green:0.06 blue:0.14 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.12 green:0.05 blue:0.20 alpha:1.0].CGColor
    ];
    self.glassAmbientGradient.startPoint = CGPointMake(0.0, 0.0);
    self.glassAmbientGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.view.layer insertSublayer:self.glassAmbientGradient atIndex:0];

    // Backdrop effect view (uses native UIGlassEffect on iOS 26+ when available)
    self.glassBackdropView = [[UIVisualEffectView alloc] initWithEffect:[self currentGlassBackdropEffect]];
    self.glassBackdropView.frame = self.view.bounds;
    self.glassBackdropView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.glassBackdropView];

    self.title = @"BHTikTok++ Settings";
    self.staticTable = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.staticTable.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.staticTable];
    [NSLayoutConstraint activateConstraints:@[
        [self.staticTable.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.staticTable.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.staticTable.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.staticTable.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor]
    ]];
    self.staticTable.dataSource = self;
    self.staticTable.delegate = self;
    self.staticTable.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(regionSelected:)
                                                 name:@"RegionSelectedNotification"
                                               object:nil];

    [self applyDesignThemeAnimated:NO];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.glassAmbientGradient.frame = self.view.bounds;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)regionSelected:(NSNotification *)notification {
    [self.staticTable reloadData];
}

#pragma mark - Liquid Glass Design Engine

- (BHDesignStyle)currentDesignStyle {
    return (BHDesignStyle)[[NSUserDefaults standardUserDefaults] integerForKey:@"bh_design_style"];
}

- (UIVisualEffect *)currentGlassBackdropEffect {
    if (UIAccessibilityIsReduceTransparencyEnabled()) {
        return nil;
    }
    // iOS 26+ native Liquid Glass bridge (safe dynamic lookup for older SDKs)
    Class glassEffectClass = NSClassFromString(@"UIGlassEffect");
    if (glassEffectClass && [glassEffectClass respondsToSelector:@selector(effectWithStyle:)]) {
        UIVisualEffect *(*msgSend)(id, SEL, NSInteger) = (UIVisualEffect *(*)(id, SEL, NSInteger))objc_msgSend;
        UIVisualEffect *effect = msgSend(glassEffectClass, @selector(effectWithStyle:), 0);
        if (effect) {
            return effect;
        }
    }
    return [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
}

- (void)designStyleChanged:(UISegmentedControl *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.selectedSegmentIndex forKey:@"bh_design_style"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self applyDesignThemeAnimated:YES];
}

- (void)applyDesignThemeAnimated:(BOOL)animated {
    BHDesignStyle style = [self currentDesignStyle];
    BOOL reduceTransparency = UIAccessibilityIsReduceTransparencyEnabled();

    void (^applyBlock)(void) = ^{
        if (style == BHDesignStyleLiquidGlass && !reduceTransparency) {
            self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
            self.view.backgroundColor = [UIColor colorWithRed:0.03 green:0.05 blue:0.10 alpha:1.0];
            self.glassAmbientGradient.hidden = NO;
            self.glassBackdropView.hidden = NO;
            self.glassBackdropView.effect = [self currentGlassBackdropEffect];
            self.staticTable.backgroundColor = [UIColor clearColor];
            self.staticTable.separatorColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
            if (@available(iOS 15.0, *)) {
                UINavigationBarAppearance *navApp = [[UINavigationBarAppearance alloc] init];
                [navApp configureWithTransparentBackground];
                navApp.backgroundEffect = [self currentGlassBackdropEffect];
                navApp.titleTextAttributes = @{NSForegroundColorAttributeName: [UIColor whiteColor]};
                self.navigationController.navigationBar.standardAppearance = navApp;
                self.navigationController.navigationBar.scrollEdgeAppearance = navApp;
            }
            self.navigationController.navigationBar.tintColor = [UIColor colorWithRed:0.20 green:0.68 blue:0.90 alpha:1.0];
        } else if (style == BHDesignStyleAMOLED) {
            self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
            self.view.backgroundColor = [UIColor blackColor];
            self.glassAmbientGradient.hidden = YES;
            self.glassBackdropView.hidden = YES;
            self.staticTable.backgroundColor = [UIColor blackColor];
            self.staticTable.separatorColor = [UIColor colorWithWhite:0.18 alpha:1.0];
            if (@available(iOS 15.0, *)) {
                UINavigationBarAppearance *navApp = [[UINavigationBarAppearance alloc] init];
                [navApp configureWithOpaqueBackground];
                navApp.backgroundColor = [UIColor blackColor];
                navApp.titleTextAttributes = @{NSForegroundColorAttributeName: [UIColor whiteColor]};
                self.navigationController.navigationBar.standardAppearance = navApp;
                self.navigationController.navigationBar.scrollEdgeAppearance = navApp;
            }
            self.navigationController.navigationBar.tintColor = [UIColor systemPinkColor];
        } else {
            self.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
            self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
            self.glassAmbientGradient.hidden = YES;
            self.glassBackdropView.hidden = YES;
            self.staticTable.backgroundColor = [UIColor systemGroupedBackgroundColor];
            self.staticTable.separatorColor = [UIColor separatorColor];
            if (@available(iOS 15.0, *)) {
                UINavigationBarAppearance *navApp = [[UINavigationBarAppearance alloc] init];
                [navApp configureWithDefaultBackground];
                self.navigationController.navigationBar.standardAppearance = navApp;
                self.navigationController.navigationBar.scrollEdgeAppearance = navApp;
            }
            self.navigationController.navigationBar.tintColor = [UIColor systemBlueColor];
        }
        [self.staticTable reloadData];
    };

    if (animated) {
        [UIView transitionWithView:self.view
                          duration:0.28
                           options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                        animations:applyBlock
                        completion:nil];
    } else {
        applyBlock();
    }
}

- (void)styleCell:(UITableViewCell *)cell {
    BHDesignStyle style = [self currentDesignStyle];
    BOOL reduceTransparency = UIAccessibilityIsReduceTransparencyEnabled();

    cell.layer.borderWidth = 0.0;
    cell.layer.borderColor = nil;

    if (style == BHDesignStyleLiquidGlass && !reduceTransparency) {
        cell.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.68];
        cell.layer.borderWidth = 0.5;
        cell.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor;
        cell.selectedBackgroundView = ({
            UIView *v = [[UIView alloc] init];
            v.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.18];
            v;
        });
    } else if (style == BHDesignStyleAMOLED) {
        cell.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.07 alpha:1.0];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = [UIColor colorWithWhite:0.62 alpha:1.0];
        cell.layer.borderWidth = 0.5;
        cell.layer.borderColor = [UIColor colorWithWhite:0.15 alpha:1.0].CGColor;
        cell.selectedBackgroundView = nil;
    } else {
        cell.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
        cell.textLabel.textColor = [UIColor labelColor];
        cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
        cell.selectedBackgroundView = nil;
    }
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 9;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case 0:
            return @"Design / Дизайн";
        case 1:
            return @"Feed";
        case 2:
            return @"Profile";
        case 3:
            return @"Confirm";
        case 4:
            return @"Other";
        case 5:
            return @"Region";
        case 6:
            return @"Live Button Function";
        case 7:
            return @"Playback Speed";
        case 8:
            return @"Developer";
        default:
            break;
    }
    return @"";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case 0: // Design selector section
            return 1;
        case 1: // Feed section
            return 15;
        case 2: // Profile section
            return 4;
        case 3: // Confirm section
            return 4;
        case 4: // Other section
            return 10;
        case 5: // Region section
            return 2;
        case 6: // Live action section
            return 2;
        case 7: // Playback speed section
            return 2;
        case 8: // Developer section
            return 3;
        default:
            return 0;
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        [self styleCell:cell];

        UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Classic", @"Liquid Glass", @"AMOLED"]];
        seg.translatesAutoresizingMaskIntoConstraints = NO;
        seg.selectedSegmentIndex = [self currentDesignStyle];
        [seg addTarget:self action:@selector(designStyleChanged:) forControlEvents:UIControlEventValueChanged];
        if ([self currentDesignStyle] == BHDesignStyleLiquidGlass) {
            seg.selectedSegmentTintColor = [[UIColor colorWithRed:0.20 green:0.68 blue:0.90 alpha:1.0] colorWithAlphaComponent:0.45];
            [seg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateNormal];
            [seg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateSelected];
        }
        [cell.contentView addSubview:seg];
        self.designSegmentedControl = seg;

        [NSLayoutConstraint activateConstraints:@[
            [seg.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:12],
            [seg.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-12],
            [seg.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor constant:10],
            [seg.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-10],
            [seg.heightAnchor constraintEqualToConstant:34]
        ]];
        return cell;
    }

    NSInteger sec = indexPath.section - 1;
    UITableViewCell *resultCell = nil;

    if (sec == 0) {
        switch (indexPath.row) {
            case 0:
                resultCell = [self createSwitchCellWithTitle:@"Hide Ads"
                                                      Detail:@"Hide all ads from the app"
                                                         Key:@"hide_ads"];
                break;
            case 1:
                resultCell = [self createSwitchCellWithTitle:@"Download Button"
                                                      Detail:@"Enable download button for videos"
                                                         Key:@"download_button"];
                break;
            case 2:
                resultCell = [self createSwitchCellWithTitle:@"Share Sheet"
                                                      Detail:@"Enable sharing options in share sheet"
                                                         Key:@"share_sheet"];
                break;
            case 3:
                resultCell = [self createSwitchCellWithTitle:@"Remove Watermark"
                                                      Detail:@"Remove the TikTok watermark from videos"
                                                         Key:@"remove_watermark"];
                break;
            case 4:
                resultCell = [self createSwitchCellWithTitle:@"Show/Hide UI Button"
                                                      Detail:@"Show or hide the UI button"
                                                         Key:@"remove_elements_button"];
                break;
            case 5:
                resultCell = [self createSwitchCellWithTitle:@"Stop Playback"
                                                      Detail:@"Stop video playback automatically"
                                                         Key:@"stop_play"];
                break;
            case 6:
                resultCell = [self createSwitchCellWithTitle:@"Auto Play Next Video"
                                                      Detail:@"Automatically play the next video"
                                                         Key:@"auto_play"];
                break;
            case 7:
                resultCell = [self createSwitchCellWithTitle:@"Show Progress Bar"
                                                      Detail:@"Display progress bar on video playback"
                                                         Key:@"show_porgress_bar"];
                break;
            case 8:
                resultCell = [self createSwitchCellWithTitle:@"Transparent Comments"
                                                      Detail:@"Make comments transparent"
                                                         Key:@"transparent_commnet"];
                break;
            case 9:
                resultCell = [self createSwitchCellWithTitle:@"Show Usernames"
                                                      Detail:@"Display usernames on videos"
                                                         Key:@"show_username"];
                break;
            case 10:
                resultCell = [self createSwitchCellWithTitle:@"Disable Sensitive Content"
                                                      Detail:@"Disable sensitive content filter"
                                                         Key:@"disable_unsensitive"];
                break;
            case 11:
                resultCell = [self createSwitchCellWithTitle:@"Disable Warnings"
                                                      Detail:@"Disable TikTok warnings"
                                                         Key:@"disable_warnings"];
                break;
            case 12:
                resultCell = [self createSwitchCellWithTitle:@"Disable Live Streaming"
                                                      Detail:@"Disable live video streaming"
                                                         Key:@"disable_live"];
                break;
            case 13:
                resultCell = [self createSwitchCellWithTitle:@"Skip Recommendations"
                                                      Detail:@"Skip recommended videos"
                                                         Key:@"skip_recommnedations"];
                break;
            case 14:
                resultCell = [self createSwitchCellWithTitle:@"Upload Region"
                                                      Detail:@"Show Upload Region Flag Next to Username"
                                                         Key:@"upload_region"];
                break;
            default:
                break;
        }
    } else if (sec == 1) {
        switch (indexPath.row) {
            case 0:
                resultCell = [self createSwitchCellWithTitle:@"Profile Save"
                                                      Detail:@"Save profile details to clipboard"
                                                         Key:@"save_profile"];
                break;
            case 1:
                resultCell = [self createSwitchCellWithTitle:@"Profile Copy"
                                                      Detail:@"Copy profile information"
                                                         Key:@"copy_profile_information"];
                break;
            case 2:
                resultCell = [self createSwitchCellWithTitle:@"Video Like Count"
                                                      Detail:@"Show the number of likes on videos"
                                                         Key:@"video_like_count"];
                break;
            case 3:
                resultCell = [self createSwitchCellWithTitle:@"Video Upload Date"
                                                      Detail:@"Show the date videos were uploaded"
                                                         Key:@"video_upload_date"];
                break;
            default:
                break;
        }
    } else if (sec == 2) {
        switch (indexPath.row) {
            case 0:
                resultCell = [self createSwitchCellWithTitle:@"Like Confirmation"
                                                      Detail:@"Confirm before liking a video"
                                                         Key:@"like_confirm"];
                break;
            case 1:
                resultCell = [self createSwitchCellWithTitle:@"Like Comment Confirmation"
                                                      Detail:@"Confirm before liking a comment"
                                                         Key:@"like_comment_confirm"];
                break;
            case 2:
                resultCell = [self createSwitchCellWithTitle:@"Dislike Comment Confirmation"
                                                      Detail:@"Confirm before disliking a comment"
                                                         Key:@"dislike_comment_confirm"];
                break;
            case 3:
                resultCell = [self createSwitchCellWithTitle:@"Follow Confirmation"
                                                      Detail:@"Confirm before following a user"
                                                         Key:@"follow_confirm"];
                break;
            default:
                break;
        }
    } else if (sec == 3) {
        switch (indexPath.row) {
            case 0:
                resultCell = [self createSwitchCellWithTitle:@"Always Open Safari"
                                                      Detail:@"Always open links in Safari"
                                                         Key:@"openInBrowser"];
                break;
            case 1:
                resultCell = [self createSwitchCellWithTitle:@"Enable Fake Changes"
                                                      Detail:@"Enable fake profile changes"
                                                         Key:@"en_fake"];
                break;
            case 2: {
                UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
                [self styleCell:cell];

                UILabel *followerLabel = [[UILabel alloc] init];
                followerLabel.text = @"Follower:";
                followerLabel.font = [UIFont systemFontOfSize:16];
                followerLabel.textColor = ([self currentDesignStyle] == BHDesignStyleClassic) ? [UIColor labelColor] : [UIColor whiteColor];
                followerLabel.translatesAutoresizingMaskIntoConstraints = NO;
                [cell.contentView addSubview:followerLabel];

                UITextField *textField = [[UITextField alloc] init];
                textField.placeholder = @"Enter follower count";
                textField.borderStyle = UITextBorderStyleRoundedRect;
                textField.delegate = self;
                textField.tag = 2;
                textField.returnKeyType = UIReturnKeyDone;
                textField.translatesAutoresizingMaskIntoConstraints = NO;
                [cell.contentView addSubview:textField];

                [NSLayoutConstraint activateConstraints:@[
                    [followerLabel.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:15],
                    [followerLabel.centerYAnchor constraintEqualToAnchor:cell.contentView.centerYAnchor],
                    [followerLabel.widthAnchor constraintEqualToConstant:100],

                    [textField.leadingAnchor constraintEqualToAnchor:followerLabel.trailingAnchor constant:10],
                    [textField.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-15],
                    [textField.centerYAnchor constraintEqualToAnchor:cell.contentView.centerYAnchor],
                    [textField.heightAnchor constraintEqualToConstant:30]
                ]];
                NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
                NSString *savedText = [defaults stringForKey:@"follower_count"];
                if (savedText) {
                    textField.text = savedText;
                }
                return cell;
            }
            case 3: {
                UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
                [self styleCell:cell];

                UILabel *followingLabel = [[UILabel alloc] init];
                followingLabel.text = @"Following:";
                followingLabel.font = [UIFont systemFontOfSize:16];
                followingLabel.textColor = ([self currentDesignStyle] == BHDesignStyleClassic) ? [UIColor labelColor] : [UIColor whiteColor];
                followingLabel.translatesAutoresizingMaskIntoConstraints = NO;
                [cell.contentView addSubview:followingLabel];

                UITextField *textField = [[UITextField alloc] init];
                textField.placeholder = @"Enter following count";
                textField.borderStyle = UITextBorderStyleRoundedRect;
                textField.delegate = self;
                textField.tag = 1;
                textField.returnKeyType = UIReturnKeyDone;
                textField.translatesAutoresizingMaskIntoConstraints = NO;
                [cell.contentView addSubview:textField];

                [NSLayoutConstraint activateConstraints:@[
                    [followingLabel.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:15],
                    [followingLabel.centerYAnchor constraintEqualToAnchor:cell.contentView.centerYAnchor],
                    [followingLabel.widthAnchor constraintEqualToConstant:100],

                    [textField.leadingAnchor constraintEqualToAnchor:followingLabel.trailingAnchor constant:10],
                    [textField.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-15],
                    [textField.centerYAnchor constraintEqualToAnchor:cell.contentView.centerYAnchor],
                    [textField.heightAnchor constraintEqualToConstant:30]
                ]];

                NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
                NSString *savedText = [defaults stringForKey:@"following_count"];
                if (savedText) {
                    textField.text = savedText;
                }
                return cell;
            }
            case 4:
                resultCell = [self createSwitchCellWithTitle:@"Fake Verified"
                                                      Detail:@"Make your account appear verified"
                                                         Key:@"fake_verify"];
                break;
            case 5:
                resultCell = [self createSwitchCellWithTitle:@"Extended Bio"
                                                      Detail:@"Extend bio section of your profile"
                                                         Key:@"extended_bio"];
                break;
            case 6:
                resultCell = [self createSwitchCellWithTitle:@"Extended Comments"
                                                      Detail:@"Extend the length of your comments"
                                                         Key:@"extendedComment"];
                break;
            case 7:
                resultCell = [self createSwitchCellWithTitle:@"Upload HD"
                                                      Detail:@"Upload videos in HD quality"
                                                         Key:@"upload_hd"];
                break;
            case 8:
                resultCell = [self createSwitchCellWithTitle:@"App Lock"
                                                      Detail:@"Lock the app with a passcode"
                                                         Key:@"padlock"];
                break;
            case 9:
                resultCell = [self createSwitchCellWithTitle:@"Enable Flex"
                                                      Detail:@"Developers Only, DON'T touch it if you don't know what you are doing."
                                                         Key:@"flex_enebaled"];
                break;
            default:
                break;
        }
    } else if (sec == 4) {
        switch (indexPath.row) {
            case 0:
                resultCell = [self createSwitchCellWithTitle:@"Enable Region Changing"
                                                      Detail:@"Enable region changing functionality"
                                                         Key:@"en_region"];
                break;
            case 1: {
                NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
                UITableViewCell *regions = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
                regions.textLabel.text = @"Regions";
                NSDictionary *selectedRegion = [defaults dictionaryForKey:@"region"];
                regions.detailTextLabel.text = [NSString stringWithFormat:@"%@", selectedRegion[@"area"]];
                resultCell = regions;
                break;
            }
            default:
                break;
        }
    } else if (sec == 5) {
        switch (indexPath.row) {
            case 0:
                resultCell = [self createSwitchCellWithTitle:@"Live Button Action"
                                                      Detail:@"Change The Default Live Button Action"
                                                         Key:@"en_livefunc"];
                break;
            case 1: {
                NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
                UITableViewCell *liveAction = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
                liveAction.textLabel.text = @"Actions";
                NSString *selectedLiveAction = [defaults valueForKey:@"live_action"];
                NSArray *liveFuncTitles = @[@"Default", @"BHTikTok++ Settings", @"Playback Speed"];
                if (selectedLiveAction != nil) {
                    liveAction.detailTextLabel.text = [NSString stringWithFormat:@"%@", [liveFuncTitles objectAtIndex:[selectedLiveAction integerValue]]];
                }
                resultCell = liveAction;
                break;
            }
            default:
                break;
        }
    } else if (sec == 6) {
        switch (indexPath.row) {
            case 0:
                resultCell = [self createSwitchCellWithTitle:@"Playback Speed"
                                                      Detail:@"Enable Presistent Playback Speed."
                                                         Key:@"playback_en"];
                break;
            case 1: {
                UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
                cell.textLabel.text = @"Speeds";
                NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
                NSString *selectedSpeed = [defaults valueForKey:@"playback_speed"];
                if (selectedSpeed != nil) {
                    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ x", selectedSpeed];
                }
                resultCell = cell;
                break;
            }
        }
    } else if (sec == 7) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
        [self styleCell:cell];
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"Raul Saeed";
                cell.textLabel.textColor = [UIColor colorWithRed:0.20 green:0.68 blue:0.90 alpha:1.0];
                cell.detailTextLabel.text = @"Github Page";
                cell.imageView.image = [UIImage systemImageNamed:@"link"];
                return cell;
            case 1:
                cell.textLabel.text = @"Raul Saeed";
                cell.textLabel.textColor = [UIColor colorWithRed:0.20 green:0.68 blue:0.90 alpha:1.0];
                cell.detailTextLabel.text = @"X Page";
                cell.imageView.image = [UIImage systemImageNamed:@"link"];
                return cell;
            case 2:
                cell.textLabel.text = @"Buy Me A Coffe";
                cell.textLabel.textColor = [UIColor colorWithRed:0.20 green:0.68 blue:0.90 alpha:1.0];
                cell.detailTextLabel.text = @"To keep me Motivated and the Tweak Updated.";
                cell.imageView.tintColor = [UIColor orangeColor];
                cell.imageView.image = [UIImage systemImageNamed:@"mug.fill"];
                return cell;
            default:
                break;
        }
    }

    if (resultCell) {
        [self styleCell:resultCell];
        return resultCell;
    }
    UITableViewCell *fallback = [UITableViewCell new];
    [self styleCell:fallback];
    return fallback;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSInteger sec = indexPath.section - 1;
    if (sec == 4 && indexPath.row == 1) {
        CountryTable *countryTable = [[CountryTable alloc] init];
        UINavigationController *navController = [[UINavigationController alloc] initWithRootViewController:countryTable];
        [self presentViewController:navController animated:YES completion:nil];
    } else if (sec == 5 && indexPath.row == 1) {
        LiveActions *liveActions = [[LiveActions alloc] init];
        UINavigationController *navController = [[UINavigationController alloc] initWithRootViewController:liveActions];
        [self presentViewController:navController animated:YES completion:nil];
    } else if (sec == 6 && indexPath.row == 1) {
        PlaybackSpeed *playbackSpeed = [[PlaybackSpeed alloc] init];
        UINavigationController *navController = [[UINavigationController alloc] initWithRootViewController:playbackSpeed];
        [self presentViewController:navController animated:YES completion:nil];
    } else if (sec == 7 && indexPath.row == 0) {
        NSURL *url = [NSURL URLWithString:@"https://github.com/raulsaeed"];
        if ([[UIApplication sharedApplication] canOpenURL:url]) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        }
    } else if (sec == 7 && indexPath.row == 1) {
        NSURL *url = [NSURL URLWithString:@"https://x.com/Ashad__Saeed"];
        if ([[UIApplication sharedApplication] canOpenURL:url]) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        }
    } else if (sec == 7 && indexPath.row == 2) {
        NSURL *url = [NSURL URLWithString:@"https://buymeacoffee.com/raulsaeed79"];
        if ([[UIApplication sharedApplication] canOpenURL:url]) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        }
    }
}

- (UITableViewCell *)createSwitchCellWithTitle:(NSString *)title Detail:(NSString *)detail Key:(NSString *)key {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];

    UISwitch *switchView = [[UISwitch alloc] init];
    if ([self currentDesignStyle] == BHDesignStyleLiquidGlass) {
        switchView.onTintColor = [UIColor colorWithRed:0.20 green:0.68 blue:0.90 alpha:1.0];
    } else if ([self currentDesignStyle] == BHDesignStyleAMOLED) {
        switchView.onTintColor = [UIColor systemPinkColor];
    }
    [cell.contentView addSubview:switchView];
    cell.accessoryView = switchView;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    switchView.on = [defaults boolForKey:key];
    switchView.accessibilityLabel = key;
    [switchView addTarget:self action:@selector(switchToggled:) forControlEvents:UIControlEventValueChanged];

    cell.textLabel.text = title;
    cell.detailTextLabel.numberOfLines = 0;
    cell.detailTextLabel.text = detail;
    return cell;
}

- (void)switchToggled:(UISwitch *)sender {
    NSString *key = sender.accessibilityLabel;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:sender.isOn forKey:key];
    [defaults synchronize];
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
    if (textField.tag == 1) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setObject:textField.text forKey:@"following_count"];
        [defaults synchronize];
    } else if (textField.tag == 2) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setObject:textField.text forKey:@"follower_count"];
        [defaults synchronize];
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

@end
