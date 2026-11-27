import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Entitlement identifier for Pro access
const String kEntitlementPro = 'MockRound AI Pro';

/// Product identifiers
const String kProductMonthly = 'monthly';
const String kProductYearly = 'yearly';
const String kProductLifetime = 'lifetime';

/// Purchase result enum for handling different outcomes
enum PurchaseResult {
  purchased,
  cancelled,
  error,
  restored,
  alreadyPro,
}

/// Subscription Service - Modern RevenueCat Integration
/// 
/// Features:
/// - RevenueCat Paywalls (remote configuration)
/// - Customer Center integration
/// - Multi-product support (monthly, yearly, lifetime)
/// - Customer info listening
/// - Proper error handling
class SubscriptionService {
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;
  SubscriptionService._internal();

  bool _isInitialized = false;
  bool _isPro = false;
  CustomerInfo? _customerInfo;
  Offerings? _offerings;
  
  // Stream controller for subscription state changes
  final _subscriptionStateController = StreamController<bool>.broadcast();
  
  // Getters
  bool get isPro => _isPro;
  bool get isInitialized => _isInitialized;
  CustomerInfo? get customerInfo => _customerInfo;
  Offerings? get offerings => _offerings;
  Stream<bool> get subscriptionStateStream => _subscriptionStateController.stream;

  /// Initialize RevenueCat SDK
  /// 
  /// Call this early in your app lifecycle (e.g., in main() after WidgetsFlutterBinding)
  Future<void> init() async {
    if (_isInitialized) return;

    String? apiKey;
    
    // Platform-specific API key selection
    if (kIsWeb) {
      // Web is in beta, use the same key for now
      apiKey = dotenv.env['REVENUECAT_ANDROID_KEY'];
    } else if (Platform.isAndroid) {
      apiKey = dotenv.env['REVENUECAT_ANDROID_KEY'];
    } else if (Platform.isIOS) {
      apiKey = dotenv.env['REVENUECAT_IOS_KEY'];
    }

    if (apiKey == null || apiKey.isEmpty) {
      log('[SubscriptionService] Warning: RevenueCat API Key not found. Subscription features disabled.');
      return;
    }

    try {
      // Enable debug logs in development
      if (kDebugMode) {
        await Purchases.setLogLevel(LogLevel.debug);
      }

      // Configure RevenueCat
      PurchasesConfiguration configuration = PurchasesConfiguration(apiKey);
      await Purchases.configure(configuration);

      // Listen to customer info updates
      Purchases.addCustomerInfoUpdateListener((customerInfo) {
        _updateCustomerInfo(customerInfo);
      });

      // Fetch initial customer info and offerings
      await Future.wait([
        _refreshCustomerInfo(),
        _refreshOfferings(),
      ]);

      _isInitialized = true;
      log('[SubscriptionService] RevenueCat initialized successfully');
    } catch (e) {
      log('[SubscriptionService] Error initializing RevenueCat: $e');
    }
  }

  /// Update customer info and pro status
  void _updateCustomerInfo(CustomerInfo customerInfo) {
    _customerInfo = customerInfo;
    final newProStatus = customerInfo.entitlements.all[kEntitlementPro]?.isActive ?? false;
    
    if (newProStatus != _isPro) {
      _isPro = newProStatus;
      _subscriptionStateController.add(_isPro);
      log('[SubscriptionService] Pro status changed: $_isPro');
    }
  }

  /// Refresh customer info from RevenueCat
  Future<bool> _refreshCustomerInfo() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      _updateCustomerInfo(customerInfo);
      return _isPro;
    } catch (e) {
      log('[SubscriptionService] Error refreshing customer info: $e');
      return false;
    }
  }

  /// Refresh offerings from RevenueCat
  Future<void> _refreshOfferings() async {
    try {
      _offerings = await Purchases.getOfferings();
      log('[SubscriptionService] Offerings loaded: ${_offerings?.current?.identifier ?? "none"}');
    } catch (e) {
      log('[SubscriptionService] Error fetching offerings: $e');
    }
  }

  /// Check if user has active Pro entitlement
  Future<bool> checkSubscriptionStatus() async {
    if (!_isInitialized) await init();
    return _refreshCustomerInfo();
  }

  // ============================================
  // PAYWALLS - Modern RevenueCat UI
  // ============================================

  /// Present the RevenueCat Paywall
  /// 
  /// This uses the paywall configured in your RevenueCat dashboard.
  /// Make sure you've created a paywall for your default offering.
  Future<PurchaseResult> presentPaywall() async {
    if (!_isInitialized) await init();
    
    try {
      final paywallResult = await RevenueCatUI.presentPaywall();
      log('[SubscriptionService] Paywall result: $paywallResult');
      
      switch (paywallResult) {
        case PaywallResult.purchased:
          await _refreshCustomerInfo();
          return PurchaseResult.purchased;
        case PaywallResult.restored:
          await _refreshCustomerInfo();
          return PurchaseResult.restored;
        case PaywallResult.cancelled:
          return PurchaseResult.cancelled;
        case PaywallResult.error:
          return PurchaseResult.error;
        case PaywallResult.notPresented:
          return PurchaseResult.cancelled;
      }
    } catch (e) {
      log('[SubscriptionService] Error presenting paywall: $e');
      return PurchaseResult.error;
    }
  }

  /// Present paywall only if user doesn't have Pro
  /// 
  /// Use this to gate premium features - it will only show the paywall
  /// if the user doesn't already have the entitlement.
  Future<PurchaseResult> presentPaywallIfNeeded() async {
    if (!_isInitialized) await init();
    
    // Check if already Pro
    if (_isPro) {
      log('[SubscriptionService] User already has Pro, skipping paywall');
      return PurchaseResult.alreadyPro;
    }
    
    try {
      final paywallResult = await RevenueCatUI.presentPaywallIfNeeded(kEntitlementPro);
      log('[SubscriptionService] Paywall result: $paywallResult');
      
      switch (paywallResult) {
        case PaywallResult.purchased:
          await _refreshCustomerInfo();
          return PurchaseResult.purchased;
        case PaywallResult.restored:
          await _refreshCustomerInfo();
          return PurchaseResult.restored;
        case PaywallResult.cancelled:
          return PurchaseResult.cancelled;
        case PaywallResult.error:
          return PurchaseResult.error;
        case PaywallResult.notPresented:
          // User already has entitlement
          return PurchaseResult.alreadyPro;
      }
    } catch (e) {
      log('[SubscriptionService] Error presenting paywall: $e');
      return PurchaseResult.error;
    }
  }

  // ============================================
  // CUSTOMER CENTER
  // ============================================

  /// Present Customer Center for subscription management
  /// 
  /// This allows users to:
  /// - View their subscription details
  /// - Cancel subscriptions
  /// - Request refunds (iOS)
  /// - Change plans
  /// - Restore purchases
  Future<void> presentCustomerCenter() async {
    if (!_isInitialized) await init();
    
    try {
      await RevenueCatUI.presentCustomerCenter();
      // Refresh customer info after any changes
      await _refreshCustomerInfo();
    } catch (e) {
      log('[SubscriptionService] Error presenting customer center: $e');
      rethrow;
    }
  }

  // ============================================
  // MANUAL PURCHASE METHODS
  // ============================================

  /// Get available packages for the current offering
  List<Package> getAvailablePackages() {
    if (_offerings?.current == null) return [];
    
    final current = _offerings!.current!;
    return [
      if (current.monthly != null) current.monthly!,
      if (current.annual != null) current.annual!,
      if (current.lifetime != null) current.lifetime!,
    ];
  }

  /// Purchase a specific package
  Future<PurchaseResult> purchasePackage(Package package) async {
    if (!_isInitialized) await init();
    
    try {
      // ignore: deprecated_member_use
      final result = await Purchases.purchasePackage(package);
      _updateCustomerInfo(result.customerInfo);
      
      if (_isPro) {
        return PurchaseResult.purchased;
      }
      return PurchaseResult.error;
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      
      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        log('[SubscriptionService] Purchase cancelled by user');
        return PurchaseResult.cancelled;
      }
      
      log('[SubscriptionService] Purchase error: $e');
      return PurchaseResult.error;
    } catch (e) {
      log('[SubscriptionService] Unexpected purchase error: $e');
      return PurchaseResult.error;
    }
  }

  /// Purchase monthly subscription
  Future<PurchaseResult> purchaseMonthly() async {
    final monthly = _offerings?.current?.monthly;
    if (monthly == null) {
      log('[SubscriptionService] Monthly package not available');
      return PurchaseResult.error;
    }
    return purchasePackage(monthly);
  }

  /// Purchase yearly subscription
  Future<PurchaseResult> purchaseYearly() async {
    final yearly = _offerings?.current?.annual;
    if (yearly == null) {
      log('[SubscriptionService] Yearly package not available');
      return PurchaseResult.error;
    }
    return purchasePackage(yearly);
  }

  /// Purchase lifetime access
  Future<PurchaseResult> purchaseLifetime() async {
    final lifetime = _offerings?.current?.lifetime;
    if (lifetime == null) {
      log('[SubscriptionService] Lifetime package not available');
      return PurchaseResult.error;
    }
    return purchasePackage(lifetime);
  }

  /// Restore previous purchases
  Future<PurchaseResult> restorePurchases() async {
    if (!_isInitialized) await init();
    
    try {
      final customerInfo = await Purchases.restorePurchases();
      _updateCustomerInfo(customerInfo);
      
      if (_isPro) {
        return PurchaseResult.restored;
      }
      
      // No active entitlements found
      return PurchaseResult.error;
    } catch (e) {
      log('[SubscriptionService] Error restoring purchases: $e');
      return PurchaseResult.error;
    }
  }

  // ============================================
  // CUSTOMER INFO HELPERS
  // ============================================

  /// Get the active subscription's expiration date
  DateTime? getExpirationDate() {
    if (_customerInfo == null) return null;
    
    final entitlement = _customerInfo!.entitlements.all[kEntitlementPro];
    if (entitlement == null || !entitlement.isActive) return null;
    
    final expirationStr = entitlement.expirationDate;
    if (expirationStr == null) return null; // Lifetime purchase
    
    return DateTime.tryParse(expirationStr);
  }

  /// Check if the user is on a trial
  bool isOnTrial() {
    final entitlement = _customerInfo?.entitlements.all[kEntitlementPro];
    if (entitlement == null) return false;
    
    // RevenueCat handles trial detection automatically
    // For billing issues, check periodType
    return entitlement.periodType == PeriodType.trial;
  }

  /// Get the user's RevenueCat user ID
  String? getUserId() {
    return _customerInfo?.originalAppUserId;
  }

  /// Identify a logged-in user
  /// 
  /// Call this after user logs in with their auth ID
  Future<void> identifyUser(String userId, {String? email, String? name}) async {
    if (!_isInitialized) await init();
    
    try {
      final customerInfo = await Purchases.logIn(userId);
      _updateCustomerInfo(customerInfo.customerInfo);
      
      if (email != null) {
        await Purchases.setEmail(email);
        
        // If no name provided, use the part before @ as a display name
        if (name == null && email.contains('@')) {
           final derivedName = email.split('@').first;
           await Purchases.setDisplayName(derivedName);
        }
      }
      
      if (name != null) {
        await Purchases.setDisplayName(name);
      }
      
      log('[SubscriptionService] User identified: $userId');
    } catch (e) {
      log('[SubscriptionService] Error identifying user: $e');
    }
  }

  /// Log out the current user
  Future<void> logOut() async {
    try {
      await Purchases.logOut();
      _isPro = false;
      _customerInfo = null;
      _subscriptionStateController.add(false);
      log('[SubscriptionService] User logged out');
    } catch (e) {
      log('[SubscriptionService] Error logging out: $e');
    }
  }

  /// Dispose resources
  void dispose() {
    _subscriptionStateController.close();
  }
}
