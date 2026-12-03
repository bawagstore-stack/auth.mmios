#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static NSString *const kWorkerEndpoint = @"https://withered-dust-0ddf.bawagstore.workers.dev";
static NSString *const kBackgroundImageURL = @"https://raw.githubusercontent.com/bawagstore-stack/auth.mmios/main/IMG_3524.jpeg?raw=true";
static NSString *const kGetKeyURL = @"https://bawag.store";
static NSString *const kSavedKeyPref = @"BawaGStore_SavedLicenseKey";

@interface BawaAuthOverlayController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UIImageView *bgImageView;
@property (nonatomic, strong) UITextField *keyField;
@property (nonatomic, strong) UIButton *loginButton;
@property (nonatomic, strong) UIButton *getKeyButton;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation BawaAuthOverlayController

- (NSString *)currentDeviceHWID {
    NSString *vendorID = [[[UIDevice currentDevice] identifierForVendor] UUIDString];
    if (vendorID.length > 0) {
        return vendorID;
    }
    return @"IOS-UNKNOWN-HWID";
}

- (void)loadBackgroundImage {
    NSURL *url = [NSURL URLWithString:kBackgroundImageURL];
    if (!url) return;

    NSURLSessionConfiguration *imgConfig = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    imgConfig.timeoutIntervalForRequest = 15.0;
    imgConfig.timeoutIntervalForResource = 20.0;
    NSURLSession *imgSession = [NSURLSession sessionWithConfiguration:imgConfig];

    NSURLSessionDataTask *task = [imgSession dataTaskWithURL:url
        completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
            if (error || !data || data.length == 0) return;

            dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                UIImage *img = [UIImage imageWithData:data];
                if (!img) return;

                dispatch_async(dispatch_get_main_queue(), ^{
                    self.bgImageView.image = img;
                });
            });
        }];
    [task resume];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    self.bgImageView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    self.bgImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.bgImageView.clipsToBounds = YES;
    self.bgImageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.bgImageView];
    [self loadBackgroundImage];

    CGFloat w = MIN(self.view.bounds.size.width - 56.0, 340.0);
    CGFloat centerY = self.view.bounds.size.height * 0.5;
    CGFloat fieldY = centerY - 24.0;
    CGFloat fieldHeight = 48.0;

    self.keyField = [[UITextField alloc] initWithFrame:CGRectMake((self.view.bounds.size.width - w) * 0.5,
                                                                 fieldY,
                                                                 w,
                                                                 fieldHeight)];
    self.keyField.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
                                     UIViewAutoresizingFlexibleRightMargin |
                                     UIViewAutoresizingFlexibleTopMargin |
                                     UIViewAutoresizingFlexibleBottomMargin;
    self.keyField.delegate = self;
    self.keyField.backgroundColor = [UIColor clearColor];
    self.keyField.textColor = [UIColor whiteColor];
    self.keyField.tintColor = [UIColor whiteColor];
    self.keyField.textAlignment = NSTextAlignmentCenter;
    self.keyField.returnKeyType = UIReturnKeyDone;
    self.keyField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.keyField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.keyField.layer.cornerRadius = 10.0;
    self.keyField.layer.borderWidth = 1.2;
    self.keyField.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.8].CGColor;
    self.keyField.attributedPlaceholder = [[NSAttributedString alloc]
        initWithString:@"Enter Key"
            attributes:@{NSForegroundColorAttributeName: [[UIColor whiteColor] colorWithAlphaComponent:0.75]}];

    NSString *savedKey = [[NSUserDefaults standardUserDefaults] stringForKey:kSavedKeyPref];
    if (savedKey.length > 0) {
        self.keyField.text = savedKey;
    }
    [self.view addSubview:self.keyField];

    CGFloat statusY = fieldY + fieldHeight + 8.0;
    CGFloat statusHeight = 24.0;

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake((self.view.bounds.size.width - w) * 0.5,
                                                                   statusY,
                                                                   w,
                                                                   statusHeight)];
    self.statusLabel.autoresizingMask = self.keyField.autoresizingMask;
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.numberOfLines = 2;
    self.statusLabel.adjustsFontSizeToFitWidth = YES;
    self.statusLabel.minimumScaleFactor = 0.75;
    self.statusLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    self.statusLabel.textColor = [UIColor whiteColor];
    [self.view addSubview:self.statusLabel];

    CGFloat spacing = 12.0;
    CGFloat btnWidth = (w - spacing) * 0.5;
    CGFloat btnY = statusY + statusHeight + 12.0;
    CGFloat leftX = (self.view.bounds.size.width - w) * 0.5;

    self.loginButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.loginButton.frame = CGRectMake(leftX, btnY, btnWidth, 44.0);
    self.loginButton.autoresizingMask = self.keyField.autoresizingMask;
    self.loginButton.backgroundColor = [UIColor clearColor];
    [self.loginButton setTitle:@"Login" forState:UIControlStateNormal];
    [self.loginButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.loginButton.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    self.loginButton.layer.cornerRadius = 10.0;
    self.loginButton.layer.borderWidth = 1.2;
    self.loginButton.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.8].CGColor;
    [self.loginButton addTarget:self action:@selector(onLoginTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.loginButton];

    self.getKeyButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.getKeyButton.frame = CGRectMake(leftX + btnWidth + spacing, btnY, btnWidth, 44.0);
    self.getKeyButton.autoresizingMask = self.keyField.autoresizingMask;
    self.getKeyButton.backgroundColor = [UIColor clearColor];
    [self.getKeyButton setTitle:@"Get Key" forState:UIControlStateNormal];
    [self.getKeyButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.getKeyButton.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    self.getKeyButton.layer.cornerRadius = 10.0;
    self.getKeyButton.layer.borderWidth = 1.2;
    self.getKeyButton.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.8].CGColor;
    [self.getKeyButton addTarget:self action:@selector(onGetKeyTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.getKeyButton];

    UITapGestureRecognizer *tapDismiss = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tapDismiss.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tapDismiss];
}

- (void)dismissKeyboard {
    [self.view endEditing:YES];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self onLoginTapped];
    return YES;
}

- (void)onGetKeyTapped {
    NSURL *url = [NSURL URLWithString:kGetKeyURL];
    if (!url) return;
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)onLoginTapped {
    [self dismissKeyboard];
    NSString *entered = [self.keyField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (entered.length == 0) {
        self.statusLabel.text = @"Enter key first";
        return;
    }

    self.statusLabel.text = @"Checking...";
    self.loginButton.enabled = NO;

    NSString *base = [kWorkerEndpoint stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"/"]];
    NSString *verifyURLString = [NSString stringWithFormat:@"%@/verify", base];
    NSURL *url = [NSURL URLWithString:verifyURLString];
    if (!url) {
        self.loginButton.enabled = YES;
        self.statusLabel.text = @"Invalid endpoint URL";
        return;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:15.0];
    request.HTTPMethod = @"POST";
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];

    NSDictionary *payload = @{
        @"key": entered,
        @"hwid": [self currentDeviceHWID]
    };

    NSError *bodyError = nil;
    NSData *bodyData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:&bodyError];
    if (bodyError || !bodyData) {
        self.loginButton.enabled = YES;
        self.statusLabel.text = @"Payload error";
        return;
    }
    request.HTTPBody = bodyData;

    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.timeoutIntervalForRequest = 15.0;
    config.timeoutIntervalForResource = 20.0;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];

    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
        completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self.loginButton.enabled = YES;

                if (error) {
                    self.statusLabel.text = [NSString stringWithFormat:@"Connection failed (%ld)", (long)error.code];
                    return;
                }

                NSHTTPURLResponse *httpResp = (NSHTTPURLResponse *)response;
                if (httpResp && (httpResp.statusCode < 200 || httpResp.statusCode >= 300)) {
                    self.statusLabel.text = [NSString stringWithFormat:@"Server error (%ld)", (long)httpResp.statusCode];
                    return;
                }

                if (!data || data.length == 0) {
                    self.statusLabel.text = @"Empty response";
                    return;
                }

                NSError *jsonError = nil;
                id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
                if (jsonError || ![parsed isKindOfClass:[NSDictionary class]]) {
                    self.statusLabel.text = @"Invalid server response";
                    return;
                }

                NSDictionary *json = (NSDictionary *)parsed;
                BOOL valid = ([json[@"valid"] respondsToSelector:@selector(boolValue)] && [json[@"valid"] boolValue]) ||
                             ([json[@"success"] respondsToSelector:@selector(boolValue)] && [json[@"success"] boolValue]);

                NSString *msg = [json[@"message"] isKindOfClass:[NSString class]]
                    ? json[@"message"]
                    : (valid ? @"Verified" : @"Access Denied");

                if (valid) {
                    [[NSUserDefaults standardUserDefaults] setObject:entered forKey:kSavedKeyPref];
                    [[NSUserDefaults standardUserDefaults] synchronize];
                    [self dismissViewControllerAnimated:YES completion:nil];
                } else {
                    self.statusLabel.text = msg;
                }
            });
        }];
    [task resume];
}

@end

static UIViewController *bawaTopVC(void) {
    UIWindow *keyWindow = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.isKeyWindow) {
            keyWindow = w;
            break;
        }
    }
    if (!keyWindow) {
        keyWindow = [UIApplication sharedApplication].windows.firstObject;
    }
    UIViewController *top = keyWindow.rootViewController;
    while (top.presentedViewController) {
        top = top.presentedViewController;
    }
    return top;
}

static void presentBawaAuthScreen(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *presenter = bawaTopVC();
        if (!presenter) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                presentBawaAuthScreen();
            });
            return;
        }

        BawaAuthOverlayController *vc = [[BawaAuthOverlayController alloc] init];
        vc.modalPresentationStyle = UIModalPresentationFullScreen;
        [presenter presentViewController:vc animated:NO completion:nil];
    });
}

__attribute__((constructor))
static void bawaAuthInit(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        presentBawaAuthScreen();
    });
}
