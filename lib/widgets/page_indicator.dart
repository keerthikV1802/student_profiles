import 'package:flutter/material.dart';

/// Page indicator widget for onboarding screens
class PageIndicator extends StatelessWidget {
  final int totalPages;
  final int currentPage;
  final Color activeColor;
  final Color inactiveColor;
  final double activeWidth;
  final double indicatorSize;
  final double spacing;

  const PageIndicator({
    Key? key,
    required this.totalPages,
    required this.currentPage,
    this.activeColor = Colors.black,
    this.inactiveColor = const Color(0xFFCCCCCC),
    this.activeWidth = 24,
    this.indicatorSize = 8,
    this.spacing = 8,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        totalPages,
        (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: index == currentPage ? activeWidth : indicatorSize,
          height: indicatorSize,
          margin: EdgeInsets.symmetric(horizontal: spacing / 2),
          decoration: BoxDecoration(
            color: index == currentPage ? activeColor : inactiveColor,
            borderRadius: BorderRadius.circular(indicatorSize / 2),
          ),
        ),
      ),
    );
  }
}
