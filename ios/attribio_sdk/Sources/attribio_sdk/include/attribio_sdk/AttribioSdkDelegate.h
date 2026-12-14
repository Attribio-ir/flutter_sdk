#import <Flutter/Flutter.h>
#if __has_include(<AttribioSdk/AttribioSdk.h>)
#import <AttribioSdk/AttribioSdk.h>
#else
#import <Attribio/Attribio.h>
#endif

@interface AttribioSdkDelegate : NSObject<AttribioDelegate>

@property (nonatomic) BOOL shouldLaunchDeferredDeeplink;
@property (nonatomic, weak) FlutterMethodChannel *channel;

+ (id)getInstanceWithSwizzleOfAttributionCallback:(NSString *)swizzleAttributionCallback
                           sessionSuccessCallback:(NSString *)swizzleSessionSuccessCallback
                           sessionFailureCallback:(NSString *)swizzleSessionFailureCallback
                             eventSuccessCallback:(NSString *)swizzleEventSuccessCallback
                             eventFailureCallback:(NSString *)swizzleEventFailureCallback
                         deferredDeeplinkCallback:(NSString *)swizzleDeferredDeeplinkCallback
                             remoteTriggerCallback:(NSString *)swizzleRemoteTriggerCallback
                              skanUpdatedCallback:(NSString *)swizzleSkanUpdatedCallback
            thirdPartySharingSettingsChangedCallback:(NSString *)swizzleThirdPartySharingSettingsChangedCallback
                     shouldLaunchDeferredDeeplink:(BOOL)shouldLaunchDeferredDeeplink
                                    methodChannel:(FlutterMethodChannel *)channel;

+ (void)teardown;

@end
