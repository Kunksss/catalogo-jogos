/// Falha já traduzida para uma mensagem que pode ir para a tela.
/// Services convertem exceções de rede/Firebase nesta classe para que
/// ViewModels e Views nunca vejam detalhes técnicos (nem dados sensíveis).
class Falha implements Exception {
  const Falha(this.mensagem, {this.semConexao = false});

  final String mensagem;
  final bool semConexao;

  @override
  String toString() => 'Falha($mensagem)';
}
