import 'dart:io' show Platform;
import 'dart:convert';

import 'package:attribio_sdk/attribio.dart';
import 'package:attribio_sdk/attribio_attribution.dart';
import 'package:attribio_sdk/attribio_config.dart';
import 'package:attribio_sdk/attribio_event_failure.dart';
import 'package:attribio_sdk/attribio_event_success.dart';
import 'package:attribio_sdk/attribio_session_failure.dart';
import 'package:attribio_sdk/attribio_session_success.dart';
import 'package:attribio_sdk/attribio_third_party_sharing_result.dart';
import 'package:attribio_sdk/attribio_deeplink.dart';
import 'package:attribio_sdk/attribio_remote_trigger.dart';
import 'package:attribio_sdk/attribio_store_info.dart';
import 'package:test_app/command.dart';
import 'package:test_lib/test_lib.dart';

/// executes test commands received from the test framework
/// handles all Attribio SDK method calls and configurations
class CommandExecutor {
  String? _baseUrl;
  String? _basePath;
  String? _gdprUrl;
  String? _gdprPath;
  String? _subscriptionUrl;
  String? _subscriptionPath;
  String? _purchaseVerificationUrl;
  String? _purchaseVerificationPath;
  String? _overwriteUrl;
  String? _extraPath;
  late Command _command;
  final Map<int, AttribioConfig?> _savedConfigs = <int, AttribioConfig?>{};

  /// creates a new CommandExecutor with the specified base URL
  CommandExecutor(String? overwriteUrl) {
    _baseUrl = overwriteUrl;
    _gdprUrl = overwriteUrl;
    _subscriptionUrl = overwriteUrl;
    _purchaseVerificationUrl = overwriteUrl;
    _overwriteUrl = overwriteUrl;
  }

  /// executes the given command by dispatching to the appropriate method
  void executeCommand(Command command) {
    _command = command;
    switch (command.methodName) {
      case 'testOptions':
        _testOptions();
        break;
      case 'config':
        _config();
        break;
      case 'start':
        _initSdk();
        break;
      case 'resume':
        _resume();
        break;
      case 'pause':
        _pause();
        break;
      case 'setEnabled':
        _setEnabled();
        break;
      case 'setOfflineMode':
        _setOfflineMode();
        break;
      case 'openDeeplink':
        _openDeeplink();
        break;
      case 'gdprForgetMe':
        _gdprForgetMe();
        break;
      case 'endFirstSessionDelay':
        _endFirstSessionDelay();
        break;
      case 'coppaComplianceInDelay':
        _coppaComplianceInDelay();
        break;
      case 'playStoreKidsComplianceInDelay':
        _playStoreKidsComplianceInDelay();
        break;
      case 'externalDeviceIdInDelay':
        _externalDeviceIdInDelay();
        break;
      case 'processDeeplink':
        _processDeeplink();
        break;
      case 'attributionGetter':
        _attributionGetter();
        break;
      case 'adidGetter':
        _adidGetter();
        break;
      case 'adidGetterWithTimeout':
        _adidGetterWithTimeout();
        break;
      case 'attributionGetterWithTimeout':
        _attributionGetterWithTimeout();
        break;
      case 'tpsSettingsGetter':
        _tpsSettingsGetter();
        break;
      case 'idfaGetter':
        _idfaGetter();
        break;
      case 'idfvGetter':
        _idfvGetter();
        break;
      case 'googleAdIdGetter':
        _googleAdIdGetter();
        break;
      case 'amazonAdIdGetter':
        _amazonAdIdGetter();
        break;
      case 'getLastDeeplink':
        _lastDeeplinkGetter();
        break;
      case 'sdkVersionGetter':
        _sdkVersionGetter();
        break;
    }
  }

  /// configure test options for the SDK
  void _testOptions() {
    final dynamic testOptions = {};
    testOptions['baseUrl'] = _overwriteUrl;
    testOptions['gdprUrl'] = _overwriteUrl;
    testOptions['subscriptionUrl'] = _overwriteUrl;
    testOptions['purchaseVerificationUrl'] = _overwriteUrl;
    testOptions['urlOverwrite'] = _overwriteUrl;
    
    if (_command.containsParameter('basePath')) {
      _basePath = _command.getFirstParameterValue('basePath');
      _gdprPath = _command.getFirstParameterValue('basePath');
      _subscriptionPath = _command.getFirstParameterValue('basePath');
      _purchaseVerificationPath = _command.getFirstParameterValue('basePath');
      _extraPath = _command.getFirstParameterValue('basePath');
    }
    
    if (_command.containsParameter('timerInterval')) {
      testOptions['timerIntervalInMilliseconds'] =
          _command.getFirstParameterValue('timerInterval');
    }
    
    if (_command.containsParameter('timerStart')) {
      testOptions['timerStartInMilliseconds'] =
          _command.getFirstParameterValue('timerStart');
    }
    
    if (_command.containsParameter('sessionInterval')) {
      testOptions['sessionIntervalInMilliseconds'] =
          _command.getFirstParameterValue('sessionInterval');
    }
    
    if (_command.containsParameter('subsessionInterval')) {
      testOptions['subsessionIntervalInMilliseconds'] =
          _command.getFirstParameterValue('subsessionInterval');
    }
    
    if (_command.containsParameter('tryInstallReferrer')) {
      testOptions['tryInstallReferrer'] =
          _command.getFirstParameterValue('tryInstallReferrer');
    }
    
    if (_command.containsParameter('noBackoffWait')) {
      testOptions['noBackoffWait'] =
          _command.getFirstParameterValue('noBackoffWait');
    }
    
    if (_command.containsParameter("doNotIgnoreSystemLifecycleBootstrap")) {
      final String? doNotIgnoreSystemLifecycleBootstrapString =
          _command.getFirstParameterValue("doNotIgnoreSystemLifecycleBootstrap");
      final bool doNotIgnoreSystemLifecycleBootstrap = 
          (doNotIgnoreSystemLifecycleBootstrapString == 'true');
      if (doNotIgnoreSystemLifecycleBootstrap) {
        testOptions['ignoreSystemLifecycleBootstrap'] = false;
      }
    }
    
    if (_command.containsParameter('adServicesFrameworkEnabled')) {
      testOptions['adServicesFrameworkEnabled'] =
          _command.getFirstParameterValue('adServicesFrameworkEnabled');
    }
    
    if (_command.containsParameter('attStatus')) {
      testOptions['attStatus'] =
          _command.getFirstParameterValue('attStatus');
    }
    
    if (_command.containsParameter('idfa')) {
      testOptions['idfa'] =
          _command.getFirstParameterValue('idfa');
    }
    
    bool useTestConnectionOptions = false;
    if (_command.containsParameter('teardown')) {
      final List<dynamic> teardownOptions = _command.getParameters('teardown')!;
      for (final String teardownOption in teardownOptions) {
        if (teardownOption == 'resetSdk') {
          testOptions['teardown'] = 'true';
          testOptions['basePath'] = _extraPath;
          testOptions['gdprPath'] = _extraPath;
          testOptions['subscriptionPath'] = _extraPath;
          testOptions['purchaseVerificationPath'] = _extraPath;
          testOptions['extraPath'] = _extraPath;
          // android specific
          testOptions['useTestConnectionOptions'] = 'true';
          testOptions['tryInstallReferrer'] = 'false';
          useTestConnectionOptions = true;
        }
        if (teardownOption == 'deleteState') {
          testOptions['deleteState'] = 'true';
        }
        if (teardownOption == 'resetTest') {
          _savedConfigs.clear();
          testOptions['timerIntervalInMilliseconds'] = '-1';
          testOptions['timerStartInMilliseconds'] = '-1';
          testOptions['sessionIntervalInMilliseconds'] = '-1';
          testOptions['subsessionIntervalInMilliseconds'] = '-1';
        }
        if (teardownOption == 'sdk') {
          testOptions['teardown'] = 'true';
          testOptions['basePath'] = null;
          testOptions['gdprPath'] = null;
          testOptions['subscriptionPath'] = null;
          testOptions['extraPath'] = null;
          // android specific
          testOptions['useTestConnectionOptions'] = 'false';
          useTestConnectionOptions = false;
        }
        if (teardownOption == 'test') {
          _savedConfigs.clear();
          testOptions['timerIntervalInMilliseconds'] = '-1';
          testOptions['timerStartInMilliseconds'] = '-1';
          testOptions['sessionIntervalInMilliseconds'] = '-1';
          testOptions['subsessionIntervalInMilliseconds'] = '-1';
        }
      }
    }
    Attribio.setTestOptions(testOptions);
    if (useTestConnectionOptions == true) {
      TestLib.setTestConnectionOptions();
    }
  }

  void _config() {
    int configNumber = 0;
    if (_command.containsParameter('configName')) {
      String configName = _command.getFirstParameterValue('configName')!;
      configNumber = int.parse(configName.substring(configName.length - 1));
    }

    AttribioConfig? attribioConfig;
    if (_savedConfigs[configNumber] != null) {
      attribioConfig = _savedConfigs[configNumber];
    } else {
      String appId = _command.getFirstParameterValue('appId')!;
      String? environmentString =
          _command.getFirstParameterValue('environment');
      AttribioEnvironment environment = environmentString == 'sandbox'
          ? AttribioEnvironment.sandbox
          : AttribioEnvironment.production;
      attribioConfig = new AttribioConfig(appId, environment);
      attribioConfig.logLevel = AttribioLogLevel.verbose;
      _savedConfigs.putIfAbsent(configNumber, () => attribioConfig);
    }

    if (_command.containsParameter("storeName") && _command.containsParameter("storeAppId"))
    {
      var storeName = _command.getFirstParameterValue("storeName");
      var storeAppId = _command.getFirstParameterValue("storeAppId");
      AttribioStoreInfo storeInfo = new AttribioStoreInfo(storeName);
      storeInfo.storeAppId = storeAppId;

      attribioConfig!.storeInfo = storeInfo;
    }

    if (_command.containsParameter('firstSessionDelayEnabled')) {
      if(_command.getFirstParameterValue('firstSessionDelayEnabled') ==
          'true'){
        attribioConfig!.isFirstSessionDelayEnabled = true;
      }
    }

    if (_command.containsParameter('logLevel')) {
      String? logLevelString = _command.getFirstParameterValue('logLevel');
      AttribioLogLevel? logLevel;
      switch (logLevelString) {
        case 'verbose':
          logLevel = AttribioLogLevel.verbose;
          break;
        case 'debug':
          logLevel = AttribioLogLevel.debug;
          break;
        case 'info':
          logLevel = AttribioLogLevel.info;
          break;
        case 'warn':
          logLevel = AttribioLogLevel.warn;
          break;
        case 'error':
          logLevel = AttribioLogLevel.error;
          break;
        case 'suppress':
          logLevel = AttribioLogLevel.suppress;
          break;
      }
      attribioConfig!.logLevel = logLevel;
    }

    if (_command.containsParameter('defaultTracker')) {
      attribioConfig!.defaultTracker =
          _command.getFirstParameterValue('defaultTracker');
    }

    if (_command.containsParameter('externalDeviceId')) {
      attribioConfig!.externalDeviceId =
          _command.getFirstParameterValue('externalDeviceId');
    }

    if (_command.containsParameter('coppaCompliant')) {
      attribioConfig!.isCoppaComplianceEnabled =
          _command.getFirstParameterValue('coppaCompliant') == 'true';
    }

    if (_command.containsParameter('playStoreKids')) {
      attribioConfig!.isPlayStoreKidsComplianceEnabled =
          _command.getFirstParameterValue('playStoreKids') == 'true';
    }

    if (_command.containsParameter('sendInBackground')) {
      if(_command.getFirstParameterValue('sendInBackground') == 'true')
      attribioConfig!.isSendingInBackgroundEnabled = true;
    }

    if (_command.containsParameter('allowAdServicesInfoReading')) {
      if(_command.getFirstParameterValue('allowAdServicesInfoReading') ==
          'false'){
        attribioConfig!.isAdServicesEnabled = false;
      }
    }

    if (_command.containsParameter('eventDeduplicationIdsMaxSize')) {
      String? maxIds = _command.getFirstParameterValue("eventDeduplicationIdsMaxSize");
      int maxIdCount = int.parse(maxIds!);
      attribioConfig!.eventDeduplicationIdsMaxSize = maxIdCount;
    }

    if (_command.containsParameter('allowSkAdNetworkHandling')) {
      if (_command.getFirstParameterValue('allowSkAdNetworkHandling') ==
          'false') {
        attribioConfig!.isSkanAttributionEnabled = false;
      }
    }

    if (_command.containsParameter('allowIdfaReading')) {
      if(_command.getFirstParameterValue('allowIdfaReading') == 'false') {
        attribioConfig!.isIdfaReadingEnabled = false;
      }
    }

    if (_command.containsParameter('allowAttUsage')) {
      if(_command.getFirstParameterValue('allowAttUsage') == 'false') {
        attribioConfig!.isAppTrackingTransparencyUsageEnabled = false;
      }
    }

    if (_command.containsParameter('allowAppSetIdReading')) {
      if(_command.getFirstParameterValue('allowAppSetIdReading') == 'false') {
        attribioConfig!.isAppSetIdReadingEnabled = false;
      }
    }

    if (Platform.isAndroid) {
      if (_command.containsParameter('appSetIdReadingEnabled')) {
        var appSetIdReadingEnabledS = _command.getFirstParameterValue('appSetIdReadingEnabled');
        var appSetIdReadingEnabled = appSetIdReadingEnabledS?.toLowerCase() == 'true';
        attribioConfig!.isAppSetIdReadingEnabled = appSetIdReadingEnabled;
      }
    }

    if (_command.containsParameter('fbIdReadingEnabled')) {
      attribioConfig!.isFbIdReadingEnabled =
          _command.getFirstParameterValue('fbIdReadingEnabled') == 'true';
    }

    if (_command.containsParameter('deviceIdsReadingEnabled')) {
      attribioConfig!.isDeviceIdsReadingEnabled =
          _command.getFirstParameterValue('deviceIdsReadingEnabled') == 'true';
    }

    if (_command.containsParameter('attConsentWaitingSeconds')) {
      attribioConfig!.attConsentWaitingInterval =
          double.parse(_command.getFirstParameterValue('attConsentWaitingSeconds')!);
    }

    // First clear all previous callback handlers.
    attribioConfig!.attributionCallback = null;
    attribioConfig.sessionSuccessCallback = null;
    attribioConfig.sessionFailureCallback = null;
    attribioConfig.eventSuccessCallback = null;
    attribioConfig.eventFailureCallback = null;
    attribioConfig.deferredDeeplinkCallback = null;
    attribioConfig.remoteTriggerCallback = null;
    attribioConfig.skanUpdatedCallback = null;
    attribioConfig.thirdPartySharingSettingsChangedCallback = null;
    attribioConfig.directDeeplinkCallback = null;

    // TODO: Deeplinking in Flutter example.
    // https://github.com/flutter/flutter/issues/8711#issuecomment-304681212
    if (_command.containsParameter('deferredDeeplinkCallback')) {
      String? localBasePath = _extraPath;
      attribioConfig.isDeferredDeeplinkOpeningEnabled =
          _command.getFirstParameterValue('deferredDeeplinkCallback') == 'true';
      print(
          '[CommandExecutor]: Deferred deeplink callback, isDeferredDeeplinkOpeningEnabled: ${attribioConfig.isDeferredDeeplinkOpeningEnabled}');
      attribioConfig.deferredDeeplinkCallback = (String? deeplink) {
        print('[CommandExecutor]: Sending deeplink info to server: $deeplink');
        TestLib.addInfoToSend('deeplink', deeplink);
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('directDeeplinkCallback')) {
      String? localBasePath = _extraPath;
      attribioConfig.directDeeplinkCallback = (String? deeplink) {
        print('[CommandExecutor]: Sending direct deeplink info to server: $deeplink');
        TestLib.addInfoToSend('direct_deeplink', deeplink);
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('attributionCallbackSendAll')) {
      String? localBasePath = _extraPath;
      attribioConfig.attributionCallback = (AttribioAttribution attribution) {
        print('[CommandExecutor]: Attribution Callback: $attribution');
        TestLib.addInfoToSend('tracker_token', attribution.trackerToken);
        TestLib.addInfoToSend('tracker_name', attribution.trackerName);
        TestLib.addInfoToSend('network', attribution.network);
        TestLib.addInfoToSend('campaign', attribution.campaign);
        TestLib.addInfoToSend('adgroup', attribution.adgroup);
        TestLib.addInfoToSend('creative', attribution.creative);
        TestLib.addInfoToSend('click_label', attribution.clickLabel);
        TestLib.addInfoToSend('cost_type', attribution.costType);
        TestLib.addInfoToSend('cost_amount', attribution.costAmount.toString());
        TestLib.addInfoToSend('cost_currency', attribution.costCurrency);
        TestLib.addInfoToSend('fb_install_referrer', attribution.fbInstallReferrer);

        if(attribution.jsonResponse != null){
          try {
            String rawJson = attribution.jsonResponse!;
            print(rawJson);

            // Ensure it's a valid JSON string
            if (rawJson.isEmpty) {
              throw FormatException("Empty JSON response");
            }

            Map<String, dynamic> jsonMap = jsonDecode(rawJson);
            if (Platform.isIOS) {
              jsonMap.remove('fb_install_referrer');
            }

            String jsonString = jsonEncode(jsonMap);
            TestLib.addInfoToSend('json_response', jsonString);
          } catch (e) {
            print("JSON Parsing Error: $e");
          }
        }
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('sessionCallbackSendSuccess')) {
      String? localBasePath = _extraPath;
      attribioConfig.sessionSuccessCallback =
          (AttribioSessionSuccess sessionSuccessResponseData) {
        print(
            '[CommandExecutor]: Session Callback Success: $sessionSuccessResponseData');
        TestLib.addInfoToSend('message', sessionSuccessResponseData.message);
        TestLib.addInfoToSend(
            'timestamp', sessionSuccessResponseData.timestamp);
        TestLib.addInfoToSend('adid', sessionSuccessResponseData.adid);
        if (sessionSuccessResponseData.jsonResponse != null) {
          TestLib.addInfoToSend(
              'jsonResponse', sessionSuccessResponseData.jsonResponse);
        }
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('sessionCallbackSendFailure')) {
      String? localBasePath = _extraPath;
      attribioConfig.sessionFailureCallback =
          (AttribioSessionFailure sessionFailureResponseData) {
        print(
            '[CommandExecutor]: Session Callback Failure: $sessionFailureResponseData');
        TestLib.addInfoToSend('message', sessionFailureResponseData.message);
        TestLib.addInfoToSend(
            'timestamp', sessionFailureResponseData.timestamp);
        TestLib.addInfoToSend('adid', sessionFailureResponseData.adid);
        TestLib.addInfoToSend(
            'willRetry', sessionFailureResponseData.willRetry.toString());
        if (sessionFailureResponseData.jsonResponse != null) {
          TestLib.addInfoToSend(
              'jsonResponse', sessionFailureResponseData.jsonResponse);
        }
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('eventCallbackSendSuccess')) {
      String? localBasePath = _extraPath;
      attribioConfig.eventSuccessCallback =
          (AttribioEventSuccess eventSuccessResponseData) {
        print(
            '[CommandExecutor]: Event Callback Success: $eventSuccessResponseData');
        TestLib.addInfoToSend('message', eventSuccessResponseData.message);
        TestLib.addInfoToSend('timestamp', eventSuccessResponseData.timestamp);
        TestLib.addInfoToSend('adid', eventSuccessResponseData.adid);
        TestLib.addInfoToSend(
            'eventToken', eventSuccessResponseData.eventToken);
        TestLib.addInfoToSend(
            'callbackId', eventSuccessResponseData.callbackId);
        if (eventSuccessResponseData.jsonResponse != null) {
          TestLib.addInfoToSend(
              'jsonResponse', eventSuccessResponseData.jsonResponse);
        }
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('eventCallbackSendFailure')) {
      String? localBasePath = _extraPath;
      attribioConfig.eventFailureCallback =
          (AttribioEventFailure eventFailureResponseData) {
        print(
            '[CommandExecutor]: Event Callback Failure: $eventFailureResponseData');
        TestLib.addInfoToSend('message', eventFailureResponseData.message);
        TestLib.addInfoToSend('timestamp', eventFailureResponseData.timestamp);
        TestLib.addInfoToSend('adid', eventFailureResponseData.adid);
        TestLib.addInfoToSend(
            'eventToken', eventFailureResponseData.eventToken);
        TestLib.addInfoToSend(
            'callbackId', eventFailureResponseData.callbackId);
        TestLib.addInfoToSend(
            'willRetry', eventFailureResponseData.willRetry.toString());
        if (eventFailureResponseData.jsonResponse != null) {
          TestLib.addInfoToSend(
              'jsonResponse', eventFailureResponseData.jsonResponse.toString());
        }
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('skanCallback')) {
      String? localBasePath = _extraPath;
      attribioConfig.skanUpdatedCallback =
          (Map<String, String> data) {
        print(
            '[CommandExecutor]: Skan Callback: $data');
        data.forEach((k, v) => TestLib.addInfoToSend(k, v));
        TestLib.sendInfoToServer(localBasePath);
      };
    }

    if (_command.containsParameter('remoteTriggerCallback')) {
      String? localBasePath = _extraPath;
      attribioConfig.remoteTriggerCallback =
          (AttribioRemoteTrigger remoteTrigger) {
        print(
            '[CommandExecutor]: Remote Trigger Callback: ${remoteTrigger.label}, payload: ${remoteTrigger.payloadJson}');
        TestLib.sendInfoMapToServer(localBasePath, <String, String?>{
          'label': remoteTrigger.label,
          'payload': remoteTrigger.payloadJson,
        });
      };
    }

    if (_command.containsParameter('thirdPartySharingSettingsChangedCallbackSendAll')) {
      String? localBasePath = _extraPath;
      attribioConfig.thirdPartySharingSettingsChangedCallback =
          (AttribioThirdPartySharingResult thirdPartySharingResult) {
        print(
            '[CommandExecutor]: Third Party Sharing Settings Changed Callback: ${thirdPartySharingResult.thirdPartySharingSettingsJson}');
        TestLib.sendInfoMapToServer(localBasePath, <String, String?>{
          'third_party_sharing_settings':
              thirdPartySharingResult.thirdPartySharingSettingsJson,
        });
      };
    }
  }

  void _initSdk() {
    _config();
    int configNumber = 0;
    if (_command.containsParameter('configName')) {
      String configName = _command.getFirstParameterValue('configName')!;
      configNumber = int.parse(configName.substring(configName.length - 1));
    }

    AttribioConfig attribioConfig = _savedConfigs[configNumber]!;
    Attribio.initSdk(attribioConfig);
    _savedConfigs.remove(configNumber);
  }

  void _resume() {
    Attribio.onResume();
  }

  void _pause() {
    Attribio.onPause();
  }

  void _setEnabled() {
    bool isEnabled = _command.getFirstParameterValue('enabled') == 'true';
    if(isEnabled) {
      Attribio.enable();
    }else{
      Attribio.disable();
    }
  }

  void _setOfflineMode() {
    bool isEnabled = _command.getFirstParameterValue('enabled') == 'true';
    if(isEnabled){
     Attribio.switchToOfflineMode();
    }else{
      Attribio.switchBackToOnlineMode();
    }
  }

  void _openDeeplink() {
    String deeplink = _command.getFirstParameterValue('deeplink')!;
    String? referrer = _command.getFirstParameterValue('referrer');
    AttribioDeeplink attribioDeeplink = new AttribioDeeplink(deeplink);
    attribioDeeplink!.referrer = referrer;
    Attribio.processDeeplink(attribioDeeplink);
  }

  void _gdprForgetMe() {
    Attribio.gdprForgetMe();
  }

  void _adidGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    Attribio.getAdid().then((adid) {
      TestLib.addInfoToSend('adid', adid);
      TestLib.addInfoToSend('test_callback_id', testCallbackId);
      TestLib.sendInfoToServer(localExtraPath);
    });
  }

  void _endFirstSessionDelay(){
    Attribio.endFirstSessionDelay();
  }

  void _coppaComplianceInDelay(){
    bool isEnabled = _command.getFirstParameterValue('isEnabled') == 'true';
    if(isEnabled) {
      Attribio.enableCoppaComplianceInDelay();
    }else{
      Attribio.disableCoppaComplianceInDelay();
    }
  }

  void _playStoreKidsComplianceInDelay(){
    bool isEnabled = _command.getFirstParameterValue('isEnabled') == 'true';
    if(isEnabled) {
      print("enablePlayStoreKidsComplianceInDelay");
      Attribio.enablePlayStoreKidsComplianceInDelay();
    }else{
      print("disablePlayStoreKidsComplianceInDelay");
      Attribio.disablePlayStoreKidsComplianceInDelay();
    }
  }

  void _externalDeviceIdInDelay(){
    String externalDeviceId = _command.getFirstParameterValue("externalDeviceId")!;
    Attribio.setExternalDeviceIdInDelay(externalDeviceId);
  }

  void _processDeeplink() {
    String deeplink = _command.getFirstParameterValue('deeplink')!;
    String? referrer = _command.getFirstParameterValue('referrer');
    AttribioDeeplink attribioDeeplink = new AttribioDeeplink(deeplink);
    attribioDeeplink!.referrer = referrer;
    Attribio.processAndResolveDeeplink(attribioDeeplink).then((resolvedLink) {
      String? localBasePath = _basePath;
      TestLib.addInfoToSend('resolved_link', resolvedLink);
      TestLib.sendInfoToServer(localBasePath);
    });
  }

  void _attributionGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    Attribio.getAttribution().then((attribution){
      if(attribution != null) {
        Map<String, String?> fields = <String, String?>{};
        fields["tracker_token"] = attribution.trackerToken;
        fields["tracker_name"] = attribution.trackerName;
        fields["network"] = attribution.network;
        fields["campaign"] = attribution.campaign;
        fields["adgroup"] = attribution.adgroup;
        fields["creative"] = attribution.creative;
        fields["click_label"] = attribution.clickLabel;
        fields["cost_type"] = attribution.costType;
        fields["cost_amount"] = attribution.costAmount?.toString();
        fields["cost_currency"] = attribution.costCurrency;
        fields["fb_install_referrer"] = attribution.fbInstallReferrer;
        if (attribution.jsonResponse != null) {
          try {
            String rawJson = attribution.jsonResponse!;
            print(rawJson);

            // Ensure it's a valid JSON string
            if (rawJson.isEmpty) {
              throw FormatException("Empty JSON response");
            }

            Map<String, dynamic> jsonMap = jsonDecode(rawJson);
            if (Platform.isIOS) {
              jsonMap.remove('fb_install_referrer');
            }

            String jsonString = jsonEncode(jsonMap);
            TestLib.addInfoToSend('json_response', jsonString);
          } catch (e) {
            print("JSON Parsing Error: $e");
          }
        }
        fields.forEach((key, value) {
          TestLib.addInfoToSend(key, value);
        });
        TestLib.addInfoToSend('test_callback_id', testCallbackId);
        TestLib.sendInfoToServer(localExtraPath);
      }
    });
  }

  void _adidGetterWithTimeout() {
    var timeoutStr = _command.getFirstParameterValue('timeout');
    var timeout = int.parse(timeoutStr!);
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    Attribio.getAdidWithTimeout(timeout).then((adid) {
      if (adid != null) {
        TestLib.addInfoToSend('adid', adid);
      } else {
        if (Platform.isIOS) {
          TestLib.addInfoToSend('adid', 'nil');
        } else if (Platform.isAndroid) {
          TestLib.addInfoToSend('adid', 'null');
        }
      }
      TestLib.addInfoToSend('test_callback_id', testCallbackId);
      TestLib.sendInfoToServer(localExtraPath);
    });
  }

  void _attributionGetterWithTimeout() {
    var timeoutStr = _command.getFirstParameterValue('timeout');
    var timeout = int.parse(timeoutStr!);
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localBasePath = _basePath;

    Attribio.getAttributionWithTimeout(timeout).then((attribution) {
      if (attribution != null) {
        Map<String, String?> fields = <String, String?>{};
        fields["tracker_token"] = attribution.trackerToken;
        fields["tracker_name"] = attribution.trackerName;
        fields["network"] = attribution.network;
        fields["campaign"] = attribution.campaign;
        fields["adgroup"] = attribution.adgroup;
        fields["creative"] = attribution.creative;
        fields["click_label"] = attribution.clickLabel;
        fields["cost_type"] = attribution.costType;
        fields["cost_amount"] = attribution.costAmount?.toString();
        fields["cost_currency"] = attribution.costCurrency;
        fields["fb_install_referrer"] = attribution.fbInstallReferrer;
        if (attribution.jsonResponse != null && attribution.jsonResponse!.isNotEmpty) {
          try {
            String rawJson = attribution.jsonResponse!;
            print(rawJson);

            // Ensure it's a valid JSON string
            if (rawJson.isEmpty) {
              throw FormatException("Empty JSON response");
            }

            Map<String, dynamic> jsonMap = jsonDecode(rawJson);
            if (Platform.isIOS) {
              jsonMap.remove('fb_install_referrer');
            }

            String jsonString = jsonEncode(jsonMap);
            TestLib.addInfoToSend('json_response', jsonString);
          } catch (e) {
            print("JSON Parsing Error: $e");
          }
        }
        fields.forEach((key, value) {
          TestLib.addInfoToSend(key, value);
        });
      } else {
        if (Platform.isIOS) {
          TestLib.addInfoToSend('attribution', 'nil');
        } else if (Platform.isAndroid) {
          TestLib.addInfoToSend('attribution', 'null');
        }
      }
      TestLib.addInfoToSend('test_callback_id', testCallbackId);
      TestLib.sendInfoToServer(localBasePath);
    });
  }

  void _tpsSettingsGetter() {
    var timeoutStr = _command.getFirstParameterValue('timeout');
    var timeout = int.parse(timeoutStr!);
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    Attribio.getThirdPartySharingSettingsWithTimeout(timeout).then((result) {
      if (result != null) {
        TestLib.addInfoToSend(
            'third_party_sharing', result.thirdPartySharingSettingsJson);
      } else {
        if (Platform.isIOS) {
          TestLib.addInfoToSend('third_party_sharing', 'nil');
        } else if (Platform.isAndroid) {
          TestLib.addInfoToSend('third_party_sharing', 'null');
        }
      }
      TestLib.addInfoToSend('test_callback_id', testCallbackId);
      TestLib.sendInfoToServer(localExtraPath);
    });
  }

  void _lastDeeplinkGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    Attribio.getLastDeeplink().then((lastDeeplink) {
      TestLib.addInfoToSend('last_deeplink', lastDeeplink);
      TestLib.addInfoToSend('test_callback_id', testCallbackId);
      TestLib.sendInfoToServer(localExtraPath);
    });
  }

  void _idfaGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    if (Platform.isIOS) {
      Attribio.getIdfa().then((idfa) {
        TestLib.addInfoToSend('idfa', idfa);
        TestLib.addInfoToSend('test_callback_id', testCallbackId);
        TestLib.sendInfoToServer(localExtraPath);
      });
    } else {
      print('[Attribio]: Error! IDFA is not available on this platform.');
    }
  }

  void _idfvGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    if (Platform.isIOS) {
      Attribio.getIdfv().then((idfv) {
        TestLib.addInfoToSend('idfv', idfv);
        TestLib.addInfoToSend('test_callback_id', testCallbackId);
        TestLib.sendInfoToServer(localExtraPath);
      });
    } else {
      print('[Attribio]: Error! IDFV is not available on this platform.');
    }
  }

  void _googleAdIdGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    if (Platform.isAndroid) {
      Attribio.getGoogleAdId().then((googleAdId) {
        TestLib.addInfoToSend('gps_adid', googleAdId);
        TestLib.addInfoToSend('test_callback_id', testCallbackId);
        TestLib.sendInfoToServer(localExtraPath);
      });
    } else {
      print('[Attribio]: Error! Google Advertising ID is not available on this platform.');
    }
  }

  void _amazonAdIdGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    if (Platform.isAndroid) {
      Attribio.getAmazonAdId().then((amazonAdId) {
        TestLib.addInfoToSend('fire_adid', amazonAdId);
        TestLib.addInfoToSend('test_callback_id', testCallbackId);
        TestLib.sendInfoToServer(localExtraPath);
      });
    } else {
      print('[Attribio]: Error! Amazon Fire Advertising ID is not available on this platform.');
    }
  }

  void _sdkVersionGetter() {
    var testCallbackId = _command.getFirstParameterValue('testCallbackId');
    String? localExtraPath = _extraPath;

    Attribio.getSdkVersion().then((sdkVersion) {
      TestLib.addInfoToSend('sdk_version', sdkVersion);
      TestLib.addInfoToSend('test_callback_id', testCallbackId);
      TestLib.sendInfoToServer(localExtraPath);
    });
  }
}
