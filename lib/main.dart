import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/descoberta_elevador.dart';
import 'logic/config_cubit.dart';
import 'logic/descoberta_cubit.dart';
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
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ConfigCubit(prefs)),
        BlocProvider(create: (_) => DescobertaCubit(DescobertaElevador())),
      ],
      child: MaterialApp(
        title: 'Elevador',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        ),
        home: const _Inicio(),
      ),
    );
  }
}

/// Na abertura: tenta o IP salvo; se não responder, varre a rede.
/// Sem nada encontrado, abre a tela principal com o IP salvo (ou a de
/// configuração, se não houver IP).
class _Inicio extends StatefulWidget {
  const _Inicio();

  @override
  State<_Inicio> createState() => _InicioState();
}

class _InicioState extends State<_Inicio> {
  bool _pronto = false;

  @override
  void initState() {
    super.initState();
    _resolver();
  }

  Future<void> _resolver() async {
    final config = context.read<ConfigCubit>();
    final descoberta = context.read<DescobertaCubit>();
    final salvo = config.state;
    final temSalvo = salvo != null && salvo.isNotEmpty;
    if (!(temSalvo && await descoberta.responde(salvo))) {
      final achado = await descoberta.procurar();
      if (achado != null) await config.salvar(achado);
    }
    if (mounted) setState(() => _pronto = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_pronto) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Procurando elevador...'),
            ],
          ),
        ),
      );
    }
    return BlocBuilder<ConfigCubit, String?>(
      builder: (context, ip) => ip == null || ip.isEmpty
          ? const ConfigPage()
          : HomePage(key: ValueKey(ip), host: ip),
    );
  }
}
