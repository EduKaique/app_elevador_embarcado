import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/elevador_api.dart';
import '../data/estado_elevador.dart';
import '../logic/elevador_cubit.dart';
import '../logic/elevador_state.dart';
import 'config_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.host});

  final String host;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ElevadorCubit(ElevadorApi(host: host))..iniciar(),
      child: _HomeView(host: host),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView({required this.host});

  final String host;

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<ElevadorCubit>();
    if (state == AppLifecycleState.resumed) {
      cubit.retomar();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      cubit.pausar();
    }
  }

  void _trocarIp() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ConfigPage()));
  }

  void _mostrarAviso(BuildContext context, Aviso aviso) {
    final cores = Theme.of(context).colorScheme;
    final cor = switch (aviso.tipo) {
      TipoAviso.sucesso => Colors.green.shade700,
      TipoAviso.informativo => cores.primary,
      TipoAviso.erro => cores.error,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(aviso.mensagem),
          backgroundColor: cor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ElevadorCubit, ElevadorState>(
      listenWhen: (a, b) => a.aviso != b.aviso && b.aviso != null,
      listener: (context, s) => _mostrarAviso(context, s.aviso!),
      child: Scaffold(
        appBar: AppBar(title: const Text('Elevador')),
        body: SafeArea(
          child: Column(
            children: [
              _FaixaConexao(host: widget.host, onTrocarIp: _trocarIp),
              const Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: _Painel(),
                ),
              ),
              const _Botoes(),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaixaConexao extends StatelessWidget {
  const _FaixaConexao({required this.host, required this.onTrocarIp});

  final String host;
  final VoidCallback onTrocarIp;

  @override
  Widget build(BuildContext context) {
    final conexao = context.select((ElevadorCubit c) => c.state.conexao);
    final (cor, texto, icone) = switch (conexao) {
      Conexao.conectado => (
        Colors.green.shade700,
        'Conectado a $host',
        Icons.wifi,
      ),
      Conexao.conectando => (
        Colors.orange.shade800,
        'Conectando a $host...',
        Icons.wifi_find,
      ),
      Conexao.desconectado => (
        Colors.red.shade700,
        'Sem conexão com o elevador',
        Icons.wifi_off,
      ),
    };
    return Material(
      color: cor,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 4),
        child: Row(
          children: [
            Icon(icone, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                texto,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Trocar IP',
              color: Colors.white,
              icon: const Icon(Icons.settings),
              onPressed: onTrocarIp,
            ),
          ],
        ),
      ),
    );
  }
}

class _Painel extends StatelessWidget {
  const _Painel();

  @override
  Widget build(BuildContext context) {
    final estado = context.select((ElevadorCubit c) => c.state.estado);
    final tema = Theme.of(context);
    if (estado == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 64),
        child: Center(child: Text('Aguardando estado do elevador...')),
      );
    }

    final parado = estado.estado == MovimentoElevador.parado;
    final subindo = estado.estado == MovimentoElevador.subindo;
    final String titulo;
    if (parado) {
      titulo = estado.andar != null ? '${estado.andar}º andar' : 'Parado';
    } else {
      final destino = estado.destino != null
          ? ' para o ${estado.destino}º andar'
          : '';
      titulo = '${subindo ? 'Subindo' : 'Descendo'}$destino';
    }
    final origem = switch (estado.acionadoPor) {
      OrigemAcionamento.botao => 'Acionado pelo botão físico',
      OrigemAcionamento.app => 'Acionado pelo app',
      OrigemAcionamento.desconhecida => 'Origem desconhecida',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: tema.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
            child: Column(
              children: [
                if (!parado)
                  Icon(
                    subindo ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 72,
                    color: tema.colorScheme.onPrimaryContainer,
                  ),
                Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tema.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _Linha(
          rotulo: 'Estado',
          valor: switch (estado.estado) {
            MovimentoElevador.parado => 'Parado',
            MovimentoElevador.subindo => 'Subindo',
            MovimentoElevador.descendo => 'Descendo',
          },
        ),
        _Linha(rotulo: 'Origem', valor: origem),
        _Linha(rotulo: 'Mensagem', valor: estado.mensagem),
      ],
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              rotulo,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(valor)),
        ],
      ),
    );
  }
}

class _Botoes extends StatelessWidget {
  const _Botoes();

  @override
  Widget build(BuildContext context) {
    final podeChamar = context.select((ElevadorCubit c) => c.state.podeChamar);
    final enviando = context.select((ElevadorCubit c) => c.state.enviando);
    final cubit = context.read<ElevadorCubit>();

    Widget botao(int andar) {
      return FilledButton(
        onPressed: podeChamar ? () => cubit.chamar(andar) : null,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
        child: enviando
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              )
            : Text(
                'Chamar $andarº andar',
                style: const TextStyle(fontSize: 20),
              ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [botao(2), const SizedBox(height: 12), botao(1)],
      ),
    );
  }
}
