import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../main.dart';
import 'about_screen.dart';
import 'app_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AppPreferences prefs = AppPreferences();

  bool darkMode = false;
  String distanceUnit = "KM";
  String fuelUnit = "Litre";
  String currency = "₹";

  String version = "";

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    darkMode = await prefs.getDarkMode();
    distanceUnit = await prefs.getDistanceUnit();
    fuelUnit = await prefs.getFuelUnit();
    currency = await prefs.getCurrency();

    final info = await PackageInfo.fromPlatform();

    if (!mounted) return;

    setState(() {
      version = info.version;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 10),

          // ================= Theme =================

          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text("Dark Mode"),
            subtitle: const Text("Enable Dark Theme"),
            value: darkMode,
            onChanged: (value) async {
              await prefs.setDarkMode(value);

              setState(() {
                darkMode = value;
              });

              TravMateXApp.of(context)?.changeTheme(value);
            },
          ),

          const Divider(),

          // ================= Distance =================

          ListTile(
            leading: const Icon(Icons.route),
            title: const Text("Distance Unit"),
            trailing: DropdownButton<String>(
              value: distanceUnit,
              items: const [
                DropdownMenuItem(
                  value: "KM",
                  child: Text("KM"),
                ),
                DropdownMenuItem(
                  value: "Miles",
                  child: Text("Miles"),
                ),
              ],
              onChanged: (value) async {
                if (value == null) return;

                await prefs.setDistanceUnit(value);

                setState(() {
                  distanceUnit = value;
                });
              },
            ),
          ),

          // ================= Fuel =================

          ListTile(
            leading: const Icon(Icons.local_gas_station),
            title: const Text("Fuel Unit"),
            trailing: DropdownButton<String>(
              value: fuelUnit,
              items: const [
                DropdownMenuItem(
                  value: "Litre",
                  child: Text("Litre"),
                ),
                DropdownMenuItem(
                  value: "Gallon",
                  child: Text("Gallon"),
                ),
              ],
              onChanged: (value) async {
                if (value == null) return;

                await prefs.setFuelUnit(value);

                setState(() {
                  fuelUnit = value;
                });
              },
            ),
          ),

          // ================= Currency =================

          ListTile(
            leading: const Icon(Icons.currency_rupee),
            title: const Text("Currency"),
            trailing: DropdownButton<String>(
              value: currency,
              items: const [
                DropdownMenuItem(
                  value: "₹",
                  child: Text("₹ INR"),
                ),
                DropdownMenuItem(
                  value: "\$",
                  child: Text("\$ USD"),
                ),
                DropdownMenuItem(
                  value: "€",
                  child: Text("€ Euro"),
                ),
              ],
              onChanged: (value) async {
                if (value == null) return;

                await prefs.setCurrency(value);

                setState(() {
                  currency = value;
                });
              },
            ),
          ),

          const Divider(),

          // ================= About =================

          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text("About TravMateX"),
            subtitle: Text("Version $version"),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
          ),

          // ================= Clear Preferences =================

          ListTile(
            leading: const Icon(
              Icons.delete_forever,
              color: Colors.red,
            ),
            title: const Text("Clear Preferences"),
            subtitle: const Text("Reset all saved settings"),
            onTap: () async {
              await prefs.clearAll();

              if (!mounted) return;

              await loadSettings();

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    "Preferences cleared successfully",
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          Center(
            child: Text(
              "TravMateX v$version",
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}