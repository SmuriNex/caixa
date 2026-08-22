import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'update_models.dart';

class AppUpdateController extends ChangeNotifier {
  AppUpdateController(SupabaseClient client);
  UpdateStatus status = const UpdateStatus();
  Future<void> start() async {}
  Future<void> checkNow() async {}
  Future<void> install() async {}
}
