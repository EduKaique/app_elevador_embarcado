import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/config_cubit.dart';
import '../logic/descoberta_cubit.dart';

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<ConfigCubit>().state,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validar(String? valor) {
    final v = valor?.trim() ?? '';
    if (v.isEmpty) return 'Informe o IP do elevador';
    if (v.contains('/') || v.contains(' ') || v.startsWith('http')) {
      return 'Use apenas IP ou IP:porta (ex.: 192.168.43.50)';
    }
    return null;
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    await context.read<ConfigCubit>().salvar(_controller.text);
    if (navigator.canPop()) navigator.pop();
  }

  Future<void> _procurar() async {
    final config = context.read<ConfigCubit>();
    final navigator = Navigator.of(context);
    final ip = await context.read<DescobertaCubit>().procurar();
    if (ip == null || !mounted) return;
    _controller.text = ip;
    await config.salvar(ip);
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final descoberta = context.watch<DescobertaCubit>().state;
    final procurando = descoberta == EstadoDescoberta.procurando;
    return Scaffold(
      appBar: AppBar(title: const Text('Conectar ao elevador')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Digite o IP mostrado no display OLED do ESP32. '
                  'No emulador com o simulador, use 10.0.2.2:8080.',
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: procurando ? null : _procurar,
                  icon: procurando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      procurando ? 'Procurando...' : 'Procurar elevador',
                    ),
                  ),
                ),
                if (descoberta == EstadoDescoberta.naoEncontrada)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Elevador não encontrado. Confira se o celular e o '
                      'ESP32 estão na mesma rede, ou digite o IP abaixo.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _controller,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'IP do elevador',
                    hintText: '192.168.43.50',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validar,
                  onFieldSubmitted: (_) => _salvar(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _salvar,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Salvar e conectar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
