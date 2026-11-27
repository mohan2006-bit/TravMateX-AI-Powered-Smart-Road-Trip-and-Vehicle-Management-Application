import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String version = "";

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();

    if (!mounted) return;

    setState(() {
      version = info.version;
    });
  }

  Widget buildTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Color color = Colors.blue,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 6,
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: color,
        ),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("About TravMateX"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 25),

          const CircleAvatar(
            radius: 50,
            backgroundColor: Colors.blue,
            child: Icon(
              Icons.travel_explore,
              size: 55,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 15),

          const Center(
            child: Text(
              "TravMateX",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          Center(
            child: Text(
              "Version $version",
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          ),

          const SizedBox(height: 25),

          buildTile(
            icon: Icons.info,
            title: "Description",
            subtitle:
            "TravMateX is an AI-powered smart road trip companion for managing vehicles, planning trips, tracking fuel expenses, and analyzing travel statistics.",
          ),

          buildTile(
            icon: Icons.person,
            title: "Developer",
            subtitle: "Mohan Murali",
          ),

          buildTile(
            icon: Icons.code,
            title: "Technology",
            subtitle:
            "Flutter • Firebase • Cloud Firestore",
          ),

          buildTile(
            icon: Icons.security,
            title: "Data",
            subtitle:
            "Your data is securely stored in Firebase Cloud Firestore.",
          ),

          const SizedBox(height: 25),

          const Center(
            child: Text(
              "© 2026 TravMateX\nAll Rights Reserved",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}