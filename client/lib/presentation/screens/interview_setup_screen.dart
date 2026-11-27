import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/responsive_helper.dart';
import '../state/interview_provider.dart';
import '../../data/services/file_picker_service.dart';

/// Interview Setup Screen - Enhanced with animations and modern design
class InterviewSetupScreen extends StatefulWidget {
  const InterviewSetupScreen({super.key});

  @override
  State<InterviewSetupScreen> createState() => _InterviewSetupScreenState();
}

class _InterviewSetupScreenState extends State<InterviewSetupScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final horizontalPadding = ResponsiveHelper.getHorizontalPadding(context);
    
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: CenteredContent(
              maxWidth: isDesktop ? 800 : (isTablet ? 700 : double.infinity),
              child: CustomScrollView(
                slivers: [
                  // Animated Header with SliverAppBar
                  SliverAppBar(
                    expandedHeight: isDesktop ? 220 : 260,
                    pinned: true,
                    backgroundColor: AppColors.background,
                    elevation: 0,
                    leading: Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Back',
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: _buildHeader(isDesktop),
                      collapseMode: CollapseMode.parallax,
                    ),
                  ),
                  // Form Content
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 20,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _SetupForm(isDesktop: isDesktop),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDesktop) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 40 : 24,
        vertical: isDesktop ? 32 : 24,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withAlpha(30),
            AppColors.accent.withAlpha(20),
            AppColors.background,
          ],
        ),
      ),
      child: isDesktop
          ? Row(
              children: [
                // Logo/Icon
                _buildAnimatedLogo(),
                const SizedBox(width: 24),
                // Text content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAnimatedTitle(),
                      const SizedBox(height: 8),
                      _buildAnimatedTagline(),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAnimatedLogo(),
                const SizedBox(height: 20),
                _buildAnimatedTitle(),
                const SizedBox(height: 8),
                _buildAnimatedTagline(),
              ],
            ),
    );
  }

  Widget _buildAnimatedLogo() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(60),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.psychology_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnimatedTitle() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(20 * (1 - value), 0),
            child: child,
          ),
        );
      },
      child: Text(
        AppStrings.appName,
        style: AppTextStyles.displayLarge.copyWith(
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildAnimatedTagline() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: child,
        );
      },
      child: Text(
        AppStrings.appTagline,
        style: AppTextStyles.bodyLarge.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _SetupForm extends StatelessWidget {
  final bool isDesktop;
  
  const _SetupForm({this.isDesktop = false});
  
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InterviewProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Job Role Section
        _buildAnimatedSection(
          delay: 100,
          child: _FormSection(
            icon: Icons.work_outline_rounded,
            title: AppStrings.jobRoleLabel,
            subtitle: 'What position are you preparing for?',
            isRequired: true,
            child: _AnimatedTextField(
              hintText: AppStrings.jobRoleHint,
              onChanged: provider.setJobRole,
              prefixIcon: Icons.badge_outlined,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Company Presets Section (Optional)
        _buildAnimatedSection(
          delay: 125,
          child: _FormSection(
            icon: Icons.business_rounded,
            title: 'Target Company',
            subtitle: 'Prepare for a specific company (optional)',
            child: _CompanySelector(
              selected: provider.targetCompany,
              onChanged: provider.setTargetCompany,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Skills Section - Now with text input
        _buildAnimatedSection(
          delay: 150,
          child: _FormSection(
            icon: Icons.code_rounded,
            title: AppStrings.skillsLabel,
            subtitle: 'Enter your skills separated by commas',
            child: _AnimatedTextField(
              hintText: InterviewProvider.skillsHint,
              onChanged: provider.setSkillsText,
              prefixIcon: Icons.psychology_alt_outlined,
              maxLines: 2,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Experience Section
        _buildAnimatedSection(
          delay: 200,
          child: _FormSection(
            icon: Icons.timeline_rounded,
            title: AppStrings.experienceLabel,
            subtitle: 'Your years of professional experience',
            child: _ExperienceSelector(
              value: provider.experienceYears,
              onChanged: provider.setExperienceYears,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Difficulty Section
        _buildAnimatedSection(
          delay: 250,
          child: _FormSection(
            icon: Icons.tune_rounded,
            title: AppStrings.difficultyLabel,
            subtitle: 'Select interview complexity level',
            child: _DifficultySelector(
              selected: provider.difficulty,
              onChanged: provider.setDifficulty,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Interview Mode Section
        _buildAnimatedSection(
          delay: 300,
          child: _FormSection(
            icon: Icons.category_rounded,
            title: AppStrings.interviewModeLabel,
            subtitle: 'Type of interview you want to practice',
            child: _ModeSelector(
              selected: provider.interviewMode,
              onChanged: provider.setInterviewMode,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // File Upload Section (Optional)
        _buildAnimatedSection(
          delay: 325,
          child: _FileUploadSection(),
        ),
        const SizedBox(height: 32),

        // Start Button
        _buildAnimatedSection(
          delay: 350,
          child: _StartButton(
            isEnabled: provider.isFormValid,
            onPressed: provider.startInterview,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildAnimatedSection({required int delay, required Widget child}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 500 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
    );
  }
}

/// Form section container with header
class _FormSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  final bool isRequired;

  const _FormSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isRequired ? AppColors.primary.withAlpha(80) : AppColors.border,
          width: isRequired ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isRequired 
                      ? AppColors.primary.withAlpha(20) 
                      : AppColors.primary.withAlpha(15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isRequired) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.error.withAlpha(20),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Required',
                              style: TextStyle(
                                color: AppColors.error,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isRequired)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Optional',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Animated text field
class _AnimatedTextField extends StatefulWidget {
  final String hintText;
  final ValueChanged<String> onChanged;
  final IconData prefixIcon;
  final int maxLines;

  const _AnimatedTextField({
    required this.hintText,
    required this.onChanged,
    required this.prefixIcon,
    this.maxLines = 1,
  });

  @override
  State<_AnimatedTextField> createState() => _AnimatedTextFieldState();
}

class _AnimatedTextFieldState extends State<_AnimatedTextField> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: _isFocused ? AppColors.primary.withAlpha(8) : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isFocused ? AppColors.primary : AppColors.border,
          width: _isFocused ? 2 : 1,
        ),
        boxShadow: _isFocused
            ? [
                BoxShadow(
                  color: AppColors.primary.withAlpha(20),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: Focus(
        onFocusChange: (focused) => setState(() => _isFocused = focused),
        child: TextField(
          onChanged: widget.onChanged,
          maxLines: widget.maxLines,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 16,
            ),
            prefixIcon: Icon(
              widget.prefixIcon,
              color: _isFocused ? AppColors.primary : AppColors.textSecondary,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ),
    );
  }
}

/// Experience selector with slider
class _ExperienceSelector extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _ExperienceSelector({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isFresher = value == 0;
    final label = InterviewProvider.getExperienceLabel(value);
    
    return Column(
      children: [
        // Experience badge
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.8, end: 1.0),
          duration: const Duration(milliseconds: 300),
          builder: (context, scale, child) {
            return Transform.scale(scale: scale, child: child);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(
              gradient: isFresher
                  ? const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)])
                  : LinearGradient(colors: [AppColors.primary, AppColors.accent]),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: (isFresher ? const Color(0xFF10B981) : AppColors.primary).withAlpha(50),
                  blurRadius: 15,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isFresher) ...[
                  const Icon(Icons.school_rounded, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        // Slider track with custom styling
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: isFresher ? const Color(0xFF10B981) : AppColors.primary,
            inactiveTrackColor: AppColors.surfaceVariant,
            thumbColor: isFresher ? const Color(0xFF10B981) : AppColors.primary,
            overlayColor: (isFresher ? const Color(0xFF10B981) : AppColors.primary).withAlpha(30),
            trackHeight: 8,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
          ),
          child: Slider(
            value: value.toDouble(),
            min: InterviewProvider.minExperience.toDouble(),
            max: InterviewProvider.maxExperience.toDouble(),
            divisions: InterviewProvider.maxExperience,
            onChanged: (v) => onChanged(v.toInt()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Fresher',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '25 yrs',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Difficulty selector with animated chips
class _DifficultySelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _DifficultySelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final options = [
      ('easy', AppStrings.easy, Icons.sentiment_satisfied_rounded, const Color(0xFF10B981)),
      ('medium', AppStrings.medium, Icons.sentiment_neutral_rounded, const Color(0xFFF59E0B)),
      ('hard', AppStrings.hard, Icons.local_fire_department_rounded, const Color(0xFFEF4444)),
    ];

    return Row(
      children: options.map((option) {
        final isSelected = option.$1 == selected;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: option.$1 != 'hard' ? 10 : 0),
            child: _AnimatedOptionCard(
              label: option.$2,
              icon: option.$3,
              color: option.$4,
              isSelected: isSelected,
              onTap: () => onChanged(option.$1),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Mode selector with animated chips
class _ModeSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _ModeSelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final options = [
      ('technical', AppStrings.technical, Icons.code_rounded),
      ('hr', AppStrings.hr, Icons.people_rounded),
      ('behavioral', AppStrings.behavioral, Icons.psychology_rounded),
      ('scenario', AppStrings.scenario, Icons.lightbulb_rounded),
      ('mba', AppStrings.mba, Icons.school_rounded),
      ('fresher', AppStrings.fresher, Icons.work_outline_rounded),
      ('corporate_comm', AppStrings.corporate_comm, Icons.business_center_rounded),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final isSelected = option.$1 == selected;
        return _AnimatedChip(
          label: option.$2,
          icon: option.$3,
          isSelected: isSelected,
          onTap: () => onChanged(option.$1),
        );
      }).toList(),
    );
  }
}

/// Company Selector for target company presets
class _CompanySelector extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onChanged;

  const _CompanySelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // FAANG+ companies with their brand colors
    final companies = [
      ('Google', '🔍', const Color(0xFF4285F4)),
      ('Amazon', '📦', const Color(0xFFFF9900)),
      ('Meta', '🌐', const Color(0xFF0164E1)),
      ('Apple', '🍎', const Color(0xFF555555)),
      ('Microsoft', '🪟', const Color(0xFF05A6F0)),
      ('Netflix', '🎬', const Color(0xFFE50914)),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: companies.map((company) {
        final isSelected = company.$1 == selected;
        return GestureDetector(
          onTap: () {
            // Toggle: if already selected, deselect
            if (isSelected) {
              onChanged(null);
            } else {
              onChanged(company.$1);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? company.$3.withAlpha(30) : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? company.$3 : AppColors.border,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: company.$3.withAlpha(30),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(company.$2, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  company.$1,
                  style: TextStyle(
                    color: isSelected ? company.$3 : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Animated option card for difficulty
class _AnimatedOptionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnimatedOptionCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? color.withAlpha(20) : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withAlpha(30),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            AnimatedScale(
              scale: isSelected ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                icon,
                color: isSelected ? color : AppColors.textSecondary,
                size: 28,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? color : AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated chip for mode selection
class _AnimatedChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnimatedChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withAlpha(15) : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated start button
class _StartButton extends StatelessWidget {
  final bool isEnabled;
  final VoidCallback onPressed;

  const _StartButton({
    required this.isEnabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: isEnabled ? 1.0 : 0.6,
      duration: const Duration(milliseconds: 200),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          gradient: isEnabled
              ? LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                )
              : null,
          color: isEnabled ? null : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isEnabled
              ? [
                  BoxShadow(
                    color: AppColors.primary.withAlpha(100),
                    blurRadius: 25,
                    offset: const Offset(0, 10),
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isEnabled ? onPressed : null,
            borderRadius: BorderRadius.circular(16),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.rocket_launch_rounded,
                    color: isEnabled ? Colors.white : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    AppStrings.startInterview,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isEnabled ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// File Upload Section for Resume and JD (Optional)
class _FileUploadSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InterviewProvider>();
    
    return _FormSection(
      icon: Icons.upload_file_rounded,
      title: 'Advanced Options',
      subtitle: 'Upload resume or job description for tailored questions (optional)',
      child: Column(
        children: [
          // Resume Upload
          _FileUploadButton(
            label: 'Upload Resume',
            icon: Icons.person_outline_rounded,
            fileName: provider.resumeFileName,
            onTap: () async {
              final FilePickerService filePickerService = FilePickerService();
              final file = await filePickerService.pickPDF();
              if (file != null) {
                final bytes = filePickerService.getFileBytes(file);
                if (bytes != null) {
                  provider.setResumeFile(bytes, file.name);
                }
              }
            },
            onClear: () => provider.clearResumeFile(),
          ),
          const SizedBox(height: 12),
          // Job Description Upload
          _FileUploadButton(
            label: 'Upload Job Description',
            icon: Icons.description_outlined,
            fileName: provider.jobDescriptionFileName,
            onTap: () async {
              final FilePickerService filePickerService = FilePickerService();
              final file = await filePickerService.pickPDF();
              if (file != null) {
                final bytes = filePickerService.getFileBytes(file);
                if (bytes != null) {
                  provider.setJobDescriptionFile(bytes, file.name);
                }
              }
            },
            onClear: () => provider.clearJobDescriptionFile(),
          ),
         if (provider.resumeFileName != null || provider.jobDescriptionFileName != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withAlpha(30)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Questions will be tailored based on your uploads',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// File Upload Button Widget
class _FileUploadButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? fileName;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _FileUploadButton({
    required this.label,
    required this.icon,
    required this.fileName,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = fileName != null;

    return GestureDetector(
      onTap: hasFile ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: hasFile ? AppColors.primary.withAlpha(10) : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasFile ? AppColors.primary : AppColors.border,
            width: hasFile ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: hasFile 
                    ? AppColors.primary.withAlpha(20) 
                    : AppColors.primary.withAlpha(10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                hasFile ? Icons.check_circle_outline : icon,
                color: hasFile ? AppColors.primary : AppColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasFile ? fileName! : label,
                    style: TextStyle(
                      fontWeight: hasFile ? FontWeight.w600 : FontWeight.w500,
                      color: hasFile ? AppColors.primary : AppColors.textPrimary,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!hasFile)
                    Text(
                      'PDF only (max 5MB)',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (hasFile)
              IconButton(
                icon: Icon(Icons.close, color: AppColors.error, size: 20),
                onPressed: onClear,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              )
            else
              Icon(Icons.cloud_upload_outlined, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Centered content wrapper
class CenteredContent extends StatelessWidget {
  final double maxWidth;
  final Widget child;

  const CenteredContent({
    super.key,
    required this.maxWidth,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
