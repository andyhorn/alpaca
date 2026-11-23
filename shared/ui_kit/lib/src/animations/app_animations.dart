/// App animation definitions based on the Alpaca Design System.
/// 
/// This file defines duration, easing curves, and animation presets for the application.
/// 
/// Usage:
/// ```dart
/// AnimationController(
///   duration: AppAnimations.durationNormal,
///   vsync: this,
/// )..forward();
/// ```
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/widgets.dart';

/// Duration scale (in milliseconds)
class AppDurations {
  // Instant (0ms) - for immediate feedback
  static const Duration instant = Duration(milliseconds: 0);
  
  // Fast (100ms) - for small UI changes like button press
  static const Duration fast = Duration(milliseconds: 100);
  
  // Normal (200ms) - for standard transitions like hover, focus
  static const Duration normal = Duration(milliseconds: 200);
  
  // Medium (300ms) - for modal open/close, page transitions
  static const Duration medium = Duration(milliseconds: 300);
  
  // Slow (400ms) - for complex animations, large movements
  static const Duration slow = Duration(milliseconds: 400);
  
  // Slower (500ms) - for dramatic transitions, hero animations
  static const Duration slower = Duration(milliseconds: 500);
  
  // Extra slow (700ms) - for very dramatic transitions
  static const Duration extraSlow = Duration(milliseconds: 700);
  
  // Convenience getters
  static Duration get splash => fast;
  static Duration get hover => normal;
  static Duration get transition => medium;
  static Duration get loading => slow;
}

/// Easing curves
class AppEasing {
  // Linear easing - for continuous animations like spinners
  static const Curve linear = Curves.linear;
  
  // Ease out - for exit animations
  static const Curve easeOut = Curves.easeOut;
  
  // Ease in - for entrance animations
  static const Curve easeIn = Curves.easeIn;
  
  // Ease in out - for standard transitions
  static const Curve easeInOut = Curves.easeInOut;
  
  // Ease - default easing
  static const Curve ease = Curves.ease;
  
  // Emphasized easing - for emphasized actions
  static const Curve emphasized = Curves.easeInOut;
  
  // Standard Material easing
  static const Curve standard = Curves.fastOutSlowIn;
  
  // Custom bezier curves
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.9, 0.1, 1.0);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);
  static const Curve standardDecelerate = Cubic(0.4, 0.0, 0.2, 1.0);
  static const Curve standardAccelerate = Cubic(0.4, 0.0, 0.8, 0.2);
}

/// Animation presets for common use cases
class AppAnimations {
  // Page transitions
  static const Duration pageTransitionDuration = AppDurations.medium;
  static const Curve pageTransitionCurve = AppEasing.easeInOut;
  
  // Modal transitions
  static const Duration modalTransitionDuration = AppDurations.medium;
  static const Curve modalTransitionCurve = AppEasing.easeOut;
  
  // Dialog transitions
  static const Duration dialogTransitionDuration = AppDurations.normal;
  static const Curve dialogTransitionCurve = AppEasing.easeOut;
  
  // Bottom sheet transitions
  static const Duration bottomSheetTransitionDuration = AppDurations.medium;
  static const Curve bottomSheetTransitionCurve = AppEasing.easeOut;
  
  // Button press
  static const Duration buttonPressDuration = AppDurations.fast;
  static const Curve buttonPressCurve = AppEasing.easeOut;
  
  // Hover states
  static const Duration hoverDuration = AppDurations.normal;
  static const Curve hoverCurve = AppEasing.easeInOut;
  
  // Focus states
  static const Duration focusDuration = AppDurations.instant;
  static const Curve focusCurve = AppEasing.linear;
  
  // Loading states
  static const Duration loadingDuration = AppDurations.slow;
  static const Curve loadingCurve = AppEasing.linear;
  
  // Tooltip animations
  static const Duration tooltipDuration = AppDurations.normal;
  static const Curve tooltipCurve = AppEasing.easeOut;
  static const Duration tooltipDelay = Duration(milliseconds: 500);
  
  // Skeleton loading
  static const Duration skeletonDuration = AppDurations.slow;
  static const Curve skeletonCurve = AppEasing.linear;
  
  // Helper to create AnimationController with preset
  static AnimationController createController(
    TickerProvider vsync, {
    Duration? duration,
    Curve? curve,
  }) {
    return AnimationController(
      duration: duration ?? AppDurations.normal,
      vsync: vsync,
    );
  }
  
  // Helper to create CurvedAnimation
  static CurvedAnimation createCurvedAnimation(
    AnimationController parent, {
    Curve? curve,
  }) {
    return CurvedAnimation(
      parent: parent,
      curve: curve ?? AppEasing.easeInOut,
    );
  }
  }

/// Animation presets for specific components
class AppComponentAnimations {
  // Button animations
  static Animation<double> scaleDown(AnimationController controller) {
    return Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<double> scaleUp(AnimationController controller) {
    return Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeIn,
      ),
    );
  }
  
  // Fade animations
  static Animation<double> fadeIn(AnimationController controller) {
    return Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeIn,
      ),
    );
  }
  
  static Animation<double> fadeOut(AnimationController controller) {
    return Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  // Slide animations
  static Animation<Offset> slideUp(AnimationController controller) {
    return Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<Offset> slideDown(AnimationController controller) {
    return Tween<Offset>(
      begin: const Offset(0, -0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<Offset> slideLeft(AnimationController controller) {
    return Tween<Offset>(
      begin: const Offset(0.1, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<Offset> slideRight(AnimationController controller) {
    return Tween<Offset>(
      begin: const Offset(-0.1, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  // Scale animations
  static Animation<double> scaleIn(AnimationController controller) {
    return Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<double> scaleOut(AnimationController controller) {
    return Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeIn,
      ),
    );
  }
  
  // Modal animations
  static Animation<double> modalFadeIn(AnimationController controller) {
    return Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<double> modalScaleIn(AnimationController controller) {
    return Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  // Bottom sheet animations
  static Animation<Offset> bottomSheetSlideUp(AnimationController controller) {
    return Tween<Offset>(
      begin: const Offset(0, 1.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<Offset> bottomSheetSlideDown(AnimationController controller) {
    return Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, 1.0),
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeIn,
      ),
    );
  }
  
  // Loading animations
  static Animation<double> loadingRotation(AnimationController controller) {
    return Tween<double>(begin: 0.0, end: 1.0).animate(controller);
  }
  
  static Animation<double> loadingPulse(AnimationController controller) {
    return TweenSequence<double>(
      <TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.5, end: 1.0),
          weight: 1,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 1.0, end: 0.5),
          weight: 1,
        ),
      ],
    ).animate(controller);
  }
  
  // Skeleton loading shimmer
  static Animation<Color?> shimmer(AnimationController controller) {
    return ColorTween(
      begin: const Color(0xFFE8E0D8),
      end: const Color(0xFFC8B8A8),
    ).animate(controller);
  }
  
  // Chat message animations
  static Animation<Offset> messageSlideIn(AnimationController controller) {
    return Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  static Animation<double> messageFadeIn(AnimationController controller) {
    return Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: AppEasing.easeOut,
      ),
    );
  }
  
  // Typing indicator animation
  static Animation<double> typingIndicator(AnimationController controller) {
    return TweenSequence<double>(
      <TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          weight: 1,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 1.0, end: 0.0),
          weight: 1,
        ),
      ],
    ).animate(controller);
  }
}

/// Animation builders for common patterns
class AppAnimationBuilders {
  // Fade transition
  static Widget fadeTransition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: child,
    );
  }
  
  // Slide transition
  static Widget slideTransition(
    Widget child, 
    Animation<Offset> animation, {
    bool vertical = true,
  }) {
    return SlideTransition(
      position: animation,
      child: child,
    );
  }
  
  // Scale transition
  static Widget scaleTransition(Widget child, Animation<double> animation) {
    return ScaleTransition(
      scale: animation,
      child: child,
    );
  }
  
  // Size transition
  static Widget sizeTransition(
    Widget child, 
    Animation<double> animation, {
    double? width,
    double? height,
    Axis axis = Axis.vertical,
  }) {
    return SizeTransition(
      sizeFactor: animation,
      axis: axis,
      alignment: axis == Axis.vertical
          ? Alignment.topCenter
          : Alignment.centerLeft,
      child: SizedBox(
        width: width,
        height: height,
        child: child,
      ),
    );
  }
  
  // Combined fade and slide transition
  static Widget fadeSlideTransition(
    Widget child, 
    Animation<double> fadeAnimation,
    Animation<Offset> slideAnimation,
  ) {
    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: child,
      ),
    );
  }
  
  // Combined scale and fade transition
  static Widget scaleFadeTransition(
    Widget child,
    Animation<double> scaleAnimation,
    Animation<double> fadeAnimation,
  ) {
    return FadeTransition(
      opacity: fadeAnimation,
      child: ScaleTransition(
        scale: scaleAnimation,
        child: child,
      ),
    );
  }
  
  // Modal transition (scale + fade from center)
  static Widget modalTransition(Widget child, AnimationController controller) {
    return FadeTransition(
      opacity: AppComponentAnimations.modalFadeIn(controller),
      child: ScaleTransition(
        scale: AppComponentAnimations.modalScaleIn(controller),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
  
  // Bottom sheet transition (slide from bottom)
  static Widget bottomSheetTransition(Widget child, AnimationController controller) {
    return SlideTransition(
      position: AppComponentAnimations.bottomSheetSlideUp(controller),
      child: child,
    );
  }
}

/// Reduced motion support
class AppReducedMotion {
  /// Check if reduced motion is preferred
  static bool get isReduced => false; // Will be set from MediaQuery
  
  /// Duration that respects reduced motion preference
  static Duration getDuration(Duration duration) {
    if (isReduced) {
      return Duration.zero;
    }
    return duration;
  }
  
  /// Curve that respects reduced motion preference
  static Curve getCurve(Curve curve) {
    if (isReduced) {
      return Curves.linear;
    }
    return curve;
  }
}
