import 'package:material_ui/material_ui.dart';
import 'core/theme/theme.dart';
import 'features/shell/shell.dart';

void main() => runApp(const PattyApp());

class PattyApp extends StatelessWidget {
  const PattyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Patty',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const Shell(),
      );
}
