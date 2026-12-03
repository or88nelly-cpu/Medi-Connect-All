/// Central registry of Supabase table names used by the app.
///
/// Keep this list limited to tables that are actually referenced in code.
/// Add a constant here instead of hard-coding table names in data sources.
class AppTableNames {
  AppTableNames._();

  static String banners = "banners";
  static String doctors = "doctors";
  static String employees = "employees";
  static String patients = "patients";
  static String specialities = "specialities";
  static String users = "users";
}
