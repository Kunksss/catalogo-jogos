# Catálogo Pessoal de Jogos — Desenvolvimento Mobile II

Aplicativo Flutter para registrar a coleção pessoal de jogos (título, plataforma,
status, descrição). Cada usuário entra com e-mail e senha (Firebase Auth) e só vê
os próprios jogos, gravados no Cloud Firestore em `users/{uid}/jogos`. O
formulário busca capa e menor preço na API pública **CheapShark**, a lista
continua disponível **offline** (cache local) e a capa pode ser fotografada com a
**câmera** (com permissão em tempo de execução e alternativa pela galeria).

## Arquitetura (MVVM)

```
View (lib/views)  →  ViewModel (lib/viewmodels)  →  Repository (lib/repositories)  →  Service (lib/services)
LoginScreen          AuthViewModel                  AuthRepository                    FirebaseAuthService, CacheService
ListaScreen          ListaViewModel                 JogoRepository                    FirestoreJogosService, CacheService
BuscaScreen          BuscaViewModel                 CatalogoExternoRepository         CheapSharkService (http)
DetalheScreen        FotoViewModel                  —                                 DeviceFotoService (image_picker, permission_handler)
```

Estados de tela: `lib/core/ui_state.dart` (`Carregando`, `Sucesso`, `Vazio`, `Erro`).
Dependências montadas em `lib/main.dart` (`criarDependencias`) e injetadas em `CatalogoJogosApp`.

## Reprodução a partir de um clone limpo

Pré-requisitos: Flutter estável (testado em 3.38.4 / Dart 3.10.3), Android SDK,
Node 20+ e JDK 21 (para o emulador de regras), Firebase CLI e FlutterFire CLI.

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test                                   # unidade + widget

# Firebase (uma vez): gera lib/firebase_options.dart e android/app/google-services.json
dart pub global activate flutterfire_cli
flutterfire configure --project=<seu-projeto> --platforms=android
firebase deploy --only firestore:rules --project <seu-projeto>

# Regras de segurança no emulador (permitida e negada)
cd firestore-tests && npm install && npm test && cd ..

# Integração no emulador/aparelho Android (usa o Firebase real e apaga a conta de teste)
flutter test integration_test -d <id-do-dispositivo>

# Release
flutter build apk --release
flutter build appbundle --release
```

### Assinatura

Crie `android/key.properties` (não versionado) apontando para a keystore:

```
storeFile=upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Sem esse arquivo o release é assinado com a chave de debug, apenas para o clone compilar.

## Privacidade

- A foto da capa é reduzida (1024 px, qualidade 70, sem metadados) e fica só no
  armazenamento privado do app; não vai para o Firestore nem para logs. É apagada
  junto com o jogo ou pelo botão "Remover foto".
- O logout apaga o cache offline daquele usuário.
- Mensagens de erro de login são genéricas (não revelam se o e-mail existe).
