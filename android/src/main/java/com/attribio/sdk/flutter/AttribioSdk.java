package com.attribio.sdk.flutter;

import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.util.Log;

import com.attribio.sdk.Attribio;
import com.attribio.sdk.AttribioAttribution;
import com.attribio.sdk.AttribioConfig;
import com.attribio.sdk.AttribioEventFailure;
import com.attribio.sdk.AttribioEventSuccess;
import com.attribio.sdk.AttribioSessionFailure;
import com.attribio.sdk.AttribioSessionSuccess;
import com.attribio.sdk.AttribioRemoteTrigger;
import com.attribio.sdk.AttribioStoreInfo;
import com.attribio.sdk.AttribioThirdPartySharingResult;
import com.attribio.sdk.AttribioTestOptions;
import com.attribio.sdk.LogLevel;
import com.attribio.sdk.OnAttributionChangedListener;
import com.attribio.sdk.OnDeferredDeeplinkResponseListener;
import com.attribio.sdk.OnGoogleAdIdReadListener;
import com.attribio.sdk.OnEventTrackingFailedListener;
import com.attribio.sdk.OnEventTrackingSucceededListener;
import com.attribio.sdk.OnSessionTrackingFailedListener;
import com.attribio.sdk.OnSessionTrackingSucceededListener;
import com.attribio.sdk.OnRemoteTriggerListener;
import com.attribio.sdk.OnThirdPartySharingSettingsReadListener;
import com.attribio.sdk.OnThirdPartySharingSettingsChangedListener;
import com.attribio.sdk.OnLastDeeplinkReadListener;
import com.attribio.sdk.OnDeeplinkResolvedListener;
import com.attribio.sdk.OnIsEnabledListener;
import com.attribio.sdk.OnAdidReadListener;
import com.attribio.sdk.OnAmazonAdIdReadListener;
import com.attribio.sdk.OnAttributionReadListener;
import com.attribio.sdk.OnSdkVersionReadListener;
import com.attribio.sdk.AttribioDeeplink;


import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.PluginRegistry.NewIntentListener;

public class AttribioSdk implements FlutterPlugin, MethodCallHandler, ActivityAware, NewIntentListener {
    private static String TAG = "AttribioBridge";
    private static String DIRECT_DEEPLINK_CALLBACK_NAME = "ykt-direct-deeplink";
    private static boolean isDeferredDeeplinkOpeningEnabled = true;
    private MethodChannel channel;
    private Context applicationContext;
    private ActivityPluginBinding activityPluginBinding;
    private boolean isSdkInitialized = false;
    private final ArrayList<HashMap<String, String>> cachedDirectDeeplinks = new ArrayList<>();

    // FlutterPlugin
    @Override
    public void onAttachedToEngine(FlutterPluginBinding binding) {
        applicationContext = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "com.attribio.sdk/api");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(FlutterPluginBinding binding) {
        detachFromActivity();
        isSdkInitialized = false;
        cachedDirectDeeplinks.clear();
        applicationContext = null;
        if (channel != null) {
            channel.setMethodCallHandler(null);
        }
        channel = null;
    }

    // ActivityAware
    @Override
    public void onAttachedToActivity(ActivityPluginBinding binding) {
        activityPluginBinding = binding;
        activityPluginBinding.addOnNewIntentListener(this);
        processDeeplinkFromIntent(activityPluginBinding.getActivity().getIntent());
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        detachFromActivity();
    }

    @Override
    public void onReattachedToActivityForConfigChanges(ActivityPluginBinding binding) {
        onAttachedToActivity(binding);
    }

    @Override
    public void onDetachedFromActivity() {
        detachFromActivity();
    }

    @Override
    public boolean onNewIntent(Intent intent) {
        processDeeplinkFromIntent(intent);
        return false;
    }

    private void detachFromActivity() {
        if (activityPluginBinding != null) {
            activityPluginBinding.removeOnNewIntentListener(this);
            activityPluginBinding = null;
        }
    }

    private void processDeeplinkFromIntent(final Intent intent) {
        if (intent == null) {
            return;
        }

        Uri deeplinkUri = intent.getData();
        if (deeplinkUri == null) {
            return;
        }

        dispatchOrCacheDirectDeeplink(deeplinkUri, null);
    }

    private void dispatchOrCacheDirectDeeplink(final Uri deeplinkUri, final Uri referrerUri) {
        if (deeplinkUri == null) {
            return;
        }

        HashMap<String, String> uriParamsMap = new HashMap<String, String>();
        uriParamsMap.put("deeplink", deeplinkUri.toString());
        if (referrerUri != null) {
            uriParamsMap.put("referrer", referrerUri.toString());
        }

        if (!isSdkInitialized || channel == null) {
            cachedDirectDeeplinks.add(uriParamsMap);
            return;
        }

        channel.invokeMethod(DIRECT_DEEPLINK_CALLBACK_NAME, uriParamsMap);
    }

    private void flushCachedDirectDeeplinks() {
        if (!isSdkInitialized || channel == null || cachedDirectDeeplinks.isEmpty()) {
            return;
        }

        for (HashMap<String, String> deeplinkMap : cachedDirectDeeplinks) {
            channel.invokeMethod(DIRECT_DEEPLINK_CALLBACK_NAME, deeplinkMap);
        }
        cachedDirectDeeplinks.clear();
    }

    @Override
    public void onMethodCall(MethodCall call, final Result result) {
        switch (call.method) {
            // common
            case "initSdk":
                initSdk(call, result);
                break;
            case "trackPageView":
                trackPageView(call, result);
                break;
            case "trackCustomEvent":
                trackCustomEvent(call, result);
                break;
            case "trackAnalyticsEvent":
                trackAnalyticsEvent(call, result);
                break;
            case "processDeeplink":
                processDeeplink(call, result);
                break;
            case "processAndResolveDeeplink":
                processAndResolveDeeplink(call, result);
                break;
            case "gdprForgetMe":
                gdprForgetMe(result);
                break;
            case "enable":
                enable(result);
                break;
            case "disable":
                disable(result);
                break;
            case "switchToOfflineMode":
                switchToOfflineMode(result);
                break;
            case "switchBackToOnlineMode":
                switchBackToOnlineMode(result);
                break;
            case "endFirstSessionDelay":
                endFirstSessionDelay(call, result);
                break;
            case "enableCoppaComplianceInDelay":
                enableCoppaComplianceInDelay(call, result);
                break;
            case "disableCoppaComplianceInDelay":
                disableCoppaComplianceInDelay(call, result);
                break;
            case "enablePlayStoreKidsComplianceInDelay":
                enablePlayStoreKidsComplianceInDelay(call, result);
                break;
            case "disablePlayStoreKidsComplianceInDelay":
                disablePlayStoreKidsComplianceInDelay(call, result);
                break;
            case "setExternalDeviceIdInDelay":
                setExternalDeviceIdInDelay(call, result);
                break;
            case "isEnabled":
                isEnabled(result);
                break;
            case "getAttribution":
                getAttribution(result);
                break;
            case "getAttributionWithTimeout":
                getAttributionWithTimeout(call, result);
                break;
            case "getAdid":
                getAdid(result);
                break;
            case "getAdidWithTimeout":
                getAdidWithTimeout(call, result);
                break;
            case "getThirdPartySharingSettingsWithTimeout":
                getThirdPartySharingSettingsWithTimeout(call, result);
                break;
            case "getLastDeeplink":
                getLastDeeplink(result);
                break;
            case "getSdkVersion":
                getSdkVersion(result);
                break;
            // android only
            case "getGoogleAdId":
                getGoogleAdId(result);
                break;
            case "getAmazonAdId":
                getAmazonAdId(result);
                break;
            // ios only methods
            case "requestAppTrackingAuthorization":
                requestAppTrackingAuthorization(result);
                break;
            case "updateSkanConversionValue":
                updateSkanConversionValue(result);
                break;
            case "getIdfa":
                getIdfa(result);
                break;
            case "getIdfv":
                getIdfv(result);
                break;
            case "getAppTrackingAuthorizationStatus":
                getAppTrackingAuthorizationStatus(call, result);
                break;
            // testing only
            case "onPause":
                onPause(result);
                break;
            case "onResume":
                onResume(result);
                break;
            case "setTestOptions":
                setTestOptions(call, result);
                break;
            default:
                Log.e(TAG, "Not implemented method: " + call.method);
                result.notImplemented();
                break;
        }
    }

    // common

    private void initSdk(final MethodCall call, final Result result) {
        Map configMap = (Map) call.arguments;
        if (configMap == null) {
            return;
        }

        String appId = null;
        String environment = null;
        String logLevel = null;
        boolean isLogLevelSuppress = false;

        // app ID
        if (configMap.containsKey("appId")) {
            appId = (String) configMap.get("appId");
        }

        // environment
        if (configMap.containsKey("environment")) {
            environment = (String) configMap.get("environment");
        }

        // suppress log level
        if (configMap.containsKey("logLevel")) {
            logLevel = (String) configMap.get("logLevel");
            if (logLevel != null && logLevel.equals("suppress")) {
                isLogLevelSuppress = true;
            }
        }

        // create configuration object
        AttribioConfig attribioConfig = new AttribioConfig(applicationContext, appId, environment, isLogLevelSuppress);

        // SDK prefix
        if (configMap.containsKey("sdkPrefix")) {
            String sdkPrefix = (String) configMap.get("sdkPrefix");
            attribioConfig.setSdkPrefix(sdkPrefix);
        }

        // log level
        if (configMap.containsKey("logLevel")) {
            logLevel = (String) configMap.get("logLevel");
            if (logLevel != null) {
                switch (logLevel) {
                    case "verbose":
                        attribioConfig.setLogLevel(LogLevel.VERBOSE);
                        break;
                    case "debug":
                        attribioConfig.setLogLevel(LogLevel.DEBUG);
                        break;
                    case "warn":
                        attribioConfig.setLogLevel(LogLevel.WARN);
                        break;
                    case "error":
                        attribioConfig.setLogLevel(LogLevel.ERROR);
                        break;
                    case "assert":
                        attribioConfig.setLogLevel(LogLevel.ASSERT);
                        break;
                    case "suppress":
                        attribioConfig.setLogLevel(LogLevel.SUPPRESS);
                        break;
                    case "info":
                    default:
                        attribioConfig.setLogLevel(LogLevel.INFO);
                        break;
                }
            }
        }

        // first session delay
        if (configMap.containsKey("isFirstSessionDelayEnabled")) {
            String strIsFirstSessionDelayEnabled = (String) configMap.get("isFirstSessionDelayEnabled");
            boolean isFirstSessionDelayEnabled = Boolean.parseBoolean(strIsFirstSessionDelayEnabled);
            if (isFirstSessionDelayEnabled) {
                attribioConfig.enableFirstSessionDelay();
            }
        }

        // COPPA compliance
        if (configMap.containsKey("isCoppaComplianceEnabled")) {
            String strIsCoppaComplianceEnabled = (String) configMap.get("isCoppaComplianceEnabled");
            boolean isCoppaComplianceEnabled = Boolean.parseBoolean(strIsCoppaComplianceEnabled);
            if (isCoppaComplianceEnabled) {
                attribioConfig.enableCoppaCompliance();
            }
        }

        // Google Play Store kids compliance
        if (configMap.containsKey("isPlayStoreKidsComplianceEnabled")) {
            String strIsPlayStoreKidsComplianceEnabled = (String) configMap.get("isPlayStoreKidsComplianceEnabled");
            boolean isPlayStoreKidsComplianceEnabled = Boolean.parseBoolean(strIsPlayStoreKidsComplianceEnabled);
            if (isPlayStoreKidsComplianceEnabled) {
                attribioConfig.enablePlayStoreKidsCompliance();
            }
        }

        // read device info only once
        if (configMap.containsKey("isDeviceIdsReadingOnceEnabled")) {
            String strIsDeviceIdsReadingOnceEnabled = (String) configMap.get("isDeviceIdsReadingOnceEnabled");
            boolean isDeviceIdsReadingOnceEnabled = Boolean.parseBoolean(strIsDeviceIdsReadingOnceEnabled);
            if (isDeviceIdsReadingOnceEnabled) {
                attribioConfig.enableDeviceIdsReadingOnce();
            }
        }

        // app set ID reading (Android only)
        if (configMap.containsKey("isAppSetIdReadingEnabled")) {
            String strIsAppSetIdReadingEnabled = (String) configMap.get("isAppSetIdReadingEnabled");
            boolean isAppSetIdReadingEnabled = Boolean.parseBoolean(strIsAppSetIdReadingEnabled);
            if (!isAppSetIdReadingEnabled) {
                attribioConfig.disableAppSetIdReading();
            }
        }

        // FB ID reading
        if (configMap.containsKey("isFbIdReadingEnabled")) {
            String strIsFbIdReadingEnabled = (String) configMap.get("isFbIdReadingEnabled");
            boolean isFbIdReadingEnabled = Boolean.parseBoolean(strIsFbIdReadingEnabled);
            if (!isFbIdReadingEnabled) {
                attribioConfig.disableFbIdReading();
            }
        }

        // event deduplication buffer size
        if (configMap.containsKey("eventDeduplicationIdsMaxSize")) {
            String strEventDeduplicationIdsMaxSize = (String) configMap.get("eventDeduplicationIdsMaxSize");
            try {
                int eventDeduplicationIdsMaxSize = Integer.valueOf(strEventDeduplicationIdsMaxSize);
                attribioConfig.setEventDeduplicationIdsMaxSize(eventDeduplicationIdsMaxSize);
            } catch (Exception e) {}
        }

        // set store info
        if (configMap.containsKey("storeInfo")) {
            try {
                String strStoreInfo = (String) configMap.get("storeInfo");
                JSONObject storeInfo = new JSONObject(strStoreInfo);

                if (storeInfo.has("storeName") && !storeInfo.isNull("storeName")) {
                    String storeName = storeInfo.getString("storeName");
                    AttribioStoreInfo attribioStoreInfo = new AttribioStoreInfo(storeName);
                    if (storeInfo.has("storeAppId") && !storeInfo.isNull("storeAppId")) {
                        String storeAppId = storeInfo.getString("storeAppId");
                        attribioStoreInfo.setStoreAppId(storeAppId);
                    }
                    attribioConfig.setStoreInfo(attribioStoreInfo);
                }
            } catch (JSONException ignored) {}
        }

        // URL strategy
        if (configMap.containsKey("urlStrategyDomains")
            && configMap.containsKey("useSubdomains") 
            && configMap.containsKey("isDataResidency")) {
            String strUrlStrategyDomains = (String) configMap.get("urlStrategyDomains");
            try {
                JSONArray jsonArray = new JSONArray(strUrlStrategyDomains);
                ArrayList<String> urlStrategyDomainsArray = new ArrayList<>();
                for (int i = 0; i < jsonArray.length(); i += 1) {
                    urlStrategyDomainsArray.add((String)jsonArray.get(i));
                }
                String strShouldUseSubdomains = (String) configMap.get("useSubdomains");
                boolean useSubdomains = Boolean.parseBoolean(strShouldUseSubdomains);

                String strIsDataResidency = (String) configMap.get("isDataResidency");
                boolean isDataResidency = Boolean.parseBoolean(strIsDataResidency);

                attribioConfig.setUrlStrategy(urlStrategyDomainsArray, useSubdomains, isDataResidency);
            } catch (JSONException ignored) {}
        }

        // main process name
        if (configMap.containsKey("processName")) {
            String processName = (String) configMap.get("processName");
            attribioConfig.setProcessName(processName);
        }

        // default tracker
        if (configMap.containsKey("defaultTracker")) {
            String defaultTracker = (String) configMap.get("defaultTracker");
            attribioConfig.setDefaultTracker(defaultTracker);
        }

        // external device ID
        if (configMap.containsKey("externalDeviceId")) {
            String externalDeviceId = (String) configMap.get("externalDeviceId");
            attribioConfig.setExternalDeviceId(externalDeviceId);
        }

        // custom preinstall file path
        if (configMap.containsKey("preinstallFilePath")) {
            String preinstallFilePath = (String) configMap.get("preinstallFilePath");
            attribioConfig.setPreinstallFilePath(preinstallFilePath);
        }

        // META install referrer
        if (configMap.containsKey("fbAppId")) {
            String fbAppId = (String) configMap.get("fbAppId");
            attribioConfig.setFbAppId(fbAppId);
        }

        // sending in background
        if (configMap.containsKey("isSendingInBackgroundEnabled")) {
            String strIsSendingInBackgroundEnabled = (String) configMap.get("isSendingInBackgroundEnabled");
            boolean isSendingInBackgroundEnabled = Boolean.parseBoolean(strIsSendingInBackgroundEnabled);
            if (isSendingInBackgroundEnabled) {
                attribioConfig.enableSendingInBackground();
            }
        }

        // cost data in attribution callback
        if (configMap.containsKey("isCostDataInAttributionEnabled")) {
            String strIsCostDataInAttributionEnabled = (String) configMap.get("isCostDataInAttributionEnabled");
            boolean isCostDataInAttributionEnabled = Boolean.parseBoolean(strIsCostDataInAttributionEnabled);
            if (isCostDataInAttributionEnabled) {
                attribioConfig.enableCostDataInAttribution();
            }
        }

        // preinstall tracking
        if (configMap.containsKey("isPreinstallTrackingEnabled")) {
            String strIsPreinstallTrackingEnabled = (String) configMap.get("isPreinstallTrackingEnabled");
            boolean isPreinstallTrackingEnabled = Boolean.parseBoolean(strIsPreinstallTrackingEnabled);
            if (isPreinstallTrackingEnabled) {
                attribioConfig.enablePreinstallTracking();
            }
        }

        // launch deferred deep link
        if (configMap.containsKey("isDeferredDeeplinkOpeningEnabled")) {
            String strIsDeferredDeeplinkOpeningEnabled = (String) configMap.get("isDeferredDeeplinkOpeningEnabled");
            isDeferredDeeplinkOpeningEnabled = strIsDeferredDeeplinkOpeningEnabled.equals("true");
        }

        // attribution callback
        if (configMap.containsKey("attributionCallback")) {
            final String dartMethodName = (String) configMap.get("attributionCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnAttributionChangedListener(new OnAttributionChangedListener() {
                    @Override
                    public void onAttributionChanged(AttribioAttribution attribioAttribution) {
                        HashMap<String, Object> attribioAttributionMap = new HashMap<String, Object>();
                        attribioAttributionMap.put("trackerToken", attribioAttribution.trackerToken);
                        attribioAttributionMap.put("trackerName", attribioAttribution.trackerName);
                        attribioAttributionMap.put("network", attribioAttribution.network);
                        attribioAttributionMap.put("campaign", attribioAttribution.campaign);
                        attribioAttributionMap.put("adgroup", attribioAttribution.adgroup);
                        attribioAttributionMap.put("creative", attribioAttribution.creative);
                        attribioAttributionMap.put("clickLabel", attribioAttribution.clickLabel);
                        attribioAttributionMap.put("costType", attribioAttribution.costType);
                        attribioAttributionMap.put("costAmount", attribioAttribution.costAmount != null ?
                                attribioAttribution.costAmount.toString() : "");
                        attribioAttributionMap.put("costCurrency", attribioAttribution.costCurrency);
                        attribioAttributionMap.put("fbInstallReferrer", attribioAttribution.fbInstallReferrer);
                        if (attribioAttribution.jsonResponse != null) {
                            attribioAttributionMap.put("jsonResponse", attribioAttribution.jsonResponse);
                        }
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, attribioAttributionMap);
                        }
                    }
                });
            }
        }

        // session success callback
        if (configMap.containsKey("sessionSuccessCallback")) {
            final String dartMethodName = (String) configMap.get("sessionSuccessCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnSessionTrackingSucceededListener(new OnSessionTrackingSucceededListener() {
                    @Override
                    public void onSessionTrackingSucceeded(AttribioSessionSuccess attribioSessionSuccess) {
                        HashMap<String, String> attribioSessionSuccessMap = new HashMap<String, String>();
                        attribioSessionSuccessMap.put("message", attribioSessionSuccess.message);
                        attribioSessionSuccessMap.put("timestamp", attribioSessionSuccess.timestamp);
                        attribioSessionSuccessMap.put("adid", attribioSessionSuccess.adid);
                        if (attribioSessionSuccess.jsonResponse != null) {
                            attribioSessionSuccessMap.put("jsonResponse", attribioSessionSuccess.jsonResponse.toString());
                        }
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, attribioSessionSuccessMap);
                        }
                    }
                });
            }
        }

        // session failure callback
        if (configMap.containsKey("sessionFailureCallback")) {
            final String dartMethodName = (String) configMap.get("sessionFailureCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnSessionTrackingFailedListener(new OnSessionTrackingFailedListener() {
                    @Override
                    public void onSessionTrackingFailed(AttribioSessionFailure attribioSessionFailure) {
                        HashMap<String, String> attribioSessionFailureMap = new HashMap<String, String>();
                        attribioSessionFailureMap.put("message", attribioSessionFailure.message);
                        attribioSessionFailureMap.put("timestamp", attribioSessionFailure.timestamp);
                        attribioSessionFailureMap.put("adid", attribioSessionFailure.adid);
                        attribioSessionFailureMap.put("willRetry", Boolean.toString(attribioSessionFailure.willRetry));
                        if (attribioSessionFailure.jsonResponse != null) {
                            attribioSessionFailureMap.put("jsonResponse", attribioSessionFailure.jsonResponse.toString());
                        }
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, attribioSessionFailureMap);
                        }
                    }
                });
            }
        }

        // event success callback
        if (configMap.containsKey("eventSuccessCallback")) {
            final String dartMethodName = (String) configMap.get("eventSuccessCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnEventTrackingSucceededListener(new OnEventTrackingSucceededListener() {
                    @Override
                    public void onEventTrackingSucceeded(AttribioEventSuccess attribioEventSuccess) {
                        HashMap<String, String> attribioEventSuccessMap = new HashMap<String, String>();
                        attribioEventSuccessMap.put("message", attribioEventSuccess.message);
                        attribioEventSuccessMap.put("timestamp", attribioEventSuccess.timestamp);
                        attribioEventSuccessMap.put("adid", attribioEventSuccess.adid);
                        attribioEventSuccessMap.put("eventToken", attribioEventSuccess.eventToken);
                        attribioEventSuccessMap.put("callbackId", attribioEventSuccess.callbackId);
                        if (attribioEventSuccess.jsonResponse != null) {
                            attribioEventSuccessMap.put("jsonResponse", attribioEventSuccess.jsonResponse.toString());
                        }
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, attribioEventSuccessMap);
                        }
                    }
                });
            }
        }

        // event failure callback
        if (configMap.containsKey("eventFailureCallback")) {
            final String dartMethodName = (String) configMap.get("eventFailureCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnEventTrackingFailedListener(new OnEventTrackingFailedListener() {
                    @Override
                    public void onEventTrackingFailed(AttribioEventFailure attribioEventFailure) {
                        HashMap<String, String> attribioEventFailureMap = new HashMap<String, String>();
                        attribioEventFailureMap.put("message", attribioEventFailure.message);
                        attribioEventFailureMap.put("timestamp", attribioEventFailure.timestamp);
                        attribioEventFailureMap.put("adid", attribioEventFailure.adid);
                        attribioEventFailureMap.put("eventToken", attribioEventFailure.eventToken);
                        attribioEventFailureMap.put("callbackId", attribioEventFailure.callbackId);
                        attribioEventFailureMap.put("willRetry", Boolean.toString(attribioEventFailure.willRetry));
                        if (attribioEventFailure.jsonResponse != null) {
                            attribioEventFailureMap.put("jsonResponse", attribioEventFailure.jsonResponse.toString());
                        }
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, attribioEventFailureMap);
                        }
                    }
                });
            }
        }

        // deferred deep link callback
        if (configMap.containsKey("deferredDeeplinkCallback")) {
            final String dartMethodName = (String) configMap.get("deferredDeeplinkCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnDeferredDeeplinkResponseListener(new OnDeferredDeeplinkResponseListener() {
                    @Override
                    public boolean launchReceivedDeeplink(Uri deeplink) {
                        HashMap<String, String> uriParamsMap = new HashMap<String, String>();
                        uriParamsMap.put("deeplink", deeplink.toString());
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, uriParamsMap);
                        }
                        return isDeferredDeeplinkOpeningEnabled;
                    }
                });
            }
        }

        // remote trigger callback
        if (configMap.containsKey("remoteTriggerCallback")) {
            final String dartMethodName = (String) configMap.get("remoteTriggerCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnRemoteTriggerListener(new OnRemoteTriggerListener() {
                    @Override
                    public void onRemoteTrigger(AttribioRemoteTrigger remoteTrigger) {
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, getRemoteTriggerMap(remoteTrigger));
                        }
                    }
                });
            }
        }

        // third party sharing settings changed callback
        if (configMap.containsKey("thirdPartySharingSettingsChangedCallback")) {
            final String dartMethodName = (String) configMap.get("thirdPartySharingSettingsChangedCallback");
            if (dartMethodName != null) {
                attribioConfig.setOnThirdPartySharingSettingsChangedListener(new OnThirdPartySharingSettingsChangedListener() {
                    @Override
                    public void onThirdPartySharingSettingsChanged(AttribioThirdPartySharingResult thirdPartySharingResult) {
                        if (thirdPartySharingResult == null) {
                            return;
                        }
                        if (channel != null) {
                            channel.invokeMethod(dartMethodName, getThirdPartySharingResultMap(thirdPartySharingResult));
                        }
                    }
                });
            }
        }

        // initialize SDK
        Attribio.initSdk(attribioConfig);
        isSdkInitialized = true;
        flushCachedDirectDeeplinks();
        result.success(null);
    }

    // Page views of screens that aren't Activities, e.g. Navigator routes,
    // since a Flutter app usually renders every screen in a single Activity.
    private void trackPageView(final MethodCall call, final Result result) {
        String pageName = null;
        if (call.hasArgument("pageName")) {
            pageName = (String) call.argument("pageName");
        }
        Attribio.trackPageView(pageName);
        result.success(null);
    }

    private void trackCustomEvent(final MethodCall call, final Result result) {
        String eventId = null;
        if (call.hasArgument("eventId")) {
            eventId = (String) call.argument("eventId");
        }
        Attribio.trackCustomEvent(eventId);
        result.success(null);
    }

    private void trackAnalyticsEvent(final MethodCall call, final Result result) {
        String tagId = call.argument("tagId");
        Map<String, String> fields = call.argument("fields");
        Attribio.trackAnalyticsEvent(tagId, fields);
        result.success(null);
    }

    private void processDeeplink(final MethodCall call, final Result result) {
        Map deeplinkMap = (Map) call.arguments;
        if (deeplinkMap == null) {
            return;
        }

        AttribioDeeplink attribioDeeplink = null;
        if (deeplinkMap.containsKey("deeplink")) {
            String deeplink = (String) deeplinkMap.get("deeplink");
            attribioDeeplink = new AttribioDeeplink(Uri.parse(deeplink));
            if (deeplinkMap.containsKey("referrer")) {
                String referrer = (String) deeplinkMap.get("referrer");
                attribioDeeplink.setReferrer(Uri.parse(referrer));
            }
        }

        Attribio.processDeeplink(attribioDeeplink, applicationContext);
        result.success(null);
    }

    private void processAndResolveDeeplink(final MethodCall call, final Result result) {
        Map deeplinkMap = (Map) call.arguments;
        if (deeplinkMap == null) {
            return;
        }

        AttribioDeeplink attribioDeeplink = null;
        if (deeplinkMap.containsKey("deeplink")) {
            String deeplink = (String) deeplinkMap.get("deeplink");
            attribioDeeplink = new AttribioDeeplink(Uri.parse(deeplink));
            if (deeplinkMap.containsKey("referrer")) {
                String referrer = (String) deeplinkMap.get("referrer");
                attribioDeeplink.setReferrer(Uri.parse(referrer));
            }
        }

        Attribio.processAndResolveDeeplink(attribioDeeplink, applicationContext, new OnDeeplinkResolvedListener() {
            @Override
            public void onDeeplinkResolved(String resolvedLink) {
                result.success(resolvedLink);
            }
        });
    }

    private void gdprForgetMe(final Result result) {
        Attribio.gdprForgetMe(applicationContext);
        result.success(null);
    }

    private void enable(final Result result) {
        Attribio.enable();
        result.success(null);
    }
    private void disable( final Result result) {
        Attribio.disable();
        result.success(null);
    }

    private void switchToOfflineMode(final Result result) {
        Attribio.switchToOfflineMode();
        result.success(null);
    }

    private void switchBackToOnlineMode(final Result result) {
        Attribio.switchBackToOnlineMode();
        result.success(null);
    }

    private void endFirstSessionDelay(final MethodCall call, final Result result) {
        Attribio.endFirstSessionDelay();
    }

    private void enableCoppaComplianceInDelay(final MethodCall call, final Result result) {
        Attribio.enableCoppaComplianceInDelay();
    }

    private void disableCoppaComplianceInDelay(final MethodCall call, final Result result) {
        Attribio.disableCoppaComplianceInDelay();
    }

    private void enablePlayStoreKidsComplianceInDelay(final MethodCall call, final Result result) {
        Attribio.enablePlayStoreKidsComplianceInDelay();
    }

    private void disablePlayStoreKidsComplianceInDelay(final MethodCall call, final Result result) {
        Attribio.disablePlayStoreKidsComplianceInDelay();
    }

    private void setExternalDeviceIdInDelay(final MethodCall call, final Result result) {
        Map externalDeviceMap = (Map) call.arguments;
        String externalDeviceId = null;
        if (externalDeviceMap.containsKey("externalDeviceId")) {
            externalDeviceId = externalDeviceMap.get("externalDeviceId").toString();
        }
        Attribio.setExternalDeviceIdInDelay(externalDeviceId);
        result.success(null);
    }

    private void isEnabled(final Result result) {
        Attribio.isEnabled(applicationContext, new OnIsEnabledListener() {
            @Override
            public void onIsEnabledRead(boolean isEnabled) {
                result.success(isEnabled);
            }
        });
    }

    private void getAdid(final Result result) {
        Attribio.getAdid(new OnAdidReadListener() {
            @Override
            public void onAdidRead(String adid) {
                result.success(adid);
            }
        });
    }

    private void getAdidWithTimeout(final MethodCall call, final Result result) {
        Map timeoutMap = (Map) call.arguments;
        if (timeoutMap == null || timeoutMap.get("timeoutInMilliseconds") == null) {
            result.error("INVALID_ARGUMENT", "timeoutInMilliseconds is required", null);
            return;
        }

        long timeoutInMilliseconds;
        try {
            timeoutInMilliseconds = Long.parseLong(timeoutMap.get("timeoutInMilliseconds").toString());
        } catch (NumberFormatException e) {
            result.error("INVALID_ARGUMENT", "timeoutInMilliseconds must be a valid number", null);
            return;
        }

        Attribio.getAdidWithTimeout(applicationContext, timeoutInMilliseconds, new OnAdidReadListener() {
            @Override
            public void onAdidRead(String adid) {
                result.success(adid);
            }
        });
    }

    private void getThirdPartySharingSettingsWithTimeout(final MethodCall call, final Result result) {
        Map timeoutMap = (Map) call.arguments;
        if (timeoutMap == null || timeoutMap.get("timeoutInMilliseconds") == null) {
            result.error("INVALID_ARGUMENT", "timeoutInMilliseconds is required", null);
            return;
        }

        long timeoutInMilliseconds;
        try {
            timeoutInMilliseconds = Long.parseLong(timeoutMap.get("timeoutInMilliseconds").toString());
        } catch (NumberFormatException e) {
            result.error("INVALID_ARGUMENT", "timeoutInMilliseconds must be a valid number", null);
            return;
        }

        Attribio.getThirdPartySharingSettingsWithTimeout(applicationContext, timeoutInMilliseconds, new OnThirdPartySharingSettingsReadListener() {
            @Override
            public void onThirdPartySharingSettingsRead(AttribioThirdPartySharingResult thirdPartySharingResult) {
                if (thirdPartySharingResult == null) {
                    result.success(null);
                    return;
                }
                result.success(getThirdPartySharingResultMap(thirdPartySharingResult));
            }
        });
    }

    private void getAttribution(final Result result) {
        Attribio.getAttribution(new OnAttributionReadListener() {
            @Override
            public void onAttributionRead(AttribioAttribution attribution) {
                HashMap<String, String> attribioAttributionMap = new HashMap<String, String>();
                attribioAttributionMap.put("trackerToken", attribution.trackerToken);
                attribioAttributionMap.put("trackerName", attribution.trackerName);
                attribioAttributionMap.put("network", attribution.network);
                attribioAttributionMap.put("campaign", attribution.campaign);
                attribioAttributionMap.put("adgroup", attribution.adgroup);
                attribioAttributionMap.put("creative", attribution.creative);
                attribioAttributionMap.put("clickLabel", attribution.clickLabel);
                attribioAttributionMap.put("costType", attribution.costType);
                attribioAttributionMap.put("costAmount", attribution.costAmount != null ?
                        attribution.costAmount.toString() : "");
                attribioAttributionMap.put("costCurrency", attribution.costCurrency);
                attribioAttributionMap.put("fbInstallReferrer", attribution.fbInstallReferrer);
                if (attribution.jsonResponse != null) {
                    attribioAttributionMap.put("jsonResponse", attribution.jsonResponse);
                }
                result.success(attribioAttributionMap);
            }
        });
    }

    private void getAttributionWithTimeout(final MethodCall call, final Result result) {
        Map timeoutMap = (Map) call.arguments;
        if (timeoutMap == null || timeoutMap.get("timeoutInMilliseconds") == null) {
            result.error("INVALID_ARGUMENT", "timeoutInMilliseconds is required", null);
            return;
        }

        long timeoutInMilliseconds;
        try {
            timeoutInMilliseconds = Long.parseLong(timeoutMap.get("timeoutInMilliseconds").toString());
        } catch (NumberFormatException e) {
            result.error("INVALID_ARGUMENT", "timeoutInMilliseconds must be a valid number", null);
            return;
        }

        Attribio.getAttributionWithTimeout(applicationContext, timeoutInMilliseconds, new OnAttributionReadListener() {
            @Override
            public void onAttributionRead(AttribioAttribution attribution) {
                if (attribution == null) {
                    result.success(null);
                    return;
                }
                HashMap<String, String> attribioAttributionMap = new HashMap<String, String>();
                attribioAttributionMap.put("trackerToken", attribution.trackerToken);
                attribioAttributionMap.put("trackerName", attribution.trackerName);
                attribioAttributionMap.put("network", attribution.network);
                attribioAttributionMap.put("campaign", attribution.campaign);
                attribioAttributionMap.put("adgroup", attribution.adgroup);
                attribioAttributionMap.put("creative", attribution.creative);
                attribioAttributionMap.put("clickLabel", attribution.clickLabel);
                attribioAttributionMap.put("costType", attribution.costType);
                attribioAttributionMap.put("costAmount", attribution.costAmount != null ?
                        attribution.costAmount.toString() : "");
                attribioAttributionMap.put("costCurrency", attribution.costCurrency);
                attribioAttributionMap.put("fbInstallReferrer", attribution.fbInstallReferrer);
                if (attribution.jsonResponse != null) {
                    attribioAttributionMap.put("jsonResponse", attribution.jsonResponse);
                }
                result.success(attribioAttributionMap);
            }
        });
    }

    private void getLastDeeplink(final Result result) {
        Attribio.getLastDeeplink(applicationContext, new OnLastDeeplinkReadListener() {
            @Override
            public void onLastDeeplinkRead(Uri deeplink) {
                if (deeplink != null) {
                    result.success(deeplink.toString());
                } else {
                    result.success("");
                }
            }
        });
    }

    private void getSdkVersion(final Result result) {
        Attribio.getSdkVersion(new OnSdkVersionReadListener() {
            @Override
            public void onSdkVersionRead(String sdkVersion) {
                result.success(sdkVersion);
            }
        });
    }

    // android only

    private void getGoogleAdId(final Result result) {
        Attribio.getGoogleAdId(applicationContext, new OnGoogleAdIdReadListener() {
            @Override
            public void onGoogleAdIdRead(String googleAdId) {
                result.success(googleAdId);
            }
        });
    }

    private void getAmazonAdId(final Result result) {
        Attribio.getAmazonAdId(applicationContext, new OnAmazonAdIdReadListener() {
            @Override
            public void onAmazonAdIdRead(String amazonAdId) {
                result.success(amazonAdId);
            }
        });
    }

    // ios only

    private void requestAppTrackingAuthorization(final Result result) {
        result.success(-1);
    }

    private void updateSkanConversionValue(final Result result) {
        result.success("Error. No updateSkanConversionValue on Android platform!");
    }

    private void getIdfa(final Result result) {
        result.success("Error. No getIdfa on Android platform!");
    }

    private void getIdfv(final Result result) {
        result.success("Error. No getIdfv on Android platform!");
    }

    private void getAppTrackingAuthorizationStatus(final MethodCall call, final Result result) {
        result.success(-1);
    }

    // testing only

    private void onResume(final Result result) {
        Attribio.onResume();
        result.success(null);
    }

    private void onPause(final Result result) {
        Attribio.onPause();
        result.success(null);
    }

    private void setTestOptions(final MethodCall call, final Result result) {
        AttribioTestOptions testOptions = new AttribioTestOptions();
        Map testOptionsMap = (Map) call.arguments;

        if (testOptionsMap.containsKey("baseUrl")) {
            testOptions.baseUrl = (String) testOptionsMap.get("baseUrl");
        }
        if (testOptionsMap.containsKey("gdprUrl")) {
            testOptions.gdprUrl = (String) testOptionsMap.get("gdprUrl");
        }
        if (testOptionsMap.containsKey("subscriptionUrl")) {
            testOptions.subscriptionUrl = (String) testOptionsMap.get("subscriptionUrl");
        }
        if (testOptionsMap.containsKey("purchaseVerificationUrl")) {
            testOptions.purchaseVerificationUrl = (String) testOptionsMap.get("purchaseVerificationUrl");
        }
        if (testOptionsMap.containsKey("basePath")) {
            testOptions.basePath = (String) testOptionsMap.get("basePath");
        }
        if (testOptionsMap.containsKey("gdprPath")) {
            testOptions.gdprPath = (String) testOptionsMap.get("gdprPath");
        }
        if (testOptionsMap.containsKey("subscriptionPath")) {
            testOptions.subscriptionPath = (String) testOptionsMap.get("subscriptionPath");
        }
        if (testOptionsMap.containsKey("purchaseVerificationPath")) {
            testOptions.purchaseVerificationPath = (String) testOptionsMap.get("purchaseVerificationPath");
        }
        if (testOptionsMap.containsKey("noBackoffWait")) {
            testOptions.noBackoffWait = testOptionsMap.get("noBackoffWait").toString().equals("true");
        }
        if (testOptionsMap.containsKey("teardown")) {
            testOptions.teardown = testOptionsMap.get("teardown").toString().equals("true");
        }
        if (testOptionsMap.containsKey("tryInstallReferrer")) {
            testOptions.tryInstallReferrer = testOptionsMap.get("tryInstallReferrer").toString().equals("true");
        }
        if (testOptionsMap.containsKey("timerIntervalInMilliseconds")) {
            testOptions.timerIntervalInMilliseconds = Long.parseLong(testOptionsMap.get("timerIntervalInMilliseconds").toString());
        }
        if (testOptionsMap.containsKey("timerStartInMilliseconds")) {
            testOptions.timerStartInMilliseconds = Long.parseLong(testOptionsMap.get("timerStartInMilliseconds").toString());
        }
        if (testOptionsMap.containsKey("sessionIntervalInMilliseconds")) {
            testOptions.sessionIntervalInMilliseconds = Long.parseLong(testOptionsMap.get("sessionIntervalInMilliseconds").toString());
        }
        if (testOptionsMap.containsKey("subsessionIntervalInMilliseconds")) {
            testOptions.subsessionIntervalInMilliseconds = Long.parseLong(testOptionsMap.get("subsessionIntervalInMilliseconds").toString());
        }
        if (testOptionsMap.containsKey("deleteState")) {
            testOptions.context = applicationContext;
        }
        if (testOptionsMap.containsKey("ignoreSystemLifecycleBootstrap")) {
            testOptions.ignoreSystemLifecycleBootstrap = testOptionsMap.get("ignoreSystemLifecycleBootstrap").toString().equals("true");
        }

        Attribio.setTestOptions(testOptions);
    }

    private HashMap<String, String> getRemoteTriggerMap(AttribioRemoteTrigger remoteTrigger) {
        HashMap<String, String> remoteTriggerMap = new HashMap<String, String>();
        if (remoteTrigger == null) {
            remoteTriggerMap.put("label", "");
            remoteTriggerMap.put("payloadJson", "{}");
            return remoteTriggerMap;
        }

        remoteTriggerMap.put("label", remoteTrigger.getLabel() != null ? remoteTrigger.getLabel() : "");
        remoteTriggerMap.put("payloadJson", remoteTrigger.getPayload() != null ? remoteTrigger.getPayload().toString() : "{}");
        return remoteTriggerMap;
    }

    private HashMap<String, String> getThirdPartySharingResultMap(AttribioThirdPartySharingResult thirdPartySharingResult) {
        HashMap<String, String> thirdPartySharingResultMap = new HashMap<String, String>();
        if (thirdPartySharingResult == null || thirdPartySharingResult.getThirdPartySharingSettingsJson() == null) {
            thirdPartySharingResultMap.put("thirdPartySharingSettingsJson", "{}");
            return thirdPartySharingResultMap;
        }

        thirdPartySharingResultMap.put("thirdPartySharingSettingsJson", thirdPartySharingResult.getThirdPartySharingSettingsJson());
        return thirdPartySharingResultMap;
    }
}
