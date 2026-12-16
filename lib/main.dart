import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'api/http_prune_api.dart';
import 'app.dart';
import 'prune_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = PruneController(HttpPruneApi(http.Client()));
  runApp(PruneRoot(api: controller.api, controller: controller));
  await controller.initialize();
}
