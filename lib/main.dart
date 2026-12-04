import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'logic/config_cubit.dart';
import 'ui/config_page.dart';
import 'ui/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ElevadorApp(prefs: prefs));
}

class ElevadorApp extends StatelessWidget {
  const ElevadorApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ConfigCubit(prefs),
      child: MaterialApp(
        title: 'Elevador',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        ),
        home: BlocBuilder<ConfigCubit, String?>(
          builder: (context, ip) => ip == null || ip.isEmpty
              ? const ConfigPage()
              : HomePage(key: ValueKey(ip), host: ip),
        ),
      ),
    );
  }
}
