#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static NSString *const kWorkerEndpoint = @"https://withered-dust-0ddf.workers.dev";
static NSString *const kBackgroundImageURL = @"https://i.ibb.co/dJGhpB13/IMG-3466.jpg";
static NSString *const kSavedKeyPref = @"BawaGStore_SavedLicenseKey";

static void setMenuBackgroundFromURL(UIView *menuView, NSString *urlString) {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url || !menuView) return;

    menuView.clipsToBounds = YES;

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url
        completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
            if (error || !data) return;
            UIImage *img = [UIImage imageWithData:data];
            if (!img) return;

            dispatch_async(dispatch_get_main_queue(), ^{
                UIImageView *bgView = [[UIImageView alloc] initWithFrame:menuView.bounds];
                bgView.image = img;
                bgView.contentMode = UIViewContentModeScaleAspectFill;
                bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                [menuView insertSubview:bgView atIndex:0];

                UIView *overlay = [[UIView alloc] initWithFrame:menuView.bounds];
                overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];
                overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                [menuView insertSubview:overlay aboveSubview:bgView];
            });
        }];
    [task resume];
}

static NSString *currentDeviceHWID(void) {
    NSString *vendorID = [[[UIDevice currentDevice] identifierForVendor] UUIDString];
    if (vendorID.length > 0) {
        return vendorID;
    }
    return @"IOS-UNKNOWN-HWID";
}

static UIViewController *topViewController(void) {
    UIWindow *keyWindow = nil;
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        if (window.isKeyWindow) {
            keyWindow = window;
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

static void showSimpleAlert(NSString *title, NSString *message, void (^ _Nullable onDismiss)(void)) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *presenter = topViewController();
        if (!presenter) return;

        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                       message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK"
                                                 style:UIAlertActionStyleDefault
                                               handler:^(UIAlertAction * _Nonnull action) {
                                                   if (onDismiss) onDismiss();
                                               }]];
        [presenter presentViewController:alert animated:YES completion:nil];
    });
}

static void verifyKeyWithServer(NSString *licenseKey, void (^completion)(BOOL ok, NSString *statusMessage)) {
    NSString *trimmed = [licenseKey stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        completion(NO, @"Key khali nahi honi chahiye.");
        return;
    }

    NSURL *url = [NSURL URLWithString:kWorkerEndpoint];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"POST";
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];

    NSDictionary *payload = @{
        @"key": trimmed,
        @"hwid": currentDeviceHWID()
    };
    NSData *bodyData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
    request.HTTPBody = bodyData;

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
        completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
            if (error || !data) {
                completion(NO, @"Server se connect nahi ho saka.");
                return;
            }

            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            BOOL valid = [json[@"valid"] boolValue] || [json[@"success"] boolValue];
            NSString *msg = json[@"message"] ?: (valid ? @"Verified" : @"Access Denied");

            if (valid) {
                [[NSUserDefaults standardUserDefaults] setObject:trimmed forKey:kSavedKeyPref];
                [[NSUserDefaults standardUserDefaults] synchronize];
            }
            completion(valid, msg);
        }];
    [task resume];
}

static void presentBawaAuthMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *presenter = topViewController();
        if (!presenter) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                presentBawaAuthMenu();
            });
            return;
        }

        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"BAWA G STORE"
                                                                       message:[NSString stringWithFormat:@"Device: %@", currentDeviceHWID()]
                                                                preferredStyle:UIAlertControllerStyleAlert];

        NSString *savedKey = [[NSUserDefaults standardUserDefaults] stringForKey:kSavedKeyPref];
        [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull textField) {
            textField.placeholder = @"Enter License Key";
            textField.text = savedKey.length > 0 ? savedKey : @"Bawa-G-Store-718-01-A";
            textField.clearButtonMode = UITextFieldViewModeWhileEditing;
        }];

        // Alert container view par background image apply karna
        UIView *menuContainer = alert.view.subviews.firstObject;
        if (menuContainer) {
            setMenuBackgroundFromURL(menuContainer, kBackgroundImageURL);
        }

        UIAlertAction *verifyAction = [UIAlertAction actionWithTitle:@"VERIFY & UNLOCK"
                                                             style:UIAlertActionStyleDefault
                                                           handler:^(UIAlertAction * _Nonnull action) {
                                                               NSString *enteredKey = alert.textFields.firstObject.text ?: @"";
                                                               verifyKeyWithServer(enteredKey, ^(BOOL ok, NSString *statusMessage) {
                                                                   if (ok) {
                                                                       showSimpleAlert(@"BAWA G STORE", statusMessage, nil);
                                                                   } else {
                                                                       showSimpleAlert(@"Access Denied", statusMessage, ^{
                                                                           presentBawaAuthMenu();
                                                                       });
                                                                   }
                                                               });
                                                           }];

        UIAlertAction *exitAction = [UIAlertAction actionWithTitle:@"EXIT"
                                                           style:UIAlertActionStyleDestructive
                                                         handler:^(UIAlertAction * _Nonnull action) {
                                                             exit(0);
                                                         }];

        [alert addAction:verifyAction];
        [alert addAction:exitAction];
        [presenter presentViewController:alert animated:YES completion:nil];
    });
}

__attribute__((constructor))
static void bawaAuthInit(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        presentBawaAuthMenu();
    });
}
