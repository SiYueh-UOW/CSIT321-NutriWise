import 'package:flutter/material.dart';
import 'app_role.dart';
import 'auth_state.dart';
import 'access_denied_screen.dart';
import 'login_screen.dart';
import 'signup_screen.dart';
import '../screens/user/forgot_password_screen.dart';

// Admin
import '../screens/admin/admin_account_settings_screen.dart';
import '../screens/admin/admin_home_screen.dart';
import '../screens/admin/admin_notification_preferences_screen.dart';
import '../screens/admin/admin_settings_screen.dart';

import '../screens/admin/user_profile_create_screen.dart';
import '../screens/admin/user_profile_detail_screen.dart';
import '../screens/admin/user_profile_edit_screen.dart';
import '../screens/admin/user_accounts_screen.dart';
import '../screens/admin/user_account_create_screen.dart';
import '../screens/admin/user_account_edit_screen.dart';
import '../screens/admin/user_account_suspend_screen.dart';
import '../screens/admin/food_records_screen.dart';
import '../screens/admin/recipe_records_screen.dart';
import '../screens/admin/registered_users_screen.dart';
import '../screens/admin/user_profile_suspend_screen.dart';
import '../screens/admin/system_activity_screen.dart';
import '../screens/admin/nutrition_management_screen.dart';
import '../screens/admin/nutrition_edit_screen.dart';
import '../screens/admin/nutrient_config_screen.dart';
import '../screens/admin/api_config_screen.dart';
import '../screens/admin/food_record_edit_screen.dart';
import '../screens/admin/recipe_record_edit_screen.dart';
import '../screens/admin/nutrient_form_screen.dart';

// App User

import '../screens/user/dashboard_screen.dart';
import '../screens/user/food_search_screen.dart';
import '../screens/user/log_food_screen.dart';
import '../screens/user/manual_entry_screen.dart';
import '../screens/user/diary_screen.dart';
import '../screens/user/profile_screen.dart';
import '../screens/user/profile_edit_screen.dart';
import '../screens/user/goals_screen.dart';
import '../screens/user/recipes_screen.dart';
import '../screens/user/recipe_detail_screen.dart';
import '../screens/user/recipe_edit_screen.dart';
import '../screens/user/recommendations_screen.dart';
import '../screens/user/history_screen.dart';
import '../screens/user/reports_screen.dart';
import '../screens/user/reminders_screen.dart';
import '../screens/user/account_settings_screen.dart';
import '../screens/user/food_entry_detail_screen.dart';
import '../screens/user/food_log_screen.dart';
import '../screens/user/log_water_screen.dart';
import '../screens/user/notifications_screen.dart';
import '../screens/user/profile_delete_screen.dart';
import '../screens/user/change_password_screen.dart';
import '../screens/user/recipe_create_screen.dart';
import '../screens/user/recipe_delete_screen.dart';
import '../screens/user/recipe_search_screen.dart';
import '../screens/user/reset_password_screen.dart';
import '../screens/user/verify_reset_code_screen.dart';
import '../screens/admin/user_profiles_screen.dart';

class AppRoute {
  final WidgetBuilder builder;
  final AppRole? role; // null = public (anyone, even before login)
  const AppRoute(this.builder, {this.role});
}

/// Role-based access control. Every route is listed here with the role that
/// may open it. To add a screen: add one line to the right section.
class AppRouter {
  final AuthState auth;
  AppRouter(this.auth);

  late final Map<String, AppRoute> _routes = {
    // ----- Public -----
    '/login': AppRoute((_) => const LoginScreen()),
    '/signup': AppRoute((_) => const SignupScreen()),
    '/forgot-password': AppRoute((_) => const ForgotPasswordScreen()),
    '/verify-reset-code': AppRoute((_) => const VerifyResetCodeScreen()),
    '/reset-password': AppRoute((_) => const ResetPasswordScreen()),

    // ----- Admin only -----
    '/admin-home': AppRoute((_) => const AdminHomeScreen(), role: AppRole.admin),
    '/admin-settings': AppRoute((_) => const AdminSettingsScreen(), role: AppRole.admin),
    '/admin-account-settings': AppRoute((_) => const AdminAccountSettingsScreen(), role: AppRole.admin),
    '/admin-notification-preferences': AppRoute((_) => const AdminNotificationPreferencesScreen(), role: AppRole.admin),
    '/user-profiles': AppRoute((_) => const UserProfilesScreen(), role: AppRole.admin),
    '/user-profile-create': AppRoute((_) => const UserProfileCreateScreen(), role: AppRole.admin),
    '/user-profile-detail': AppRoute((_) => const UserProfileDetailScreen(), role: AppRole.admin),
    '/user-profile-edit': AppRoute((_) => const UserProfileEditScreen(), role: AppRole.admin),
    '/user-accounts': AppRoute((_) => const UserAccountsScreen(), role: AppRole.admin),
    '/user-account-create': AppRoute((_) => const UserAccountCreateScreen(), role: AppRole.admin),
    '/user-account-edit': AppRoute((_) => const UserAccountEditScreen(), role: AppRole.admin),
    '/user-account-suspend': AppRoute((_) => const UserAccountSuspendScreen(), role: AppRole.admin),
    '/food-records': AppRoute((_) => const FoodRecordsScreen(), role: AppRole.admin),
    '/recipe-records': AppRoute((_) => const RecipeRecordsScreen(), role: AppRole.admin),
    '/registered-users': AppRoute((_) => const RegisteredUsersScreen(), role: AppRole.admin),
    '/user-profile-suspend': AppRoute((_) => const UserProfileSuspendScreen(), role: AppRole.admin),
    '/system-activity': AppRoute((_) => const SystemActivityScreen(), role: AppRole.admin),
    '/nutrition-management': AppRoute((_) => const NutritionManagementScreen(), role: AppRole.admin),
    '/nutrition-edit': AppRoute((_) => const NutritionEditScreen(), role: AppRole.admin),
    '/nutrient-config': AppRoute((_) => const NutrientConfigScreen(), role: AppRole.admin),
    '/api-config': AppRoute((_) => const ApiConfigScreen(), role: AppRole.admin),
    '/food-record-edit': AppRoute((_) => const FoodRecordEditScreen(), role: AppRole.admin),
    '/recipe-record-edit': AppRoute((_) => const RecipeRecordEditScreen(), role: AppRole.admin),
    '/nutrient-add': AppRoute((_) => const NutrientFormScreen(), role: AppRole.admin),
    '/nutrient-edit': AppRoute((_) => const NutrientFormScreen(isEdit: true), role: AppRole.admin),

    // ----- App User only -----
    '/dashboard': AppRoute((_) => const DashboardScreen(), role: AppRole.user),
    '/food-search': AppRoute((_) => const FoodSearchScreen(), role: AppRole.user),
    '/log-food': AppRoute((_) => const LogFoodScreen(), role: AppRole.user),
    '/manual-entry': AppRoute((_) => const ManualEntryScreen(), role: AppRole.user),
    '/diary': AppRoute((_) => const DiaryScreen(), role: AppRole.user),
    '/profile': AppRoute((_) => const ProfileScreen(), role: AppRole.user),
    '/profile-edit': AppRoute((_) => const ProfileEditScreen(), role: AppRole.user),
    '/goals': AppRoute((_) => const GoalsScreen(), role: AppRole.user),
    '/recipes': AppRoute((_) => const RecipesScreen(), role: AppRole.user),
    '/recipe-detail': AppRoute((_) => const RecipeDetailScreen(), role: AppRole.user),
    '/recipe-edit': AppRoute((_) => const RecipeEditScreen(), role: AppRole.user),
    '/recommendations': AppRoute((_) => const RecommendationsScreen(), role: AppRole.user),
    '/history': AppRoute((_) => const HistoryScreen(), role: AppRole.user),
    '/reports': AppRoute((_) => const ReportsScreen(), role: AppRole.user),
    '/reminders': AppRoute((_) => const RemindersScreen(), role: AppRole.user),
    '/food-log': AppRoute((_) => const FoodLogScreen(), role: AppRole.user),
    '/food-entry-detail': AppRoute((_) => const FoodEntryDetailScreen(), role: AppRole.user),
    '/log-water': AppRoute((_) => const LogWaterScreen(), role: AppRole.user),
    '/account-settings': AppRoute((_) => const AccountSettingsScreen(), role: AppRole.user),
    '/nutrition-goals': AppRoute((_) => const GoalsScreen(), role: AppRole.user),
    '/notifications': AppRoute((_) => const NotificationsScreen(), role: AppRole.user),
    '/profile-delete': AppRoute((_) => const ProfileDeleteScreen(), role: AppRole.user),
    '/change-password': AppRoute((_) => const ChangePasswordScreen(), role: AppRole.user),
    '/recipe-search': AppRoute((_) => const RecipesScreen(), role: AppRole.user),
    '/recipe-create': AppRoute((_) => const RecipesScreen(), role: AppRole.user),
    '/recipe-delete': AppRoute((_) => const RecipeDeleteScreen(), role: AppRole.user),
    
  };

  Route<dynamic> generate(RouteSettings settings) {
    debugPrint('>>> NAVIGATING TO: ${settings.name} <<<');
    final route = _routes[settings.name];

    if (route == null) {
      return _page(
        settings,
        (_) => AccessDeniedScreen(
          homeRoute: auth.isLoggedIn ? auth.homeRoute : '/login',
          title: 'Page not found',
          message: 'This page does not exist.',
        ),
      );
    }

    if (route.role != null) {
      if (!auth.isLoggedIn) {
        return _page(const RouteSettings(name: '/login'), (_) => const LoginScreen());
      }
      if (auth.role != route.role) {
          debugPrint('>>> ACCESS DENIED <<<');
          debugPrint('>>> LOGGED IN ROLE: ${auth.role} <<<');
          debugPrint('>>> REQUIRED ROLE: ${route.role} <<<');
        return _page(settings, (_) => AccessDeniedScreen(homeRoute: auth.homeRoute));
      }
    }
    return _page(settings, route.builder);
  }

  MaterialPageRoute<dynamic> _page(RouteSettings s, WidgetBuilder b) =>
      MaterialPageRoute<dynamic>(settings: s, builder: b);
}
