import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'app_shell.dart';
import 'pro_voice_landing_screen.dart';
import 'resume_roast_screen.dart';
import '../../data/services/subscription_service.dart';
import 'pro_subscription_screen.dart';

class InterviewsTabScreen extends StatelessWidget {
  const InterviewsTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Interviews', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.9,
              children: [
                 _buildCard(context, 'Standard\nInterview', 'Practice with AI', Icons.rocket_launch_rounded, AppColors.primaryGradient, () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AppShell()));
                 }),
                 _buildCard(context, 'Pro Voice\nMode', 'Realtime Native AI', Icons.mic_rounded, [const Color(0xFF2E7D32), const Color(0xFF66BB6A)], () {
                    if (!SubscriptionService().isPro) {
                       Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProSubscriptionScreen()));
                       return;
                    }
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProVoiceLandingScreen()));
                 }, isPro: true),
                 _buildCard(context, 'Resume\nRoast', 'Brutal Feedback', Icons.local_fire_department_rounded, [const Color(0xFFC62828), const Color(0xFFEF5350)], () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ResumeRoastScreen()));
                 }),
                 _buildCard(context, 'MBA\nInterview', 'B-School Prep', Icons.school_rounded, [const Color(0xFF0277BD), const Color(0xFF29B6F6)], () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AppShell()));
                 }),
                 _buildCard(context, 'Corporate\nComm', 'Soft Skills', Icons.business_center_rounded, [const Color(0xFFF57F17), const Color(0xFF29B6F6)], () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AppShell()));
                 }),
                 _buildCard(context, 'Freshers\nInterview', 'First Job Prep', Icons.work_outline_rounded, [const Color(0xFF00695C), const Color(0xFF26A69A)], () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AppShell()));
                 }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, String title, String subtitle, IconData icon, List<Color> colors, VoidCallback onTap, {bool isPro = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors.map((c) => c.withAlpha(230)).toList(), begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: colors.first.withAlpha(80), blurRadius: 12, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(50), shape: BoxShape.circle),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                if (isPro)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black.withAlpha(80), borderRadius: BorderRadius.circular(12)),
                    child: const Text('PRO', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.white.withAlpha(200)), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
