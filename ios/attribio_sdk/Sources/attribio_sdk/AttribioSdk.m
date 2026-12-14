#import "./include/attribio_sdk/AttribioSdk.h"
#import "./include/attribio_sdk/AttribioSdkDelegate.h"
#if __has_include(<AttribioSdk/AttribioSdk.h>)
#import <AttribioSdk/AttribioSdk.h>
#else
#import <Attribio/Attribio.h>
#endif

static NSString * const CHANNEL_API_NAME = @"com.attribio.sdk/api";
static NSString * const DIRECT_DEEPLINK_CALLBACK_NAME = @"ykt-direct-deeplink";

@interface AttribioSdk ()

@property (nonatomic, retain) FlutterMethodChannel *channel;
@property (nonatomic, assign) BOOL isSdkInitialized;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *cachedDirectDeeplinks;

- (void)processDeeplinkWithUrl:(NSURL *)deeplinkUrl referrer:(NSURL *)referrer;
- (void)processCapturedDeeplinkWithUrl:(NSURL *)deeplinkUrl referrer:(NSURL *)referrer;
- (void)dispatchOrCacheDirectDeeplink:(NSDictionary *)deeplinkMap;
- (void)flushCachedDirectDeeplinks;

@end

@implementation AttribioSdk

#pragma mark - Flutter methods

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    FlutterMethodChannel *channel = [FlutterMethodChannel methodChannelWithName:CHANNEL_API_NAME
                                                                binaryMessenger:[registrar messenger]];
    AttribioSdk *instance = [[AttribioSdk alloc] init];
    instance.channel = channel;
    instance.isSdkInitialized = NO;
    instance.cachedDirectDeeplinks = [NSMutableArray array];
    [registrar addMethodCallDelegate:instance channel:channel];
    [registrar addApplicationDelegate:instance];
#if ATTRIBIO_FLUTTER_HAS_SCENE_LIFECYCLE
    id registrarObject = registrar;
    if ([registrarObject respondsToSelector:@selector(addSceneDelegate:)]) {
        [registrarObject addSceneDelegate:instance];
    }
#endif
}

- (void)dealloc {
    [self.channel setMethodCallHandler:nil];
    self.channel = nil;
    [self.cachedDirectDeeplinks removeAllObjects];
    self.cachedDirectDeeplinks = nil;
}

#pragma mark - iOS app lifecycle methods

- (BOOL)application:(UIApplication *)application
            openURL:(NSURL *)url
            options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options {
    [self processCapturedDeeplinkWithUrl:url referrer:nil];
    return NO;
}

- (BOOL)application:(UIApplication *)application
            openURL:(NSURL *)url
  sourceApplication:(NSString *)sourceApplication
         annotation:(id)annotation {
    [self processCapturedDeeplinkWithUrl:url referrer:nil];
    return NO;
}

- (BOOL)application:(UIApplication *)application
continueUserActivity:(NSUserActivity *)userActivity
 restorationHandler:(void (^)(NSArray * _Nullable))restorationHandler {
    if ([self isFieldValid:userActivity]
        && [userActivity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
        [self processCapturedDeeplinkWithUrl:userActivity.webpageURL referrer:userActivity.referrerURL];
    }
    return NO;
}

#if ATTRIBIO_FLUTTER_HAS_SCENE_LIFECYCLE
- (BOOL)scene:(UIScene *)scene
willConnectToSession:(UISceneSession *)session
      options:(UISceneConnectionOptions *)connectionOptions API_AVAILABLE(ios(13.0)) {
    if (connectionOptions == nil) {
        return NO;
    }

    for (NSUserActivity *userActivity in connectionOptions.userActivities) {
        if (![self isFieldValid:userActivity]) {
            continue;
        }
        if (![userActivity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
            continue;
        }
        [self processCapturedDeeplinkWithUrl:userActivity.webpageURL referrer:userActivity.referrerURL];
    }

    for (UIOpenURLContext *urlContext in connectionOptions.URLContexts) {
        if (![self isFieldValid:urlContext.URL]) {
            continue;
        }
        [self processCapturedDeeplinkWithUrl:urlContext.URL referrer:nil];
    }

    return NO;
}

- (BOOL)scene:(UIScene *)scene
openURLContexts:(NSSet<UIOpenURLContext *> *)URLContexts API_AVAILABLE(ios(13.0)) {
    for (UIOpenURLContext *urlContext in URLContexts) {
        if (![self isFieldValid:urlContext.URL]) {
            continue;
        }
        [self processCapturedDeeplinkWithUrl:urlContext.URL referrer:nil];
    }
    return NO;
}

- (BOOL)scene:(UIScene *)scene
continueUserActivity:(NSUserActivity *)userActivity API_AVAILABLE(ios(13.0)) {
    if (![self isFieldValid:userActivity]) {
        return NO;
    }
    if (![userActivity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
        return NO;
    }
    [self processCapturedDeeplinkWithUrl:userActivity.webpageURL referrer:userActivity.referrerURL];
    return NO;
}
#endif

- (void)handleMethodCall:(FlutterMethodCall *)call result:(FlutterResult)result {
    if ([@"initSdk" isEqualToString:call.method]) {
        [self initSdk:call withResult:result];
    } else if ([@"trackPageView" isEqualToString:call.method]) {
        [Attribio trackPageView:call.arguments[@"pageName"]];
        result(nil);
    } else if ([@"trackCustomEvent" isEqualToString:call.method]) {
        [Attribio trackCustomEvent:call.arguments[@"eventId"]];
        result(nil);
    } else if ([@"trackAnalyticsEvent" isEqualToString:call.method]) {
        // The iOS SDK has no analytics events yet, so the call is accepted and ignored.
        result(nil);
    } else if ([@"enable" isEqualToString:call.method]) {
        [Attribio enable];
    } else if ([@"disable" isEqualToString:call.method]) {
        [Attribio disable];
    } else if ([@"gdprForgetMe" isEqualToString:call.method]) {
        [self gdprForgetMe:call withResult:result];
    } else if ([@"getAttribution" isEqualToString:call.method]) {
        [self getAttribution:call withResult:result];
    } else if ([@"getAttributionWithTimeout" isEqualToString:call.method]) {
        [self getAttributionWithTimeout:call withResult:result];
    } else if ([@"getIdfa" isEqualToString:call.method]) {
        [self getIdfa:call withResult:result];
    } else if ([@"getIdfv" isEqualToString:call.method]) {
        [self getIdfv:call withResult:result];
    } else if ([@"getSdkVersion" isEqualToString:call.method]) {
        [self getSdkVersion:call withResult:result];
    } else if ([@"switchToOfflineMode" isEqualToString:call.method]) {
        [Attribio switchToOfflineMode];
    } else if ([@"switchBackToOnlineMode" isEqualToString:call.method]) {
        [Attribio switchBackToOnlineMode];
    } else if ([@"appWillOpenUrl" isEqualToString:call.method]) {
        [self processDeeplink:call withResult:result];
    } else if ([@"requestAppTrackingAuthorization" isEqualToString:call.method]) {
        [self requestAppTrackingAuthorization:call withResult:result];
    } else if ([@"getAppTrackingAuthorizationStatus" isEqualToString:call.method]) {
        [self getAppTrackingAuthorizationStatus:call withResult:result];
    } else if ([@"updateSkanConversionValue" isEqualToString:call.method ]){
        [self updateSkanConversionValue:call withResult:result];
    }  else if ([@"endFirstSessionDelay" isEqualToString:call.method ]){
        [self endFirstSessionDelay:call withResult:result];
    }  else if ([@"enableCoppaComplianceInDelay" isEqualToString:call.method ]){
        [self enableCoppaComplianceInDelay:call withResult:result];
    }  else if ([@"disableCoppaComplianceInDelay" isEqualToString:call.method ]){
        [self disableCoppaComplianceInDelay:call withResult:result];
    }  else if ([@"enablePlayStoreKidsComplianceInDelay" isEqualToString:call.method ]){
        [self enablePlayStoreKidsComplianceInDelay:call withResult:result];
    }  else if ([@"disablePlayStoreKidsComplianceInDelay" isEqualToString:call.method ]){
        [self disablePlayStoreKidsComplianceInDelay:call withResult:result];
    }  else if ([@"setExternalDeviceIdInDelay" isEqualToString:call.method ]){
        [self setExternalDeviceIdInDelay:call withResult:result];
    } else if ([@"isEnabled" isEqualToString:call.method]) {
        [Attribio isEnabledWithCompletionHandler:^(BOOL isEnabled) {
            result(@(isEnabled));
        }];
    } else if ([@"getAdid" isEqualToString:call.method]) {
        [Attribio adidWithCompletionHandler:^(NSString * _Nullable adid) {
            result(adid);
        }];
    } else if ([@"getAdidWithTimeout" isEqualToString:call.method]) {
        [self getAdidWithTimeout:call withResult:result];
    } else if ([@"getThirdPartySharingSettingsWithTimeout" isEqualToString:call.method]) {
        [self getThirdPartySharingSettingsWithTimeout:call withResult:result];
    } else if ([@"processDeeplink" isEqualToString:call.method]) {
        [self processDeeplink:call withResult:result];
    } else if ([@"processAndResolveDeeplink" isEqualToString:call.method]) {
        [self processAndResolveDeeplink:call withResult:result];
    } else if ([@"getLastDeeplink" isEqualToString:call.method]) {
        [self getLastDeeplink:call withResult:result];
    } else if ([@"getGoogleAdId" isEqualToString:call.method]) {
        [self getGoogleAdId:call withResult:result];
    } else if ([@"onResume" isEqualToString:call.method]) {
        [Attribio trackSubsessionStart];
    } else if ([@"onPause" isEqualToString:call.method]) {
        [Attribio trackSubsessionEnd];
    } else if ([@"setTestOptions" isEqualToString:call.method]) {
        [self setTestOptions:call withResult:result];
    } else {
        result(FlutterMethodNotImplemented);
    }
}

#pragma mark - Common methods

- (void)initSdk:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSString *appId = call.arguments[@"appId"];
    NSString *environment = call.arguments[@"environment"];
    NSString *logLevel = call.arguments[@"logLevel"];
    NSString *sdkPrefix = call.arguments[@"sdkPrefix"];
    NSString *defaultTracker = call.arguments[@"defaultTracker"];
    NSString *externalDeviceId = call.arguments[@"externalDeviceId"];
    NSString *strUrlStrategyDomainsJson = call.arguments[@"urlStrategyDomains"];
    BOOL isDataResidency = [call.arguments[@"isDataResidency"] boolValue];
    BOOL useSubdomains = [call.arguments[@"useSubdomains"] boolValue];
    NSString *attConsentWaitingInterval = call.arguments[@"attConsentWaitingInterval"];
    NSString *isSendingInBackgroundEnabled = call.arguments[@"isSendingInBackgroundEnabled"];
    NSInteger eventDeduplicationIdsMaxSize = [call.arguments[@"eventDeduplicationIdsMaxSize"] integerValue];
    NSString *isCostDataInAttributionEnabled = call.arguments[@"isCostDataInAttributionEnabled"];
    NSString *isCoppaComplianceEnabled = call.arguments[@"isCoppaComplianceEnabled"];
    NSString *isFirstSessionDelayEnabled = call.arguments[@"isFirstSessionDelayEnabled"];
    NSString *isAppTrackingTransparencyUsageEnabled = call.arguments[@"isAppTrackingTransparencyUsageEnabled"];
    NSString *isLinkMeEnabled = call.arguments[@"isLinkMeEnabled"];
    NSString *isAdServicesEnabled = call.arguments[@"isAdServicesEnabled"];
    NSString *isIdfaReadingEnabled = call.arguments[@"isIdfaReadingEnabled"];
    NSString *isIdfvReadingEnabled = call.arguments[@"isIdfvReadingEnabled"];
    NSString *strStoreInfoJson = call.arguments[@"storeInfo"];
    NSString *isSkanAttributionEnabled = call.arguments[@"isSkanAttributionEnabled"];
    NSString *isDeviceIdsReadingOnceEnabled = call.arguments[@"isDeviceIdsReadingOnceEnabled"];
    NSString *isFbIdReadingEnabled = call.arguments[@"isFbIdReadingEnabled"];
    NSString *isDeviceIdsReadingEnabled = call.arguments[@"isDeviceIdsReadingEnabled"];
    NSString *dartAttributionCallback = call.arguments[@"attributionCallback"];
    NSString *dartSessionSuccessCallback = call.arguments[@"sessionSuccessCallback"];
    NSString *dartSessionFailureCallback = call.arguments[@"sessionFailureCallback"];
    NSString *dartEventSuccessCallback = call.arguments[@"eventSuccessCallback"];
    NSString *dartEventFailureCallback = call.arguments[@"eventFailureCallback"];
    NSString *dartDeferredDeeplinkCallback = call.arguments[@"deferredDeeplinkCallback"];
    NSString *dartRemoteTriggerCallback = call.arguments[@"remoteTriggerCallback"];
    NSString *dartSkanUpdatedCallback = call.arguments[@"skanUpdatedCallback"];
    NSString *dartThirdPartySharingSettingsChangedCallback = call.arguments[@"thirdPartySharingSettingsChangedCallback"];
    BOOL allowSuppressLogLevel = NO;
    BOOL launchDeferredDeeplink = YES;
    if (call.arguments[@"isDeferredDeeplinkOpeningEnabled"] != nil) {
        launchDeferredDeeplink = [call.arguments[@"isDeferredDeeplinkOpeningEnabled"] boolValue];
    }

    // suppress log level
    if ([self isFieldValid:logLevel]) {
        if ([YKTLogger logLevelFromString:[logLevel lowercaseString]] == YKTLogLevelSuppress) {
            allowSuppressLogLevel = YES;
        }
    }

    YKTConfig *attribioConfig = [[YKTConfig alloc] initWithAppId:appId
                                                     environment:environment
                                                suppressLogLevel:allowSuppressLogLevel];
    // SDK prefix
    if ([self isFieldValid:sdkPrefix]) {
        [attribioConfig setSdkPrefix:sdkPrefix];
    }

    // log level
    if ([self isFieldValid:logLevel]) {
        [attribioConfig setLogLevel:[YKTLogger logLevelFromString:[logLevel lowercaseString]]];
    }

    // LinkMe
    if ([self isFieldValid:isLinkMeEnabled]) {
        if ([isLinkMeEnabled boolValue] == YES) {
            [attribioConfig enableLinkMe];
        }
    }

    // COPPA compliance
    if ([self isFieldValid:isCoppaComplianceEnabled]) {
        if ([isCoppaComplianceEnabled boolValue] == YES) {
            [attribioConfig enableCoppaCompliance];
        }
    }

    // first session delay
    if ([self isFieldValid:isFirstSessionDelayEnabled]) {
        if ([isFirstSessionDelayEnabled boolValue] == YES) {
            [attribioConfig enableFirstSessionDelay];
        }
    }

    // ATT usage
    if ([self isFieldValid:isAppTrackingTransparencyUsageEnabled]) {
        if ([isAppTrackingTransparencyUsageEnabled boolValue] == NO) {
            [attribioConfig disableAppTrackingTransparencyUsage];
        }
    }

    // default tracker
    if ([self isFieldValid:defaultTracker]) {
        [attribioConfig setDefaultTracker:defaultTracker];
    }

    // external device ID
    if ([self isFieldValid:externalDeviceId]) {
        [attribioConfig setExternalDeviceId:externalDeviceId];
    }

    // store info
    if ([self isFieldValid:strStoreInfoJson]) {
        NSData *jsonData = [strStoreInfoJson dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *storeInfoDict = [NSJSONSerialization JSONObjectWithData:jsonData
                                                                      options:0
                                                                        error:nil];
        NSString *storeName = storeInfoDict[@"storeName"];
        if ([self isFieldValid:storeName]) {
            YKTStoreInfo *yktStoreInfo = [[YKTStoreInfo alloc] initWithStoreName:storeName];
            NSString *storeAppId = storeInfoDict[@"storeAppId"];
            if ([self isFieldValid:storeAppId]) {
                [yktStoreInfo setStoreAppId:storeAppId];
            }
            [attribioConfig setStoreInfo:yktStoreInfo];
        }
    }

    // URL strategy
    if ([self isFieldValid:strUrlStrategyDomainsJson]) {
        NSData *data = [strUrlStrategyDomainsJson dataUsingEncoding:NSUTF8StringEncoding];
        NSArray *urlStrategyDomainsArray = [NSJSONSerialization JSONObjectWithData:data
                                                                           options:NSJSONReadingMutableContainers
                                                                             error:nil];
        [attribioConfig setUrlStrategy:urlStrategyDomainsArray
                       useSubdomains:useSubdomains
                     isDataResidency:isDataResidency];
    }

    // sending in background
    if ([self isFieldValid:isSendingInBackgroundEnabled]) {
        if ([isSendingInBackgroundEnabled boolValue] == YES) {
            [attribioConfig enableSendingInBackground];
        }
    }

    // event deduplication
    if (eventDeduplicationIdsMaxSize > 0) {
        [attribioConfig setEventDeduplicationIdsMaxSize:eventDeduplicationIdsMaxSize];
    }

    // cost data in attribution callback
    if ([self isFieldValid:isCostDataInAttributionEnabled]) {
        if ([isCostDataInAttributionEnabled boolValue] == YES) {
            [attribioConfig enableCostDataInAttribution];
        }
    }

    // AdServices.framework interaction
    if ([self isFieldValid:isAdServicesEnabled]) {
        if ([isAdServicesEnabled boolValue] == NO) {
            [attribioConfig disableAdServices];
        }
    }

    // IDFA reading
    if ([self isFieldValid:isIdfaReadingEnabled]) {
        if ([isIdfaReadingEnabled boolValue] == NO) {
            [attribioConfig disableIdfaReading];
        }
    }

    // IDFV reading
    if ([self isFieldValid:isIdfvReadingEnabled]) {
        if ([isIdfvReadingEnabled boolValue] == NO) {
            [attribioConfig disableIdfvReading];
        }
    }

    // FB ID reading
    if ([self isFieldValid:isFbIdReadingEnabled]) {
        if ([isFbIdReadingEnabled boolValue] == NO) {
            [attribioConfig disableFbIdReading];
        }
    }

    // all device IDs reading
    if ([self isFieldValid:isDeviceIdsReadingEnabled]) {
        if ([isDeviceIdsReadingEnabled boolValue] == NO) {
            [attribioConfig disableDeviceIdsReading];
        }
    }

    // SKAdNetwork attribution
    if ([self isFieldValid:isSkanAttributionEnabled]) {
        if ([isSkanAttributionEnabled boolValue] == NO) {
            [attribioConfig disableSkanAttribution];
        }
    }

    // read device info once
    if ([self isFieldValid:isDeviceIdsReadingOnceEnabled]) {
        if ([isDeviceIdsReadingOnceEnabled boolValue] == YES) {
            [attribioConfig enableDeviceIdsReadingOnce];
        }
    }

    // ATT consent delay
    if ([self isFieldValid:attConsentWaitingInterval]) {
        [attribioConfig setAttConsentWaitingInterval:[attConsentWaitingInterval intValue]];
    }

    // callbacks
    if (dartAttributionCallback != nil
        || dartSessionSuccessCallback != nil
        || dartSessionFailureCallback != nil
        || dartEventSuccessCallback != nil
        || dartEventFailureCallback != nil
        || dartDeferredDeeplinkCallback != nil
        || dartRemoteTriggerCallback != nil
        || dartSkanUpdatedCallback != nil
        || dartThirdPartySharingSettingsChangedCallback != nil) {
        [attribioConfig setDelegate:
         [AttribioSdkDelegate getInstanceWithSwizzleOfAttributionCallback:dartAttributionCallback
                                                 sessionSuccessCallback:dartSessionSuccessCallback
                                                 sessionFailureCallback:dartSessionFailureCallback
                                                   eventSuccessCallback:dartEventSuccessCallback
                                                   eventFailureCallback:dartEventFailureCallback
                                               deferredDeeplinkCallback:dartDeferredDeeplinkCallback
                                                remoteTriggerCallback:dartRemoteTriggerCallback
                                                    skanUpdatedCallback:dartSkanUpdatedCallback
                            thirdPartySharingSettingsChangedCallback:dartThirdPartySharingSettingsChangedCallback
                                           shouldLaunchDeferredDeeplink:launchDeferredDeeplink
                                                          methodChannel:self.channel]];
    }

    // start SDK
    [Attribio initSdk:attribioConfig];
    self.isSdkInitialized = YES;
    [self flushCachedDirectDeeplinks];
    result(nil);
}

- (void)processDeeplink:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSString *deeplink = call.arguments[@"deeplink"];
    NSString *referrer = call.arguments[@"referrer"];

    if ([self isFieldValid:deeplink]) {
        NSURL *urlDeeplink = [NSURL URLWithString:deeplink];
        NSURL *urlReferrer = nil;
        if ([self isFieldValid:referrer]) {
            urlReferrer = [NSURL URLWithString:referrer];
        }
        [self processDeeplinkWithUrl:urlDeeplink referrer:urlReferrer];
    }
}

- (void)processAndResolveDeeplink:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSString *deeplink = call.arguments[@"deeplink"];
    NSString *referrer = call.arguments[@"referrer"];

    if ([self isFieldValid:deeplink]) {
        NSURL *urlDeeplink = [NSURL URLWithString:deeplink];
        YKTDeeplink *deeplink = [[YKTDeeplink alloc] initWithDeeplink:urlDeeplink];
        if ([self isFieldValid:referrer]) {
            NSURL *urlReferrer = [NSURL URLWithString:referrer];
            [deeplink setReferrer:urlReferrer];
        }
        [Attribio processAndResolveDeeplink:deeplink
                    withCompletionHandler:^(NSString * _Nullable resolvedLink) {
            if (![self isFieldValid:resolvedLink]) {
                result(nil);
            } else {
                result(resolvedLink);
            }
        }];
    }
}

- (void)gdprForgetMe:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio gdprForgetMe];
    result(nil);
}

- (void)enable:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio enable];
    result(nil);
}

- (void)disable:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio disable];
    result(nil);
}

- (void)switchToOfflineMode:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio switchToOfflineMode];
    result(nil);
}

- (void)switchBackToOnlineMode:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio switchBackToOnlineMode];
    result(nil);
}

- (void)endFirstSessionDelay:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio endFirstSessionDelay];
    result(nil);
}

- (void)enableCoppaComplianceInDelay:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio enableCoppaComplianceInDelay];
    result(nil);
}

- (void)disableCoppaComplianceInDelay:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio disableCoppaComplianceInDelay];
    result(nil);
}

- (void)setExternalDeviceIdInDelay:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSString *externalDeviceId = call.arguments[@"externalDeviceId"];
    if ([self isFieldValid:externalDeviceId]) {
        [Attribio setExternalDeviceIdInDelay:externalDeviceId];
    }
    result(nil);
}

- (void)getAttribution:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio attributionWithCompletionHandler:^(YKTAttribution * _Nullable attribution) {
        NSMutableDictionary *dictionary = [NSMutableDictionary dictionary];
        if (attribution == nil) {
            result(dictionary);
        }

        [self addValueOrEmpty:attribution.trackerToken withKey:@"trackerToken" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.trackerName withKey:@"trackerName" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.network withKey:@"network" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.campaign withKey:@"campaign" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.creative withKey:@"creative" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.adgroup withKey:@"adgroup" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.clickLabel withKey:@"clickLabel" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.costType withKey:@"costType" toDictionary:dictionary];
        [self addNumberOrEmpty:attribution.costAmount withKey:@"costAmount" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.costCurrency withKey:@"costCurrency" toDictionary:dictionary];
        if (attribution.jsonResponse != nil) {
            NSData *dataJsonResponse = [NSJSONSerialization dataWithJSONObject:attribution.jsonResponse
                                                                       options:0
                                                                         error:nil];
            NSString *stringJsonResponse = [[NSString alloc] initWithBytes:[dataJsonResponse bytes]
                                                                length:[dataJsonResponse length]
                                                              encoding:NSUTF8StringEncoding];
            [self addValueOrEmpty:stringJsonResponse withKey:@"jsonResponse" toDictionary:dictionary];
        } else {
            [self addValueOrEmpty:@"" withKey:@"jsonResponse" toDictionary:dictionary];
        }
        result(dictionary);
    }];
}

- (void)getAttributionWithTimeout:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSNumber *timeoutInMilliseconds = call.arguments[@"timeoutInMilliseconds"];
    if (timeoutInMilliseconds == nil) {
        result([FlutterError errorWithCode:@"INVALID_ARGUMENT"
                                   message:@"timeoutInMilliseconds is required"
                                   details:nil]);
        return;
    }

    NSInteger timeoutMs = [timeoutInMilliseconds integerValue];
    [Attribio attributionWithTimeout:timeoutMs completionHandler:^(YKTAttribution * _Nullable attribution) {
        if (attribution == nil) {
            result(nil);
            return;
        }
        NSMutableDictionary *dictionary = [NSMutableDictionary dictionary];
        [self addValueOrEmpty:attribution.trackerToken withKey:@"trackerToken" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.trackerName withKey:@"trackerName" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.network withKey:@"network" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.campaign withKey:@"campaign" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.creative withKey:@"creative" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.adgroup withKey:@"adgroup" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.clickLabel withKey:@"clickLabel" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.costType withKey:@"costType" toDictionary:dictionary];
        [self addNumberOrEmpty:attribution.costAmount withKey:@"costAmount" toDictionary:dictionary];
        [self addValueOrEmpty:attribution.costCurrency withKey:@"costCurrency" toDictionary:dictionary];
        if (attribution.jsonResponse != nil) {
            NSData *dataJsonResponse = [NSJSONSerialization dataWithJSONObject:attribution.jsonResponse
                                                                       options:0
                                                                         error:nil];
            NSString *stringJsonResponse = [[NSString alloc] initWithBytes:[dataJsonResponse bytes]
                                                                length:[dataJsonResponse length]
                                                              encoding:NSUTF8StringEncoding];
            [self addValueOrEmpty:stringJsonResponse withKey:@"jsonResponse" toDictionary:dictionary];
        } else {
            [self addValueOrEmpty:@"" withKey:@"jsonResponse" toDictionary:dictionary];
        }
        result(dictionary);
    }];
}

- (void)getAdidWithTimeout:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSNumber *timeoutInMilliseconds = call.arguments[@"timeoutInMilliseconds"];
    if (timeoutInMilliseconds == nil) {
        result([FlutterError errorWithCode:@"INVALID_ARGUMENT"
                                   message:@"timeoutInMilliseconds is required"
                                   details:nil]);
        return;
    }

    NSInteger timeoutMs = [timeoutInMilliseconds integerValue];
    [Attribio adidWithTimeout:timeoutMs completionHandler:^(NSString * _Nullable adid) {
        result(adid);
    }];
}

- (void)getThirdPartySharingSettingsWithTimeout:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSNumber *timeoutInMilliseconds = call.arguments[@"timeoutInMilliseconds"];
    if (timeoutInMilliseconds == nil) {
        result([FlutterError errorWithCode:@"INVALID_ARGUMENT"
                                   message:@"timeoutInMilliseconds is required"
                                   details:nil]);
        return;
    }

    NSInteger timeoutMs = [timeoutInMilliseconds integerValue];
    [Attribio thirdPartySharingSettingsWithTimeout:timeoutMs
                               completionHandler:^(YKTThirdPartySharingResult * _Nullable thirdPartySharingResult) {
        if (thirdPartySharingResult == nil) {
            result(nil);
            return;
        }
        NSMutableDictionary *dictionary = [NSMutableDictionary dictionary];
        [self addValueOrEmpty:thirdPartySharingResult.thirdPartySharingSettingsJson
                      withKey:@"thirdPartySharingSettingsJson"
                 toDictionary:dictionary];
        result(dictionary);
    }];
}

- (void)getLastDeeplink:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio lastDeeplinkWithCompletionHandler:^(NSURL * _Nullable lastDeeplink) {
        if (![self isFieldValid:lastDeeplink]) {
            result(nil);
        } else {
            result([lastDeeplink absoluteString]);
        }
    }];
}

- (void)getSdkVersion:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio sdkVersionWithCompletionHandler:^(NSString * _Nullable sdkVersion) {
        result(sdkVersion);
    }];
}

#pragma mark - iOS only methods

- (void)updateSkanConversionValue:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSInteger conversionValue = [call.arguments[@"conversionValue"] integerValue];
    NSString *coarseValue = call.arguments[@"coarseValue"];
    NSNumber *lockWindow = call.arguments[@"lockWindow"];
    [Attribio updateSkanConversionValue:conversionValue
                          coarseValue:coarseValue
                           lockWindow:lockWindow
                withCompletionHandler:^(NSError * _Nullable error) {
        result(error.description);
    }];
}

- (void)requestAppTrackingAuthorization:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio requestAppTrackingAuthorizationWithCompletionHandler:^(NSUInteger status) {
        result([NSNumber numberWithUnsignedLong:status]);
    }];
}

- (void)getIdfa:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio idfaWithCompletionHandler:^(NSString * _Nullable idfa) {
        result(idfa);
    }];
}

- (void)getIdfv:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    [Attribio idfvWithCompletionHandler:^(NSString * _Nullable idfv) {
        result(idfv);
    }];
}

- (void)getAppTrackingAuthorizationStatus:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    result([NSNumber numberWithInt:[Attribio appTrackingAuthorizationStatus]]);
}

#pragma mark - Android only methods

- (void)getGoogleAdId:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    result([FlutterError errorWithCode:@"non_existing_method"
                               message:@"getGoogleAdId not available on iOS platform!"
                               details:nil]);
}

- (void)enablePlayStoreKidsComplianceInDelay:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    result([FlutterError errorWithCode:@"non_existing_method"
                               message:@"enablePlayStoreKidsComplianceInDelay not available on iOS platform!"
                               details:nil]);
}

- (void)disablePlayStoreKidsComplianceInDelay:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    result([FlutterError errorWithCode:@"non_existing_method"
                               message:@"disablePlayStoreKidsComplianceInDelay not available on iOS platform!"
                               details:nil]);
}

#pragma mark - Testing only methods

- (void)setTestOptions:(FlutterMethodCall *)call withResult:(FlutterResult)result {
    NSMutableDictionary *testOptions = [[NSMutableDictionary alloc] init];

    if (call.arguments[@"urlOverwrite"] != nil) {
        [testOptions setObject:call.arguments[@"urlOverwrite"] forKey:@"testUrlOverwrite"];
    }
    if (call.arguments[@"extraPath"] != nil) {
        [testOptions setObject:call.arguments[@"extraPath"] forKey:@"extraPath"];
    }
    if (call.arguments[@"basePath"] != nil) {
        [testOptions setObject:call.arguments[@"basePath"] forKey:@"basePath"];
    }
    if (call.arguments[@"timerIntervalInMilliseconds"] != nil) {
        [testOptions setObject:call.arguments[@"timerIntervalInMilliseconds"] forKey:@"timerIntervalInMilliseconds"];
    }
    if (call.arguments[@"timerStartInMilliseconds"] != nil) {
        [testOptions setObject:call.arguments[@"timerStartInMilliseconds"] forKey:@"timerStartInMilliseconds"];
    }
    if (call.arguments[@"sessionIntervalInMilliseconds"] != nil) {
        [testOptions setObject:call.arguments[@"sessionIntervalInMilliseconds"] forKey:@"sessionIntervalInMilliseconds"];
    }
    if (call.arguments[@"subsessionIntervalInMilliseconds"] != nil) {
        [testOptions setObject:call.arguments[@"subsessionIntervalInMilliseconds"] forKey:@"subsessionIntervalInMilliseconds"];
    }
    if (call.arguments[@"teardown"] != nil) {
        [testOptions setObject:call.arguments[@"teardown"] forKey:@"teardown"];
        if ([testOptions[@"teardown"] isEqualToString:@"true"] == YES) {
            [AttribioSdkDelegate teardown];
        }
    }
    if (call.arguments[@"resetSdk"] != nil) {
        [testOptions setObject:call.arguments[@"resetSdk"] forKey:@"resetSdk"];
    }
    if (call.arguments[@"deleteState"] != nil) {
        [testOptions setObject:call.arguments[@"deleteState"] forKey:@"deleteState"];
    }
    if (call.arguments[@"resetTest"] != nil) {
        [testOptions setObject:call.arguments[@"resetTest"] forKey:@"resetTest"];
    }
    if (call.arguments[@"noBackoffWait"] != nil) {
        [testOptions setObject:call.arguments[@"noBackoffWait"] forKey:@"noBackoffWait"];
    }
    if (call.arguments[@"adServicesFrameworkEnabled"] != nil) {
        [testOptions setObject:call.arguments[@"adServicesFrameworkEnabled"] forKey:@"adServicesFrameworkEnabled"];
    }
    if (call.arguments[@"attStatus"] != nil) {
        [testOptions setObject:call.arguments[@"attStatus"] forKey:@"attStatusInt"];
    }
    if (call.arguments[@"idfa"] != nil) {
        [testOptions setObject:call.arguments[@"idfa"] forKey:@"idfa"];
    }

    [Attribio setTestOptions:testOptions];
}

#pragma mark - Utility & helper methods

- (BOOL)isFieldValid:(NSObject *)field {
    if (field == nil) {
        return NO;
    }

    // check if its an instance of the singleton NSNull
    if ([field isKindOfClass:[NSNull class]]) {
        return NO;
    }

    // if field can be converted to a string, check if it has any content
    NSString *str = [NSString stringWithFormat:@"%@", field];
    if (str != nil) {
        if ([str length] == 0) {
            return NO;
        }
    }

    return YES;
}

- (void)processDeeplinkWithUrl:(NSURL *)deeplinkUrl referrer:(NSURL *)referrer {
    if (![self isFieldValid:deeplinkUrl]) {
        return;
    }

    YKTDeeplink *deeplink = [[YKTDeeplink alloc] initWithDeeplink:deeplinkUrl];
    if ([self isFieldValid:referrer]) {
        [deeplink setReferrer:referrer];
    }
    [Attribio processDeeplink:deeplink];
}

- (void)processCapturedDeeplinkWithUrl:(NSURL *)deeplinkUrl referrer:(NSURL *)referrer {
    if (![self isFieldValid:deeplinkUrl]) {
        return;
    }

    NSMutableDictionary *deeplinkMap = [NSMutableDictionary dictionary];
    [deeplinkMap setObject:[deeplinkUrl absoluteString] forKey:@"deeplink"];
    if ([self isFieldValid:referrer]) {
        [deeplinkMap setObject:[referrer absoluteString] forKey:@"referrer"];
    }
    [self dispatchOrCacheDirectDeeplink:deeplinkMap];
}

- (void)dispatchOrCacheDirectDeeplink:(NSDictionary *)deeplinkMap {
    if (![self isFieldValid:deeplinkMap]) {
        return;
    }

    if (!self.isSdkInitialized || self.channel == nil) {
        [self.cachedDirectDeeplinks addObject:deeplinkMap];
        return;
    }

    [self.channel invokeMethod:DIRECT_DEEPLINK_CALLBACK_NAME arguments:deeplinkMap];
}

- (void)flushCachedDirectDeeplinks {
    if (!self.isSdkInitialized || self.channel == nil || [self.cachedDirectDeeplinks count] == 0) {
        return;
    }

    for (NSDictionary *deeplinkMap in self.cachedDirectDeeplinks) {
        [self.channel invokeMethod:DIRECT_DEEPLINK_CALLBACK_NAME arguments:deeplinkMap];
    }
    [self.cachedDirectDeeplinks removeAllObjects];
}

- (void)addValueOrEmpty:(NSObject *)value
                withKey:(NSString *)key
           toDictionary:(NSMutableDictionary *)dictionary {
    if (nil != value) {
        [dictionary setObject:[NSString stringWithFormat:@"%@", value] forKey:key];
    } else {
        [dictionary setObject:@"" forKey:key];
    }
}

- (void)addNumberOrEmpty:(NSNumber *)value
                 withKey:(NSString *)key
            toDictionary:(NSMutableDictionary *)dictionary {
    if (nil != value) {
        [dictionary setObject:[value stringValue] forKey:key];
    } else {
        [dictionary setObject:@"" forKey:key];
    }
}

@end
