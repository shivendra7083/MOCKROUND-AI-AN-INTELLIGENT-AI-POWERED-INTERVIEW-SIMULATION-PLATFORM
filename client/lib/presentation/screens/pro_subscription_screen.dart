import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/subscription_service.dart';

/// Pro Subscription Screen
/// 
/// This screen offers two approaches:
/// 1. RevenueCat Paywall (recommended) - Uses the paywall configured in your dashboard
/// 2. Custom UI with manual purchase - For custom branding
/// 
/// Set useRevenueCatPaywall=true once you've configured products in RevenueCat dashboard.
class ProSubscriptionScreen extends StatefulWidget {
  /// If true, use RevenueCat's built-in paywall UI
  /// If false, show custom subscription UI (default until RevenueCat is configured)
  final bool useRevenueCatPaywall;
  
  const ProSubscriptionScreen({
    super.key, 
    this.useRevenueCatPaywall = false, // Changed to false - use custom UI until RevenueCat configured
  });

  @override
  State<ProSubscriptionScreen> createState() => _ProSubscriptionScreenState();
}

class _ProSubscriptionScreenState extends State<ProSubscriptionScreen> {
  bool _isLoading = false;
  String? _selectedPackage = 'monthly';

  @override
  void initState() {
    super.initState();
    
    // If using RevenueCat Paywall, present it immediately
    if (widget.useRevenueCatPaywall) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _presentRevenueCatPaywall();
      });
    }
  }

  /// Present the RevenueCat Paywall and handle result
  Future<void> _presentRevenueCatPaywall() async {
    final result = await SubscriptionService().presentPaywall();
    
    if (!mounted) return;
    
    switch (result) {
      case PurchaseResult.purchased:
        _showSuccessMessage('Welcome to Pro! You now have unlimited access.');
        Navigator.of(context).pop();
        break;
      case PurchaseResult.restored:
        _showSuccessMessage('Your Pro subscription has been restored!');
        Navigator.of(context).pop();
        break;
      case PurchaseResult.cancelled:
        // User dismissed the paywall, pop back
        Navigator.of(context).pop();
        break;
      case PurchaseResult.error:
        _showErrorMessage('Something went wrong. Please try again.');
        Navigator.of(context).pop();
        break;
      case PurchaseResult.alreadyPro:
        _showSuccessMessage('You already have Pro access!');
        Navigator.of(context).pop();
        break;
    }
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _handlePurchase() async {
    setState(() => _isLoading = true);
    
    PurchaseResult result;
    
    switch (_selectedPackage) {
      case 'yearly':
        result = await SubscriptionService().purchaseYearly();
        break;
      case 'lifetime':
        result = await SubscriptionService().purchaseLifetime();
        break;
      default:
        result = await SubscriptionService().purchaseMonthly();
    }

    if (mounted) {
      setState(() => _isLoading = false);
      
      if (result == PurchaseResult.purchased) {
        _showSuccessMessage('Welcome to Pro! You now have unlimited access.');
        Navigator.of(context).pop();
      } else if (result == PurchaseResult.cancelled) {
        // User cancelled, do nothing
      } else {
        _showErrorMessage('Purchase failed. Please try again.');
      }
    }
  }

  Future<void> _handleRestore() async {
    setState(() => _isLoading = true);
    
    final result = await SubscriptionService().restorePurchases();
    
    if (mounted) {
      setState(() => _isLoading = false);
      
      if (result == PurchaseResult.restored) {
        _showSuccessMessage('Your Pro subscription has been restored!');
        Navigator.of(context).pop();
      } else {
        _showErrorMessage('No previous purchases found.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // If using RevenueCat Paywall, show loading while it presents
    if (widget.useRevenueCatPaywall) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                'Loading Pro options...',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }
    
    // Custom subscription UI
    return _buildCustomPaywall();
  }

  Widget _buildCustomPaywall() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Gradient Ornaments
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withAlpha(40),
                    blurRadius: 100,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withAlpha(30),
                    blurRadius: 80,
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Close Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white70),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      TextButton(
                        onPressed: _isLoading ? null : _handleRestore,
                        child: Text(
                          'Restore',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        // Hero Icon
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.primary.withAlpha(100), width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withAlpha(60),
                                blurRadius: 30,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.workspace_premium_rounded,
                            size: 64,
                            color: AppColors.primary,
                          ),
                        ).animate()
                        .scale(duration: 600.ms, curve: Curves.easeOutBack)
                        .shimmer(delay: 1000.ms, duration: 1500.ms),

                        const SizedBox(height: 32),

                        // Title
                        Text(
                          'Unlock MockRound Pro',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0),

                        const SizedBox(height: 12),

                        Text(
                          'Supercharge your interview prep with AI-powered personalized insights.',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ).animate().fadeIn(delay: 300.ms),

                        const SizedBox(height: 40),

                        // Features List
                        _buildFeatureItem(
                          icon: Icons.history_edu_rounded, 
                          title: 'Unlimited Interview History',
                          delay: 400.ms,
                        ),
                        _buildFeatureItem(
                          icon: Icons.analytics_rounded, 
                          title: 'Detailed AI Performance Analytics',
                          delay: 500.ms,
                        ),
                        _buildFeatureItem(
                          icon: Icons.mic_rounded, 
                          title: 'Advanced Voice Analysis',
                          delay: 600.ms,
                        ),
                        _buildFeatureItem(
                          icon: Icons.cloud_upload_rounded, 
                          title: 'Resume & JD Tailored Questions',
                          delay: 700.ms,
                        ),

                        const SizedBox(height: 40),

                        // Pricing Options
                        _buildPricingOptions(),

                        const SizedBox(height: 24),

                        // Purchase Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handlePurchase,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading 
                                ? const SizedBox(
                                    height: 20, width: 20, 
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)
                                  )
                                : const Text(
                                    'Continue',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ).animate().scale(delay: 900.ms, curve: Curves.easeOutCubic),

                        const SizedBox(height: 16),

                        // Legal text
                        Text(
                          'Cancel anytime. Payment will be charged to your app store account.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingOptions() {
    return Column(
      children: [
        _buildPricingCard(
          id: 'yearly',
          title: 'Yearly',
          price: '₹999',
          period: '/year',
          savings: 'Save 58%',
          isPopular: true,
          delay: 700.ms,
        ),
        const SizedBox(height: 12),
        _buildPricingCard(
          id: 'monthly',
          title: 'Monthly',
          price: '₹199',
          period: '/month',
          delay: 800.ms,
        ),
        const SizedBox(height: 12),
        _buildPricingCard(
          id: 'lifetime',
          title: 'Lifetime',
          price: '₹2,499',
          period: 'one-time',
          savings: 'Best Value',
          delay: 850.ms,
        ),
      ],
    );
  }

  Widget _buildPricingCard({
    required String id,
    required String title,
    required String price,
    required String period,
    String? savings,
    bool isPopular = false,
    required Duration delay,
  }) {
    final isSelected = _selectedPackage == id;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedPackage = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withAlpha(15) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Radio indicator
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            // Title + badge
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      if (isPopular || savings != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isPopular ? AppColors.primary : const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            savings ?? 'Popular',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Price
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  period,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate(delay: delay).fadeIn().slideX(begin: 0.1, end: 0);
  }

  Widget _buildFeatureItem({required IconData icon, required String title, required Duration delay}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Icon(Icons.check_rounded, color: AppColors.success, size: 20),
        ],
      ),
    ).animate(delay: delay).fadeIn().slideX(begin: 0.1, end: 0);
  }
}

/// Convenience method to show the paywall
/// 
/// Use this from anywhere in your app to show the Pro upgrade screen
Future<void> showProPaywall(BuildContext context, {bool useRevenueCatPaywall = true}) async {
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => ProSubscriptionScreen(useRevenueCatPaywall: useRevenueCatPaywall),
    ),
  );
}
