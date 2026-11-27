import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static const String themeKey = "theme_mode";
  static const String distanceKey = "distance_unit";
  static const String fuelKey = "fuel_unit";
  static const String currencyKey = "currency";

  // ---------------- Theme ----------------

  Future<void> setDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(themeKey, value);
  }

  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(themeKey) ?? false;
  }

  // ---------------- Distance Unit ----------------

  Future<void> setDistanceUnit(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(distanceKey, value);
  }

  Future<String> getDistanceUnit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(distanceKey) ?? "KM";
  }

  // ---------------- Fuel Unit ----------------

  Future<void> setFuelUnit(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(fuelKey, value);
  }

  Future<String> getFuelUnit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(fuelKey) ?? "Litre";
  }

  // ---------------- Currency ----------------

  Future<void> setCurrency(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(currencyKey, value);
  }

  Future<String> getCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(currencyKey) ?? "₹";
  }

  // ---------------- Clear Preferences ----------------

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}