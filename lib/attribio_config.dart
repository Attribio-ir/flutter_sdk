import 'dart:convert';

import 'package:attribio_sdk/attribio_attribution.dart';
import 'package:attribio_sdk/attribio_event_failure.dart';
import 'package:attribio_sdk/attribio_event_success.dart';
import 'package:attribio_sdk/attribio_remote_trigger.dart';
import 'package:attribio_sdk/attribio_session_failure.dart';
import 'package:attribio_sdk/attribio_session_success.dart';
import 'package:attribio_sdk/attribio_store_info.dart';
import 'package:attribio_sdk/attribio_third_party_sharing_result.dart';

enum AttribioLogLevel { verbose, debug, info, warn, error, suppress }

enum AttribioEnvironment { production, sandbox }

typedef void AttributionCallback(AttribioAttribution attributionData);
typedef void SessionSuccessCallback(AttribioSessionSuccess successData);
typedef void SessionFailureCallback(AttribioSessionFailure failureData);
typedef void EventSuccessCallback(AttribioEventSuccess successData);
typedef void EventFailureCallback(AttribioEventFailure failureData);
typedef void DeferredDeeplinkCallback(String? deeplink);
typedef void DirectDeeplinkCallback(String? deeplink);
typedef void RemoteTriggerCallback(AttribioRemoteTrigger remoteTrigger);
typedef void SkanUpdatedCallback(Map<String, String> skanUpdateData);
typedef void ThirdPartySharingSettingsChangedCallback(
    AttribioThirdPartySharingResult thirdPartySharingResult);

class AttribioConfig {
  static const String _attributionCallbackName = 'ykt-attribution-changed';
  static const String _sessionSuccessCallbackName = 'ykt-session-success';
  static const String _sessionFailureCallbackName = 'ykt-session-failure';
  static const String _eventSuccessCallbackName = 'ykt-event-success';
  static const String _eventFailureCallbackName = 'ykt-event-failure';
  static const String _deferredDeeplinkCallbackName = 'ykt-deferred-deeplink';
  static const String _remoteTriggerCallbackName = 'ykt-remote-trigger';
  static const String _skanUpdatedCallbackName = 'ykt-skan-updated';
  static const String _thirdPartySharingSettingsChangedCallbackName =
      'ykt-third-party-sharing-settings-changed';

  final String _appId;
  final AttribioEnvironment _environment;

  // common
  bool? isSendingInBackgroundEnabled;
  bool? isCostDataInAttributionEnabled;
  bool? isDeviceIdsReadingOnceEnabled;
  bool? isCoppaComplianceEnabled;
  bool? isDeferredDeeplinkOpeningEnabled;
  bool? isFirstSessionDelayEnabled;
  bool? isFbIdReadingEnabled;
  bool? isDeviceIdsReadingEnabled;

  // ios only
  bool? isSkanAttributionEnabled;
  bool? isAdServicesEnabled;
  bool? isIdfaReadingEnabled;
  bool? isIdfvReadingEnabled;
  bool? isLinkMeEnabled;
  bool? isAppTrackingTransparencyUsageEnabled;

  // android only
  bool? isPreinstallTrackingEnabled;
  bool? isPlayStoreKidsComplianceEnabled;
  bool? isAppSetIdReadingEnabled;

  num? attConsentWaitingInterval;
  num? eventDeduplicationIdsMaxSize;

  String? sdkPrefix;
  String? defaultTracker;
  String? externalDeviceId;
  String? processName;
  String? preinstallFilePath;
  String? fbAppId;

  bool? _isDataResidency;
  bool? _useSubdomains;
  List<String> _urlStrategyDomains = [];

  AttribioLogLevel? logLevel;
  AttributionCallback? attributionCallback;
  AttribioStoreInfo? storeInfo;
  SessionSuccessCallback? sessionSuccessCallback;
  SessionFailureCallback? sessionFailureCallback;
  EventSuccessCallback? eventSuccessCallback;
  EventFailureCallback? eventFailureCallback;
  DeferredDeeplinkCallback? deferredDeeplinkCallback;
  DirectDeeplinkCallback? directDeeplinkCallback;
  RemoteTriggerCallback? remoteTriggerCallback;
  SkanUpdatedCallback? skanUpdatedCallback;
  ThirdPartySharingSettingsChangedCallback?
      thirdPartySharingSettingsChangedCallback;

  AttribioConfig(this._appId, this._environment);

  void setUrlStrategy(List<String> urlStrategyDomains, bool useSubdomains, bool isDataResidency) {
    _urlStrategyDomains.addAll(urlStrategyDomains);
    _useSubdomains = useSubdomains;
    _isDataResidency = isDataResidency;
  }

  Map<String, String?> get toMap {
    Map<String, String?> configMap = {
      'sdkPrefix': sdkPrefix,
      'appId': _appId,
      'environment': _environment
          .toString()
          .substring(_environment.toString().indexOf('.') + 1),
    };

    if (processName != null) {
      configMap['processName'] = processName;
    }
    if (logLevel != null) {
      configMap['logLevel'] =
          logLevel.toString().substring(logLevel.toString().indexOf('.') + 1);
    }
    if (defaultTracker != null) {
      configMap['defaultTracker'] = defaultTracker;
    }
    if (externalDeviceId != null) {
      configMap['externalDeviceId'] = externalDeviceId;
    }
    if (eventDeduplicationIdsMaxSize != null) {
      configMap['eventDeduplicationIdsMaxSize'] = eventDeduplicationIdsMaxSize.toString();
    }
    if (preinstallFilePath != null) {
      configMap['preinstallFilePath'] = preinstallFilePath;
    }
    if (fbAppId != null) {
      configMap['fbAppId'] = fbAppId;
    }
    if (storeInfo != null) {
      configMap['storeInfo'] = json.encode(storeInfo!.toMap);
    }
    if (_urlStrategyDomains.isEmpty != true ) {
      configMap['urlStrategyDomains'] = json.encode(_urlStrategyDomains);
    }
    if (_isDataResidency != null) {
      configMap['isDataResidency'] = _isDataResidency.toString();
    }
    if (_useSubdomains != null) {
      configMap['useSubdomains'] = _useSubdomains.toString();
    }
    if (isCostDataInAttributionEnabled != null) {
      configMap['isCostDataInAttributionEnabled'] = isCostDataInAttributionEnabled.toString();
    }
    if (isSendingInBackgroundEnabled != null) {
      configMap['isSendingInBackgroundEnabled'] = isSendingInBackgroundEnabled.toString();
    }
    if (isCostDataInAttributionEnabled != null) {
      configMap['isCostDataInAttributionEnabled'] = isCostDataInAttributionEnabled.toString();
    }
    if (isPreinstallTrackingEnabled != null) {
      configMap['isPreinstallTrackingEnabled'] = isPreinstallTrackingEnabled.toString();
    }
    if (isPlayStoreKidsComplianceEnabled != null) {
      configMap['isPlayStoreKidsComplianceEnabled'] = isPlayStoreKidsComplianceEnabled.toString();
    }
    if (isCoppaComplianceEnabled != null) {
      configMap['isCoppaComplianceEnabled'] = isCoppaComplianceEnabled.toString();
    }
    if (isFirstSessionDelayEnabled != null) {
      configMap['isFirstSessionDelayEnabled'] = isFirstSessionDelayEnabled.toString();
    }
    if (isAppTrackingTransparencyUsageEnabled != null) {
      configMap['isAppTrackingTransparencyUsageEnabled'] = isAppTrackingTransparencyUsageEnabled.toString();
    }
    if (isDeviceIdsReadingOnceEnabled != null) {
      configMap['isDeviceIdsReadingOnceEnabled'] = isDeviceIdsReadingOnceEnabled.toString();
    }
    if (isLinkMeEnabled != null) {
      configMap['isLinkMeEnabled'] = isLinkMeEnabled.toString();
    }
    if (isAdServicesEnabled != null) {
      configMap['isAdServicesEnabled'] = isAdServicesEnabled.toString();
    }
    if (isIdfaReadingEnabled != null) {
      configMap['isIdfaReadingEnabled'] = isIdfaReadingEnabled.toString();
    }
    if (isIdfvReadingEnabled != null) {
      configMap['isIdfvReadingEnabled'] = isIdfvReadingEnabled.toString();
    }
    if (isSkanAttributionEnabled != null) {
      configMap['isSkanAttributionEnabled'] = isSkanAttributionEnabled.toString();
    }
    if (isDeferredDeeplinkOpeningEnabled != null) {
      configMap['isDeferredDeeplinkOpeningEnabled'] = isDeferredDeeplinkOpeningEnabled.toString();
    }
    if (isAppSetIdReadingEnabled != null) {
      configMap['isAppSetIdReadingEnabled'] = isAppSetIdReadingEnabled.toString();
    }
    if (isFbIdReadingEnabled != null) {
      configMap['isFbIdReadingEnabled'] = isFbIdReadingEnabled.toString();
    }
    if (isDeviceIdsReadingEnabled != null) {
      configMap['isDeviceIdsReadingEnabled'] = isDeviceIdsReadingEnabled.toString();
    }
    if (attConsentWaitingInterval != null) {
      configMap['attConsentWaitingInterval'] = attConsentWaitingInterval.toString();
    }
    if (attributionCallback != null) {
      configMap['attributionCallback'] = _attributionCallbackName;
    }
    if (sessionSuccessCallback != null) {
      configMap['sessionSuccessCallback'] = _sessionSuccessCallbackName;
    }
    if (sessionFailureCallback != null) {
      configMap['sessionFailureCallback'] = _sessionFailureCallbackName;
    }
    if (eventSuccessCallback != null) {
      configMap['eventSuccessCallback'] = _eventSuccessCallbackName;
    }
    if (eventFailureCallback != null) {
      configMap['eventFailureCallback'] = _eventFailureCallbackName;
    }
    if (deferredDeeplinkCallback != null) {
      configMap['deferredDeeplinkCallback'] = _deferredDeeplinkCallbackName;
    }
    if (remoteTriggerCallback != null) {
      configMap['remoteTriggerCallback'] = _remoteTriggerCallbackName;
    }
    if (skanUpdatedCallback != null) {
      configMap['skanUpdatedCallback'] = _skanUpdatedCallbackName;
    }
    if (thirdPartySharingSettingsChangedCallback != null) {
      configMap['thirdPartySharingSettingsChangedCallback'] =
          _thirdPartySharingSettingsChangedCallbackName;
    }

    return configMap;
  }
}
