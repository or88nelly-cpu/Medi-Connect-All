library;

import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';
import 'package:medi_connect/core/constants/app_enum.dart';
import 'package:medi_connect/core/network/supabase_service.dart';
import 'package:medi_connect/core/routes/route_names.dart';
import 'package:medi_connect/core/services/app_logger.dart';
import 'package:medi_connect/core/services/secure_storage_service.dart';

/// Router redirection and guard logic.
/// Handles protected routes and role-based access control using the Supabase session.

@lazySingleton
class RouteGuards {
  final SupabaseService _supabaseService;
  final SecureStorageService _secureStorageService;

  RouteGuards(this._supabaseService, this._secureStorageService);

  /// Global redirect handler to enforce authentication and roles.
  FutureOr<String?> redirect(BuildContext context, GoRouterState state) async {
    final isAuthenticated = _supabaseService.isAuthenticated;
    final currentPath = state.matchedLocation;

    final isAuthRoute =
        currentPath == RouteNames.login ||
        currentPath == RouteNames.register ||
        currentPath == RouteNames.onboarding ||
        currentPath == RouteNames.forgotPassword ||
        currentPath == RouteNames.resetPassword ||
        currentPath == RouteNames.otpVerification ||
        currentPath == RouteNames.splash;

    if (!isAuthenticated) {
      // User is not authenticated. Redirect to login if trying to access a protected route.
      if (!isAuthRoute) {
        AppLogger.navigation(
          "Unauthenticated access to $currentPath. Redirecting to Login.",
        );
        return RouteNames.login;
      }
      return null;
    }

    // User is authenticated.
    // Fetch the cached role from secure storage and normalize it.
    final cachedRole = await _secureStorageService.read('user_role');

    // Normalize to the enum so casing differences cannot cause redirect loops.
    final userRole = UserRoleExtension.fromString(cachedRole ?? 'patient');

    // Check role boundaries using the enum.
    if (currentPath.startsWith('/patient') && userRole != UserRole.patient) {
      AppLogger.warning(
        "Role mismatch. User with role '${userRole.value}' tried to access patient path. Redirecting.",
      );
      return _getDashboardRouteForRole(userRole.value);
    }
    if (currentPath.startsWith('/doctor') && userRole != UserRole.doctor) {
      AppLogger.warning(
        "Role mismatch. User with role '${userRole.value}' tried to access doctor path. Redirecting.",
      );
      return _getDashboardRouteForRole(userRole.value);
    }
    if (currentPath.startsWith('/staff') && userRole != UserRole.staff) {
      AppLogger.warning(
        "Role mismatch. User with role '${userRole.value}' tried to access staff path. Redirecting.",
      );
      return _getDashboardRouteForRole(userRole.value);
    }
    if (currentPath.startsWith('/admin') && userRole != UserRole.admin) {
      AppLogger.warning(
        "Role mismatch. User with role '${userRole.value}' tried to access admin path. Redirecting.",
      );
      return _getDashboardRouteForRole(userRole.value);
    }

    // Route is safe
    return null;
  }

  String _getDashboardRouteForRole(String role) {
    switch (role.toLowerCase().trim()) {
      case 'doctor':
        return RouteNames.doctorDashboard;
      case 'staff':
        return RouteNames.staffDashboard;
      case 'admin':
        return RouteNames.adminDashboard;
      case 'patient':
      default:
        return RouteNames.patientDashboard;
    }
  }
}
