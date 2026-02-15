import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../authentication/auth_wrapper.dart';

class OnboardingModel {
  final String title;
  final String description;
  final Widget illustration;

  OnboardingModel({
    required this.title,
    required this.description,
    required this.illustration,
  });
}

class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({Key? key}) : super(key: key);

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen> {
  late PageController _pageController;
  int _currentPage = 0;

  final List<OnboardingModel> onboardingData = [
    OnboardingModel(
      title: 'Your complete\nstudent profile',
      description:
          'Access and manage your academic records, attendance, marks, and personal details — all in one place.',
      illustration: _buildProfileIllustration(),
    ),
    OnboardingModel(
      title: 'Stay connected\nwith your campus',
      description:
          'Get notices, task assignments, leave updates, and fee details directly from your department and administration.',
      illustration: _buildCampusIllustration(),
    ),
    OnboardingModel(
      title: 'Never miss an\nimportant update',
      description:
          'Receive real-time notifications for tasks, announcements, counselling sessions, and academic milestones.',
      illustration: _buildNotificationIllustration(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthWrapper()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (int page) {
              setState(() {
                _currentPage = page;
              });
            },
            itemCount: onboardingData.length,
            itemBuilder: (context, index) {
              return _OnboardingPage(
                model: onboardingData[index],
                isLastPage: index == onboardingData.length - 1,
                currentPage: _currentPage,
                totalPages: onboardingData.length,
                onSkip: _completeOnboarding,
                onNext: () {
                  if (index == onboardingData.length - 1) {
                    _completeOnboarding();
                  } else {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ───── Illustration 1: Student Profile ─────
  static Widget _buildProfileIllustration() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 170,
          height: 170,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFD4E4F7),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.school_rounded,
                  size: 50,
                  color: Colors.blueGrey[700],
                ),
                const SizedBox(height: 8),
                Icon(
                  Icons.auto_graph_rounded,
                  size: 36,
                  color: Colors.blueGrey[600],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 5,
          right: 15,
          child: Transform.rotate(
            angle: 0.2,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF0D47A1),
                  width: 2.5,
                ),
                color: Colors.white,
              ),
              child: const Center(
                child: Icon(
                  Icons.person_rounded,
                  size: 24,
                  color: Color(0xFF0D47A1),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ───── Illustration 2: Campus Connection ─────
  static Widget _buildCampusIllustration() {
    return Container(
      width: 180,
      height: 180,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFFFF3E0),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(
            Icons.apartment_rounded,
            size: 80,
            color: Color(0xFFE65100),
          ),
          Positioned(
            bottom: 22,
            right: 22,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Icon(
                Icons.groups_rounded,
                size: 28,
                color: Colors.orange[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───── Illustration 3: Notifications ─────
  static Widget _buildNotificationIllustration() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 170,
          height: 170,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFE8F5E9),
          ),
          child: Center(
            child: Icon(
              Icons.notifications_active_rounded,
              size: 70,
              color: Colors.green[700],
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2E7D32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      ],
    );
  }
}

// ───── Individual Onboarding Page ─────

class _OnboardingPage extends StatelessWidget {
  final OnboardingModel model;
  final bool isLastPage;
  final int currentPage;
  final int totalPages;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  const _OnboardingPage({
    Key? key,
    required this.model,
    required this.isLastPage,
    required this.currentPage,
    required this.totalPages,
    required this.onSkip,
    required this.onNext,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      child: Column(
        children: [
          const SizedBox(height: 40),

          // Illustration
          Expanded(
            flex: 2,
            child: Center(child: model.illustration),
          ),

          const SizedBox(height: 20),

          // Content section
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    model.title,
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Description
                  Text(
                    model.description,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.6,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Page indicator
                  Row(
                    children: List.generate(
                      totalPages,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: index == currentPage ? 24 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: index == currentPage
                              ? Colors.black
                              : const Color(0xFFCCCCCC),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Buttons
                  Row(
                    children: [
                      // Skip button
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onSkip,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            side: const BorderSide(
                              color: Colors.black,
                              width: 1.8,
                            ),
                          ),
                          child: Text(
                            'SKIP',
                            style: GoogleFonts.outfit(
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 14),

                      // Next / Get Started button
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            elevation: 2,
                          ),
                          child: Text(
                            isLastPage ? 'GET STARTED' : 'NEXT',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
