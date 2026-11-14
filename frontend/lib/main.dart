import 'package:flutter/material.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/admin_home_screen.dart';
import 'screens/admin_settings_screen.dart';
import 'screens/user_profiles_screen.dart';
import 'screens/user_profile_create_screen.dart';
import 'screens/user_profile_detail_screen.dart';
import 'screens/user_profile_edit_screen.dart';
import 'screens/user_profile_suspend_screen.dart';
import 'screens/user_accounts_screen.dart';
import 'screens/user_account_create_screen.dart';
import 'screens/user_account_edit_screen.dart';
import 'screens/user_account_suspend_screen.dart';
import 'screens/food_records_screen.dart';
import 'screens/recipe_records_screen.dart';
import 'screens/registered_users_screen.dart';
import 'screens/system_activity_screen.dart';
import 'screens/nutrition_management_screen.dart';
import 'screens/nutrition_edit_screen.dart';
import 'screens/nutrient_config_screen.dart';
import 'screens/api_config_screen.dart';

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
        '/recipe-records': (context) => const RecipeRecordsScreen(),
        '/registered-users': (context) => const RegisteredUsersScreen(),
        '/system-activity': (context) => const SystemActivityScreen(),
        '/nutrition-management': (context) => const NutritionManagementScreen(),
        '/nutrition-edit': (context) => const NutritionEditScreen(),
        '/nutrient-config': (context) => const NutrientConfigScreen(),
        '/api-config': (context) => const ApiConfigScreen(),
      },
    );
  }
}
