import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO: await Firebase.initializeApp(); then init push service
  runApp(const ProviderScope(child: AgriApp()));
}
