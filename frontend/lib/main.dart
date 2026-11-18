import 'package:flutter/material.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/admin/admin_settings_screen.dart';
import 'screens/admin/admin_account_settings_screen.dart';
import 'screens/admin/admin_notification_preferences_screen.dart';
import 'screens/admin/user_profiles_screen.dart';
import 'screens/admin/user_profile_create_screen.dart';
import 'screens/admin/user_profile_detail_screen.dart';
import 'screens/admin/user_profile_edit_screen.dart';
import 'screens/admin/user_profile_suspend_screen.dart';
import 'screens/admin/user_accounts_screen.dart';
import 'screens/admin/user_account_create_screen.dart';
import 'screens/admin/user_account_edit_screen.dart';
import 'screens/admin/user_account_suspend_screen.dart';
import 'screens/admin/food_records_screen.dart';
import 'screens/admin/food_record_edit_screen.dart';
import 'screens/admin/recipe_records_screen.dart';
import 'screens/admin/recipe_record_edit_screen.dart';
import 'screens/admin/registered_users_screen.dart';
import 'screens/admin/system_activity_screen.dart';
import 'screens/admin/nutrition_management_screen.dart';
import 'screens/admin/nutrition_edit_screen.dart';
import 'screens/admin/nutrient_config_screen.dart';
import 'screens/admin/nutrient_form_screen.dart';
import 'screens/admin/api_config_screen.dart';
import 'screens/app_user/recommendations_screen.dart';
import 'screens/app_user/recipe_search_screen.dart';
import 'screens/app_user/recipe_detail_screen.dart';
import 'screens/app_user/recipe_create_screen.dart';
import 'screens/app_user/recipe_delete_screen.dart';
import 'screens/app_user/reports_screen.dart';

void main() {
  runApp(const NutriWiseApp());
}

class NutriWiseApp extends StatelessWidget {
  const NutriWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriWise',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/admin-home': (context) => const AdminHomeScreen(),
        '/admin-settings': (context) => const AdminSettingsScreen(),
        '/admin-account-settings': (context) => const AdminAccountSettingsScreen(),
        '/admin-notification-preferences': (context) => const AdminNotificationPreferencesScreen(),
        '/user-profiles': (context) => const UserProfilesScreen(),
        '/user-profile-create': (context) => const UserProfileCreateScreen(),
        '/user-profile-detail': (context) => const UserProfileDetailScreen(),
        '/user-profile-edit': (context) => const UserProfileEditScreen(),
        '/user-profile-suspend': (context) => const UserProfileSuspendScreen(),
        '/user-accounts': (context) => const UserAccountsScreen(),
        '/user-account-create': (context) => const UserAccountCreateScreen(),
        '/user-account-edit': (context) => const UserAccountEditScreen(),
        '/user-account-suspend': (context) => const UserAccountSuspendScreen(),
        '/food-records': (context) => const FoodRecordsScreen(),
        '/food-record-edit': (context) => const FoodRecordEditScreen(),
        '/recipe-records': (context) => const RecipeRecordsScreen(),
        '/recipe-record-edit': (context) => const RecipeRecordEditScreen(),
        '/registered-users': (context) => const RegisteredUsersScreen(),
        '/system-activity': (context) => const SystemActivityScreen(),
        '/nutrition-management': (context) => const NutritionManagementScreen(),
        '/nutrition-edit': (context) => const NutritionEditScreen(),
        '/nutrient-config': (context) => const NutrientConfigScreen(),
        '/nutrient-add': (context) => const NutrientFormScreen(),
        '/nutrient-edit': (context) => const NutrientFormScreen(isEdit: true),
        '/api-config': (context) => const ApiConfigScreen(),
        '/recommendations': (context) => const RecommendationsScreen(),
        '/recipe-search': (context) => const RecipeSearchScreen(),
        '/recipe-detail': (context) => const RecipeDetailScreen(),
        '/recipe-create': (context) => const RecipeCreateScreen(),
        '/recipe-edit': (context) => const RecipeCreateScreen(isEdit: true),
        '/recipe-delete': (context) => const RecipeDeleteScreen(),
        '/reports': (context) => const ReportsScreen(),
      },
    );
  }
}
