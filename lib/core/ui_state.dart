/// Estados observáveis de uma tela. A View só decide *como* desenhar cada
/// um; *quando* mudar de estado é responsabilidade do ViewModel.
sealed class UiState<T> {
  const UiState();
}

class Carregando<T> extends UiState<T> {
  const Carregando();
}

class Sucesso<T> extends UiState<T> {
  const Sucesso(this.dados, {this.origem = OrigemDados.remoto, this.salvoEm});

  final T dados;
  final OrigemDados origem;

  /// Momento em que o cache foi gravado (quando [origem] é cache).
  final DateTime? salvoEm;
}

class Vazio<T> extends UiState<T> {
  const Vazio({this.origem = OrigemDados.remoto});

  final OrigemDados origem;
}

class Erro<T> extends UiState<T> {
  const Erro(this.mensagem);

  final String mensagem;
}

enum OrigemDados { remoto, cache }
