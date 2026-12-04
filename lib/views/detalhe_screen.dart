import 'package:flutter/material.dart';

import '../models/jogo.dart';
import '../repositories/catalogo_externo_repository.dart';
import '../services/foto_service.dart';
import '../viewmodels/foto_viewmodel.dart';
import '../viewmodels/lista_viewmodel.dart';
import '../widgets/capa_jogo.dart';
import '../widgets/status_chip.dart';
import 'form_screen.dart';

class DetalheScreen extends StatefulWidget {
  const DetalheScreen({
    super.key,
    required this.viewModel,
    required this.jogoId,
    this.catalogo,
    this.fotos,
  });

  final ListaViewModel viewModel;
  final String jogoId;
  final CatalogoExternoRepository? catalogo;
  final FotoService? fotos;

  @override
  State<DetalheScreen> createState() => _DetalheScreenState();
}

class _DetalheScreenState extends State<DetalheScreen> {
  late Jogo? _ultimo = widget.viewModel.buscar(widget.jogoId);
  FotoViewModel? _foto;

  @override
  void initState() {
    super.initState();
    final fotos = widget.fotos;
    if (fotos != null) {
      _foto = FotoViewModel(
        service: fotos,
        uid: widget.viewModel.uid,
        jogoId: widget.jogoId,
      )..carregarExistente();
    }
  }

  @override
  void dispose() {
    _foto?.dispose();
    super.dispose();
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _editar(Jogo atual) async {
    if (widget.viewModel.offline) {
      _avisar('Você está offline. Reconecte para alterar seus jogos.');
      return;
    }
    final resultado = await Navigator.of(context).push<Jogo>(
      MaterialPageRoute<Jogo>(
        builder: (_) => FormScreen(jogo: atual, catalogo: widget.catalogo),
      ),
    );
    if (resultado == null || !mounted) {
      return;
    }
    final erro = await widget.viewModel.salvar(resultado);
    if (mounted) {
      _avisar(erro ?? 'Jogo salvo');
    }
  }

  Future<void> _remover(Jogo atual) async {
    final mensagens = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    final erro = await widget.viewModel.remover(atual.id);
    if (erro != null) {
      _avisar(erro);
      return;
    }
    await _foto?.service.apagar(widget.viewModel.uid, atual.id);
    navegador.pop();
    mensagens
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Jogo removido')));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.viewModel, ?_foto]),
      builder: (context, _) {
        _ultimo = widget.viewModel.buscar(widget.jogoId) ?? _ultimo;
        final jogo = _ultimo;
        if (jogo == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detalhes')),
            body: const Center(child: Text('Jogo não encontrado')),
          );
        }
        final semDescricao = jogo.descricao.isEmpty;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalhes'),
            actions: [
              IconButton(
                tooltip: 'Editar jogo',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editar(jogo),
              ),
              IconButton(
                tooltip: 'Remover jogo',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _remover(jogo),
              ),
            ],
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: CapaJogo(
                          caminhoLocal: _foto?.caminho,
                          versao: _foto?.versao ?? 0,
                          url: jogo.capaUrl,
                          tamanho: 160,
                        ),
                      ),
                      if (_foto != null) ...[
                        const SizedBox(height: 8),
                        _PainelFoto(viewModel: _foto!),
                      ],
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        child: Text(
                          jogo.titulo,
                          style: tema.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.videogame_asset_outlined,
                            size: 20,
                            color: tema.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              jogo.plataforma,
                              style: tema.textTheme.bodyLarge?.copyWith(
                                color: tema.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      StatusChip(status: jogo.status),
                      if (jogo.precoMinimo != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Menor preço encontrado: '
                          'US\$ ${jogo.precoMinimo!.toStringAsFixed(2)} '
                          '(CheapShark)',
                          style: tema.textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 24),
                      Semantics(
                        header: true,
                        child: Text(
                          'Descrição',
                          style: tema.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        semDescricao ? 'Sem descrição' : jogo.descricao,
                        style: tema.textTheme.bodyLarge?.copyWith(
                          color: semDescricao
                              ? tema.colorScheme.onSurfaceVariant
                              : null,
                          fontStyle: semDescricao
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Botões e mensagens do recurso nativo (câmera) com caminho alternativo.
class _PainelFoto extends StatelessWidget {
  const _PainelFoto({required this.viewModel});

  final FotoViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final vm = viewModel;
    final aviso = switch (vm.etapa) {
      EtapaFoto.permissaoNegada =>
        'Permissão de câmera negada. Você pode escolher uma foto da galeria '
            'ou tentar de novo.',
      EtapaFoto.permissaoBloqueada =>
        'A câmera está bloqueada para este app. Libere nas configurações '
            'ou use uma foto da galeria.',
      EtapaFoto.indisponivel =>
        'Câmera indisponível neste aparelho. Use uma foto da galeria.',
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (aviso != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              aviso,
              key: const Key('aviso_permissao'),
              textAlign: TextAlign.center,
              style: TextStyle(color: tema.colorScheme.error),
            ),
          ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('botao_camera'),
              onPressed: vm.etapa == EtapaFoto.carregando
                  ? null
                  : vm.usarCamera,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Tirar foto'),
            ),
            OutlinedButton.icon(
              key: const Key('botao_galeria'),
              onPressed: vm.etapa == EtapaFoto.carregando
                  ? null
                  : vm.usarGaleria,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galeria'),
            ),
            if (vm.etapa == EtapaFoto.permissaoBloqueada)
              TextButton(
                key: const Key('botao_configuracoes'),
                onPressed: vm.abrirConfiguracoes,
                child: const Text('Abrir configurações'),
              ),
            if (vm.caminho != null)
              TextButton(
                key: const Key('botao_remover_foto'),
                onPressed: vm.remover,
                child: const Text('Remover foto'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'A foto fica só neste aparelho e não é enviada à nuvem.',
          textAlign: TextAlign.center,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
