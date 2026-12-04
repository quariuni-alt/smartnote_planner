import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO(firebase): await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SmartNoteApp());
}
