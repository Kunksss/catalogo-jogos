import 'dart:io';

import 'package:flutter/material.dart';

/// Mostra, nesta ordem de prioridade: foto local, capa da internet ou ícone.
class CapaJogo extends StatelessWidget {
  const CapaJogo({
    super.key,
    this.caminhoLocal,
    this.url,
    this.versao = 0,
    this.tamanho = 56,
  });

  final String? caminhoLocal;
  final String? url;
  final int versao;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final reserva = Container(
      width: tamanho,
      height: tamanho,
      color: tema.colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.sports_esports_outlined,
        color: tema.colorScheme.outline,
        size: tamanho / 2,
      ),
    );

    Widget imagem;
    if (caminhoLocal != null) {
      imagem = Image.file(
        File(caminhoLocal!),
        key: ValueKey('$caminhoLocal#$versao'),
        width: tamanho,
        height: tamanho,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => reserva,
      );
    } else if (url != null) {
      imagem = Image.network(
        url!,
        width: tamanho,
        height: tamanho,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => reserva,
      );
    } else {
      imagem = reserva;
    }

    return ExcludeSemantics(
      child: ClipRRect(borderRadius: BorderRadius.circular(8), child: imagem),
    );
  }
}
