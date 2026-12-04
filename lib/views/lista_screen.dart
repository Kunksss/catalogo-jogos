import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/ui_state.dart';
import '../models/jogo.dart';
import '../repositories/catalogo_externo_repository.dart';
import '../services/foto_service.dart';
import '../viewmodels/lista_viewmodel.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/estados.dart';
import '../widgets/jogo_card.dart';
import 'detalhe_screen.dart';
import 'form_screen.dart';

class ListaScreen extends StatelessWidget {
  const ListaScreen({
    super.key,
    required this.viewModel,
    required this.onSair,
    this.email,
    this.catalogo,
    this.fotos,
  });

  final ListaViewModel viewModel;
  final Future<void> Function() onSair;
  final String? email;
  final CatalogoExternoRepository? catalogo;
  final FotoService? fotos;

  static const double _larguraMinimaGrade = 600;
  static const EdgeInsets _espacamento = EdgeInsets.fromLTRB(16, 16, 16, 96);

  static void _avisar(BuildContext context, String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _abrirFormulario(BuildContext context, [Jogo? jogo]) async {
    if (viewModel.offline) {
      _avisar(context, 'Você está offline. Reconecte para alterar seus jogos.');
      return;
    }
    final resultado = await Navigator.of(context).push<Jogo>(
      MaterialPageRoute<Jogo>(
        builder: (_) => FormScreen(jogo: jogo, catalogo: catalogo),
      ),
    );
    if (resultado == null || !context.mounted) {
      return;
    }
    final erro = await viewModel.salvar(resultado);
    if (context.mounted) {
      _avisar(context, erro ?? 'Jogo salvo');
    }
  }

  void _abrirDetalhe(BuildContext context, Jogo jogo) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DetalheScreen(
          viewModel: viewModel,
          jogoId: jogo.id,
          catalogo: catalogo,
          fotos: fotos,
        ),
      ),
    );
  }

  Future<void> _remover(BuildContext context, Jogo jogo) async {
    final erro = await viewModel.remover(jogo.id);
    if (erro == null) {
      await fotos?.apagar(viewModel.uid, jogo.id);
    }
    if (context.mounted) {
      _avisar(context, erro ?? 'Jogo removido');
    }
  }

  Future<void> _confirmarSaida(BuildContext context) async {
    final sair = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Os dados salvos neste aparelho para uso offline serão apagados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmar_sair'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (sair == true) {
      await onSair();
    }
  }

  Widget _construirCard(BuildContext context, Jogo jogo) {
    return JogoCard(
      jogo: jogo,
      onAbrir: () => _abrirDetalhe(context, jogo),
      onEditar: () => _abrirFormulario(context, jogo),
      onRemover: () => _remover(context, jogo),
    );
  }

  Widget _construirLista(BuildContext context, List<Jogo> jogos) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        if (restricoes.maxWidth < _larguraMinimaGrade) {
          return ListView.separated(
            padding: _espacamento,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: jogos.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, indice) =>
                _construirCard(context, jogos[indice]),
          );
        }

        final escala = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));

        return GridView.builder(
          padding: _espacamento,
          physics: const AlwaysScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 480,
            mainAxisExtent: 160 * escala,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: jogos.length,
          itemBuilder: (context, indice) =>
              _construirCard(context, jogos[indice]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus Jogos'),
        actions: [
          IconButton(
            key: const Key('botao_sair'),
            tooltip: 'Sair${email == null ? '' : ' ($email)'}',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmarSaida(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final estado = viewModel.estado;
          final conteudo = switch (estado) {
            Carregando() => const EstadoCarregando(
              mensagem: 'Carregando seus jogos...',
            ),
            Erro(:final mensagem) => EstadoErro(
              mensagem: mensagem,
              onTentarNovamente: viewModel.carregar,
            ),
            Vazio() => RefreshIndicator(
              onRefresh: viewModel.carregar,
              child: const CustomScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                slivers: [SliverFillRemaining(child: EstadoVazio())],
              ),
            ),
            Sucesso(:final dados) => RefreshIndicator(
              onRefresh: viewModel.carregar,
              child: _construirLista(context, dados),
            ),
          };

          return Column(
            children: [
              if (viewModel.offline)
                BannerOffline(
                  salvoEm: estado is Sucesso<List<Jogo>>
                      ? estado.salvoEm
                      : null,
                ),
              if (viewModel.ocupado) const LinearProgressIndicator(),
              Expanded(child: conteudo),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Adicionar novo jogo',
        icon: const Icon(Icons.add),
        label: const Text('Novo jogo'),
        onPressed: () => _abrirFormulario(context),
      ),
    );
  }
}
