import 'package:attribio_sdk/attribio.dart';
import 'package:attribio_sdk/attribio_attribution.dart';
import 'package:attribio_sdk/attribio_config.dart';
import 'package:attribio_sdk/attribio_event_failure.dart';
import 'package:attribio_sdk/attribio_event_success.dart';
import 'package:attribio_sdk/attribio_remote_trigger.dart';
import 'package:attribio_sdk/attribio_session_failure.dart';
import 'package:attribio_sdk/attribio_session_success.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const AttribioExampleApp());
}

/// main application widget for Attribio Flutter Example App
class AttribioExampleApp extends StatelessWidget {
  const AttribioExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Attribio Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
      ),
      home: const HomePage(),
    );
  }
}

/// home page showcasing Attribio SDK functionality
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  // event tokens for demonstration
  static const String _eventTokenSimple = 'g3mfiw';
  
  // attribio configuration constants
  static const String _appId = '2fm9gkqu';
  static const AttribioEnvironment _environment = AttribioEnvironment.sandbox;
  static const AttribioLogLevel _logLevel = AttribioLogLevel.verbose;
  
  // attribio brand colors
  static const Color _attribioNavy = Color(0xFF1B2951);
  static const Color _attribioNavyLight = Color(0xFF2A3A5C);
  
  // ui state
  String _toggleButtonText = 'Toggle SDK';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeAttribioSdk();
    _updateToggleButtonText();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// initialize the Attribio SDK with configuration
  Future<void> _initializeAttribioSdk() async {
    setState(() => _isLoading = true);
    
    try {
      final config = AttribioConfig(_appId, _environment);
      config.logLevel = _logLevel;

      // configure attribution callback
      config.attributionCallback = _handleAttributionCallback;
      
      // configure session callbacks
      config.sessionSuccessCallback = _handleSessionSuccess;
      config.sessionFailureCallback = _handleSessionFailure;
      
      // configure event callbacks
      config.eventSuccessCallback = _handleEventSuccess;
      config.eventFailureCallback = _handleEventFailure;
      
      // configure deeplink callback
      config.deferredDeeplinkCallback = _handleDeferredDeeplink;
      config.directDeeplinkCallback = _handleDirectDeeplink;

      // configure remote trigger callback
      config.remoteTriggerCallback = _handleRemoteTrigger;
      
      // configure SKAN callback
      config.skanUpdatedCallback = _handleSkanUpdate;

      // setup global parameters for demonstration

      // initialize the SDK
      Attribio.initSdk(config);
      
      print('[AttribioExample]: SDK initialized successfully');
    } catch (e) {
      print('[AttribioExample]: Failed to initialize SDK: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// setup global callback and partner parameters
  /// handle attribution updates
  void _handleAttributionCallback(AttribioAttribution attribution) {
    print('[AttribioExample]: Attribution changed!');
    
    final attributionData = <String, String?>{
      'Tracker token': attribution.trackerToken,
      'Tracker name': attribution.trackerName,
      'Campaign': attribution.campaign,
      'Network': attribution.network,
      'Creative': attribution.creative,
      'Adgroup': attribution.adgroup,
      'Click label': attribution.clickLabel,
      'Cost type': attribution.costType,
      'Cost amount': attribution.costAmount?.toString(),
      'Cost currency': attribution.costCurrency,
      'FB install referrer': attribution.fbInstallReferrer,
    };

    attributionData.forEach((key, value) {
      if (value != null) {
        print('[AttribioExample]: $key: $value');
      }
    });

    if (attribution.jsonResponse != null) {
      print('[AttribioExample]: JSON response: ${attribution.jsonResponse}');
    }
  }

  /// handle successful session tracking
  void _handleSessionSuccess(AttribioSessionSuccess sessionSuccess) {
    print('[AttribioExample]: Session tracking success!');
    _logSessionData('Success', sessionSuccess.message, sessionSuccess.timestamp, 
                   sessionSuccess.adid, sessionSuccess.jsonResponse);
  }

  /// handle failed session tracking
  void _handleSessionFailure(AttribioSessionFailure sessionFailure) {
    print('[AttribioExample]: Session tracking failure!');
    _logSessionData('Failure', sessionFailure.message, sessionFailure.timestamp, 
                   sessionFailure.adid, sessionFailure.jsonResponse);
    
    if (sessionFailure.willRetry != null) {
      print('[AttribioExample]: Will retry: ${sessionFailure.willRetry}');
    }
  }

  /// helper method to log session data
  void _logSessionData(String type, String? message, String? timestamp, 
                      String? adid, String? jsonResponse) {
    if (message != null) print('[AttribioExample]: Message: $message');
    if (timestamp != null) print('[AttribioExample]: Timestamp: $timestamp');
    if (adid != null) print('[AttribioExample]: Adid: $adid');
    if (jsonResponse != null) print('[AttribioExample]: JSON response: $jsonResponse');
  }

  /// handle successful event tracking
  void _handleEventSuccess(AttribioEventSuccess eventSuccess) {
    print('[AttribioExample]: Event tracking success!');
    _logEventData('Success', eventSuccess.eventToken, eventSuccess.message, 
                 eventSuccess.timestamp, eventSuccess.adid, eventSuccess.callbackId, 
                 eventSuccess.jsonResponse, null);
  }

  /// handle failed event tracking
  void _handleEventFailure(AttribioEventFailure eventFailure) {
    print('[AttribioExample]: Event tracking failure!');
    _logEventData('Failure', eventFailure.eventToken, eventFailure.message, 
                 eventFailure.timestamp, eventFailure.adid, eventFailure.callbackId, 
                 eventFailure.jsonResponse, eventFailure.willRetry);
  }

  /// helper method to log event data
  void _logEventData(String type, String? eventToken, String? message, 
                    String? timestamp, String? adid, String? callbackId, 
                    String? jsonResponse, bool? willRetry) {
    if (eventToken != null) print('[AttribioExample]: Event token: $eventToken');
    if (message != null) print('[AttribioExample]: Message: $message');
    if (timestamp != null) print('[AttribioExample]: Timestamp: $timestamp');
    if (adid != null) print('[AttribioExample]: Adid: $adid');
    if (callbackId != null) print('[AttribioExample]: Callback ID: $callbackId');
    if (willRetry != null) print('[AttribioExample]: Will retry: $willRetry');
    if (jsonResponse != null) print('[AttribioExample]: JSON response: $jsonResponse');
  }

  /// handle deferred deeplinks
  Future<void> _handleDeferredDeeplink(String? uri) async {
    print('[AttribioExample]: Received deferred deeplink: $uri');

    if (!mounted) {
      return;
    }

    _showDialog(
      'Deferred deeplink',
      uri == null
          ? 'Deferred deep link:\n\n(null)'
          : 'Deferred deep link:\n\n$uri',
    );
  }

  /// handle direct deeplinks
  void _handleDirectDeeplink(String? uri) {
    print('[AttribioExample]: Received direct deeplink: $uri');

    if (!mounted) {
      return;
    }

    _showDialog(
      'Direct deeplink',
      uri == null
          ? 'Direct deep link:\n\n(null)'
          : 'Direct deep link:\n\n$uri',
    );
  }

  /// handle remote trigger callbacks
  void _handleRemoteTrigger(AttribioRemoteTrigger remoteTrigger) {
    print('[AttribioExample]: Received remote trigger!');
    print('[AttribioExample]: Remote trigger label: ${remoteTrigger.label}');
    print('[AttribioExample]: Remote trigger payload JSON: ${remoteTrigger.payloadJson}');
  }

  /// handle SKAN updates
  void _handleSkanUpdate(Map<String, String> skanData) {
    print('[AttribioExample]: Received SKAN update information!');
    
    final skanFields = {
      'conversion_value': 'Conversion value',
      'coarse_value': 'Coarse value',
      'lock_window': 'Lock window',
      'error': 'Error',
    };

    skanFields.forEach((key, description) {
      if (skanData[key] != null) {
        print('[AttribioExample]: $description: ${skanData[key]}');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Attribio Example',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: _attribioNavy,
        elevation: 0,
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_attribioNavy, _attribioNavyLight],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // app header section
                _buildHeaderSection(),
                const SizedBox(height: 32),
                
                // loading indicator or action buttons
                if (_isLoading)
                  _buildLoadingSection()
                else
                  _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// build the header section with app icon and description
  Widget _buildHeaderSection() {
    return Column(
      children: [
        // app icon
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.analytics_outlined,
            size: 40,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        
        // app title and description
        const Text(
          'Attribio SDK Demo',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Explore the full functionality of the Attribio SDK\nwith this example application',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withOpacity(0.8),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  /// build loading section
  Widget _buildLoadingSection() {
    return Column(
      children: [
        const CircularProgressIndicator(
          color: Colors.white,
        ),
        const SizedBox(height: 16),
        Text(
          'Initializing Attribio SDK...',
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  /// build all action buttons in organized sections
  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // event tracking section
        _buildSectionHeader('Event Tracking'),
        const SizedBox(height: 16),
        _buildActionButton('Track Custom Event', Icons.touch_app, _trackSimpleEvent),
        
        const SizedBox(height: 32),
        
        // device information section
        _buildSectionHeader('Device Information'),
        const SizedBox(height: 16),
        _buildActionButton('Get Google AdId', Icons.android, _getGoogleAdId),
        const SizedBox(height: 12),
        _buildActionButton('Get Attribio Identifier', Icons.alternate_email, _getAttribioIdentifier),
        const SizedBox(height: 12),
        _buildActionButton('Get IDFA', Icons.phone_iphone, _getIdfa),
        const SizedBox(height: 12),
        _buildActionButton('Get Attribution', Icons.analytics, _getAttribution),
        
        const SizedBox(height: 32),
        
        // SDK control section
        _buildSectionHeader('SDK Control'),
        const SizedBox(height: 16),
        _buildActionButton(_toggleButtonText, Icons.power_settings_new, _toggleSdkState),
        const SizedBox(height: 12),
        _buildActionButton('Is Enabled?', Icons.help_outline, _checkIfSdkEnabled),
      ],
    );
  }

  /// build section header
  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    );
  }

  /// build enhanced action button with icon
  Widget _buildActionButton(String text, IconData icon, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: _attribioNavy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          elevation: 8,
          shadowColor: Colors.black.withOpacity(0.3),
        ),
      ),
    );
  }

  /// update toggle button text based on SDK state
  void _updateToggleButtonText() {
    try {
      Attribio.isEnabled().then((isEnabled) {
        if (mounted) {
          setState(() {
            _toggleButtonText = isEnabled ? 'Disable SDK' : 'Enable SDK';
          });
        }
      });
    } on PlatformException {
      // keep default text if method not found
    }
  }

  /// toggle SDK enabled/disabled state
  void _toggleSdkState() {
    try {
      Attribio.isEnabled().then((isEnabled) {
        if (isEnabled) {
          Attribio.disable();
          print('[AttribioExample]: SDK disabled');
          _showDialog('SDK State', 'Attribio SDK has been disabled');
        } else {
          Attribio.enable();
          print('[AttribioExample]: SDK enabled');
          _showDialog('SDK State', 'Attribio SDK has been enabled');
        }
        // update button text after toggle
        _updateToggleButtonText();
      });
    } on PlatformException {
      _showDialog('Toggle SDK', 'No such method found in plugin: isEnabled');
    }
  }

  /// check if SDK is currently enabled
  void _checkIfSdkEnabled() {
    try {
      Attribio.isEnabled().then((isEnabled) {
        _showDialog('SDK Enabled?', 'Attribio is enabled = $isEnabled');
      });
    } on PlatformException {
      _showDialog('SDK Enabled?', 'No such method found in plugin: isEnabled');
    }
  }

  /// track a simple event without additional parameters
  void _trackSimpleEvent() {
    Attribio.trackCustomEvent(_eventTokenSimple);
    print('[AttribioExample]: Simple event tracked');
  }

  /// get Google Advertising ID
  void _getGoogleAdId() {
    Attribio.getGoogleAdId().then((googleAdId) {
      _showDialog('Google Advertising ID', 'Received Google Advertising Id:\n$googleAdId');
    });
  }

  /// get Attribio identifier
  void _getAttribioIdentifier() {
    Attribio.getAdid().then((adid) {
      _showDialog('Attribio Identifier', 'Received Attribio identifier:\n$adid');
    });
  }

  /// get IDFA (iOS)
  void _getIdfa() {
    Attribio.getIdfa().then((idfa) {
      _showDialog('IDFA', 'Received IDFA:\n$idfa');
    });
  }

  /// get current attribution information
  void _getAttribution() {
    Attribio.getAttribution().then((attribution) {
      final attributionFields = {
        'Tracker token': attribution.trackerToken,
        'Tracker name': attribution.trackerName,
        'Campaign': attribution.campaign,
        'Network': attribution.network,
        'Creative': attribution.creative,
        'Adgroup': attribution.adgroup,
        'Click label': attribution.clickLabel,
        'Cost type': attribution.costType,
        'Cost amount': attribution.costAmount?.toString(),
        'Cost currency': attribution.costCurrency,
        'FB install referrer': attribution.fbInstallReferrer,
      };

      String attributionInfo = 'Attribution data:\n\n';
      attributionFields.forEach((key, value) {
        if (value != null) {
          attributionInfo += '$key: $value\n';
        }
      });

      if (attribution.jsonResponse != null) {
        attributionInfo += '\nJSON response: ${attribution.jsonResponse}';
      }
        
      _showDialog('Attribution', attributionInfo);
    });
  }

  /// show information dialog with enhanced styling
  void _showDialog(String title, String message) {
    print('[AttribioExample]: $title - $message');
    
    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: _attribioNavy,
            ),
          ),
          content: SingleChildScrollView(
            child: Text(
              message,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: _attribioNavy,
              ),
              child: const Text(
                'OK',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        );
      },
    );
  }
}
