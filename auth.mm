#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static NSString *const kAuthWorkerBaseURL = @"https://withered-dust-0ddf.bawagstore.workers.dev";
static NSString *const kSavedKeyDefaults = @"BAWA_G_STORE_SAVED_KEY";

@interface BawaAuthManager : NSObject
+ (instancetype)shared;
- (void)showLoginPromptIfNeeded;
@end

@implementation BawaAuthManager

+ (instancetype)shared {
    static BawaAuthManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[BawaAuthManager alloc] init];
    });
    return instance;
}

- (NSString *)deviceHWID {
    NSUUID *vendorID = [[UIDevice currentDevice] identifierForVendor];
    if (vendorID) {
        return [vendorID UUIDString];
    }
    NSString *fallback = [[NSUserDefaults standardUserDefaults] stringForKey:@"BAWA_FALLBACK_HWID"];
    if (!fallback) {
        fallback = [[NSUUID UUID] UUIDString];
        [[NSUserDefaults standardUserDefaults] setObject:fallback forKey:@"BAWA_FALLBACK_HWID"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
    return fallback;
}

- (UIViewController *)topViewController {
    UIWindow *keyWindow = nil;
    if (@available(iOS 13.0, *)) {
        for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive) {
                for (UIWindow *win in scene.windows) {
                    if (win.isKeyWindow) {
                        keyWindow = win;
                        break;
                    }
                }
            }
            if (keyWindow) break;
        }
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (!keyWindow) {
        keyWindow = [UIApplication sharedApplication].keyWindow;
    }
#pragma clang diagnostic pop

    UIViewController *vc = keyWindow.rootViewController;
    while (vc.presentedViewController) {
        vc = vc.presentedViewController;
    }
    return vc;
}

- (void)showAlertTitle:(NSString *)title message:(NSString *)message retry:(BOOL)canRetry {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *topVC = [self topViewController];
        if (!topVC) return;

        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                       message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];
        if (canRetry) {
            UIAlertAction *retryAction = [UIAlertAction actionWithTitle:@"Enter Key"
                                                                  style:UIAlertActionStyleDefault
                                                                handler:^(__unused UIAlertAction *action) {
                [self presentKeyInputAlertWithPrefill:[[NSUserDefaults standardUserDefaults] stringForKey:kSavedKeyDefaults]];
            }];
            [alert addAction:retryAction];
        }

        UIAlertAction *exitAction = [UIAlertAction actionWithTitle:@"Close"
                                                               style:UIAlertActionStyleDestructive
                                                             handler:^(__unused UIAlertAction *action) {
            exit(0);
        }];
        [alert addAction:exitAction];
        [topVC presentViewController:alert animated:YES completion:nil];
    });
}

- (void)presentKeyInputAlertWithPrefill:(NSString *)prefill {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *topVC = [self topViewController];
        if (!topVC) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self presentKeyInputAlertWithPrefill:prefill];
            });
            return;
        }

        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"BAWA G STORE"
                                                                       message:@"Enter your access key to continue"
                                                                preferredStyle:UIAlertControllerStyleAlert];

        [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull textField) {
            textField.placeholder = @"Bawa-G-Store-XXXX";
            textField.text = prefill ?: @"";
            textField.clearButtonMode = UITextFieldViewModeWhileEditing;
            textField.autocapitalizationType = UITextAutocapitalizationTypeNone;
            textField.autocorrectionType = UITextAutocorrectionTypeNo;
        }];

        UIAlertAction *verifyAction = [UIAlertAction actionWithTitle:@"Verify"
                                                               style:UIAlertActionStyleDefault
                                                             handler:^(__unused UIAlertAction *action) {
            NSString *enteredKey = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (enteredKey.length == 0) {
                [self showAlertTitle:@"Missing Key" message:@"Please enter a valid license key." retry:YES];
                return;
            }
            [self verifyKey:enteredKey hwid:[self deviceHWID]];
        }];

        UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:@"Exit"
                                                               style:UIAlertActionStyleCancel
                                                             handler:^(__unused UIAlertAction *action) {
            exit(0);
        }];

        [alert addAction:verifyAction];
        [alert addAction:cancelAction];
        [topVC presentViewController:alert animated:YES completion:nil];
    });
}

- (void)verifyKey:(NSString *)key hwid:(NSString *)hwid {
    NSURLComponents *components = [NSURLComponents componentsWithString:kAuthWorkerBaseURL];
    components.queryItems = @[
        [NSURLQueryItem queryItemWithName:@"key" value:key],
        [NSURLQueryItem queryItemWithName:@"hwid" value:hwid]
    ];

    NSURL *url = components.URL;
    if (!url) {
        [self showAlertTitle:@"Auth Error" message:@"Invalid verification endpoint." retry:YES];
        return;
    }

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url
                                                           completionHandler:^(NSData * _Nullable data,
                                                                               NSURLResponse * _Nullable response,
                                                                               NSError * _Nullable error) {
        if (error || !data) {
            [self showAlertTitle:@"Network Error" message:@"Unable to reach authentication server." retry:YES];
            return;
        }

        NSError *jsonError = nil;
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (jsonError || ![json isKindOfClass:[NSDictionary class]]) {
            [self showAlertTitle:@"Server Error" message:@"Invalid response from server." retry:YES];
            return;
        }

        NSString *status = [json[@"status"] isKindOfClass:[NSString class]] ? json[@"status"] : @"";
        NSString *message = [json[@"message"] isKindOfClass:[NSString class]] ? json[@"message"] : @"Authentication failed";

        if ([status isEqualToString:@"success"]) {
            [[NSUserDefaults standardUserDefaults] setObject:key forKey:kSavedKeyDefaults];
            [[NSUserDefaults standardUserDefaults] synchronize];

            dispatch_async(dispatch_get_main_queue(), ^{
                UIViewController *topVC = [self topViewController];
                if (topVC) {
                    UIAlertController *okAlert = [UIAlertController alertControllerWithTitle:@"Verified"
                                                                                     message:@"Welcome to BAWA G STORE!"
                                                                              preferredStyle:UIAlertControllerStyleAlert];
                    [okAlert addAction:[UIAlertAction actionWithTitle:@"Continue" style:UIAlertActionStyleDefault handler:nil]];
                    [topVC presentViewController:okAlert animated:YES completion:nil];
                }
            });
        } else {
            [self showAlertTitle:@"Access Denied" message:message retry:YES];
        }
    }];
    [task resume];
}

- (void)showLoginPromptIfNeeded {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSString *savedKey = [[NSUserDefaults standardUserDefaults] stringForKey:kSavedKeyDefaults];
        if (savedKey.length > 0) {
            [self verifyKey:savedKey hwid:[self deviceHWID]];
        } else {
            [self presentKeyInputAlertWithPrefill:@""];
        }
    });
}

@end

__attribute__((constructor))
static void bawa_dylib_init(void) {
    [[BawaAuthManager shared] showLoginPromptIfNeeded];
}
