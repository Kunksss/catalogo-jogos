import 'package:flutter/material.dart';

import '../core/ui_state.dart';
import '../models/jogo_externo.dart';
import '../viewmodels/busca_viewmodel.dart';
import '../widgets/capa_jogo.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/estados.dart';

/// Pesquisa no serviço Web e devolve o [JogoExterno] escolhido.
class BuscaScreen extends StatefulWidget {
  const BuscaScreen({
    super.key,
    required this.viewModel,
    this.termoInicial = '',
  });

  final BuscaViewModel viewModel;
  final String termoInicial;

  @override
  State<BuscaScreen> createState() => _BuscaScreenState();
}

class _BuscaScreenState extends State<BuscaScreen> {
  late final _termo = TextEditingController(text: widget.termoInicial);

  @override
  void initState() {
    super.initState();
    if (widget.termoInicial.trim().length >= 2) {
      widget.viewModel.buscar(widget.termoInicial);
    }
  }

  @override
  void dispose() {
    _termo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar na internet')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              key: const Key('campo_busca'),
              controller: _termo,
              textInputAction: TextInputAction.search,
              onSubmitted: vm.buscar,
              decoration: InputDecoration(
                labelText: 'Título do jogo',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  key: const Key('botao_buscar'),
                  tooltip: 'Buscar',
                  icon: const Icon(Icons.search),
                  onPressed: () => vm.buscar(_termo.text),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: vm,
              builder: (context, _) => switch (vm.estado) {
                Carregando() => const EstadoCarregando(
                  mensagem: 'Consultando CheapShark...',
                ),
                Erro(:final mensagem) => EstadoErro(
                  mensagem: mensagem,
                  onTentarNovamente: vm.tentarNovamente,
                ),
                Vazio() => EstadoVazio(
                  mensagem: vm.ultimoTermo.isEmpty
                      ? 'Pesquise um jogo'
                      : 'Nenhum resultado para "${vm.ultimoTermo}"',
                  dica: 'Os dados vêm da API pública CheapShark.',
                ),
                Sucesso(:final dados) => ListView.builder(
                  itemCount: dados.length,
                  itemBuilder: (context, i) {
                    final item = dados[i];
                    return ListTile(
                      leading: CapaJogo(url: item.capaUrl, tamanho: 48),
                      title: Text(item.titulo),
                      subtitle: item.precoMinimo == null
                          ? null
                          : Text(
                              'A partir de US\$ '
                              '${item.precoMinimo!.toStringAsFixed(2)}',
                            ),
                      onTap: () => Navigator.of(context).pop(item),
                    );
                  },
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}
