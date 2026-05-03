import 'package:cms/core/storage/token_manager.dart';
import 'package:cms/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TokenManager.init();

  runApp(const ProviderScope(child: MyApp()));
}
