# 🛡️ Botão de Pânico & Central SOS (`projeto_tg`)

Sistema integrado de **segurança pessoal e socorro emergencial**, desenvolvido como **Trabalho de Graduação (TG)**, voltado à proteção de usuárias em situação de vulnerabilidade e violência doméstica.

O projeto é composto por duas aplicações sincronizadas em tempo real via **Google Firebase**:
1. **Aplicativo Mobile (Flutter / Android):** ferramenta discreta de pedido de socorro com recursos anti-coação, modo disfarce (calculadora) e envio de localização GPS.
2. **Central SOS — Painel de Monitoramento (Web):** dashboard administrativo para acompanhamento de ocorrências, cadastro de cidadãs, histórico técnico e georreferenciamento em mapa interativo.

---

## ✨ Funcionalidades Principais

### 📱 Aplicativo Mobile (`lib/`)
* **Botão S.O.S. com Contagem Regressiva:** dispara o pedido de socorro após uma contagem de 10 segundos, evitando acionamentos acidentais.
* **Mecanismo Anti-Coação (*Falso Cancelamento*):**
  * **Toque rápido em "Cancelar":** fecha o alerta na tela e exibe uma mensagem de cancelamento para despistar um possível agressor, porém **mantém o envio do socorro em segundo plano** e registra o evento como *"Falso Cancelar"* (suspeita de coação) no painel.
  * **Pressionar e segurar em "Cancelar":** efetua o cancelamento real e aborta o disparo, registrando *"Cancelamento Real"*.
* **Modo Disfarce (Calculadora + Troca Dinâmica de Ícone):**
  * Transforma o aplicativo em uma **Calculadora** funcional, alterando também o **nome e o ícone** na tela inicial do Android por meio de `activity-alias` nativo em Kotlin.
  * Para revelar o aplicativo de segurança, basta digitar a senha de 3 dígitos configurada (ou o código universal de emergência `999`) e pressionar `=`.
  * Exibe aviso de confirmação explicando a reinicialização do app ao alternar o modo, com opção *"Não mostrar este aviso novamente"*.
* **Sirene de Pânico Protegida por Senha:**
  * Eleva o volume de mídia do dispositivo automaticamente para **100%** e reproduz um alarme sonoro contínuo em loop.
  * Pode ser acionada manualmente ou configurada para disparar automaticamente junto ao S.O.S. (exceto em casos de falso cancelamento, preservando o modo furtivo).
  * Exige a senha do modo disfarce (ou `999`) para ser silenciada, impedindo desativação fácil por terceiros.
* **Envio Multicanal com Georreferenciamento (GPS):**
  * Captura automaticamente a latitude e longitude atual e gera um link direto do Google Maps.
  * Suporta envio pelos canais configuráveis pela usuária: **WhatsApp**, **SMS/RCS**, **SMS Nativo Silencioso**, **E-mail automático** (via Google Apps Script) e estrutura preparada para **Cloud SMS**.
* **Rede de Contatos de Emergência:** cadastro e gerenciamento de até **5 contatos confiáveis** (nome, telefone, relação e e-mail).
* **Perfil e Configurações:** edição de telefone, foto de perfil armazenada em Base64 no Firestore, escolha do método preferido de disparo e tutorial interativo de uso.

---

### 🖥️ Central SOS — Painel dos Órgãos Parceiros (`web/dashboard/`)
Aplicação web em formato SPA (*Single Page Application*) conectada ao Cloud Firestore em tempo real:
* **Painel de Ocorrências:** contadores e listagem filtrável por período (*Hoje, 7 dias, Mês, Ano, Tudo*) separando S.O.S. emitidos, suspeitas de coação (*Falso Cancelar*) e cancelamentos reais.
* **Cidadãos:** visualização dos cadastros e respectivos contatos de emergência.
* **Histórico Técnico:** registro detalhado de todos os eventos, horários, métodos de disparo e links de localização.
* **Mapa de Ocorrências:** plotagem geográfica das coordenadas recebidas utilizando **Leaflet**.

---

## 🛠️ Tecnologias Utilizadas

| Camada | Tecnologias / Pacotes |
| :--- | :--- |
| **Mobile (Flutter / Dart)** | Flutter SDK (`^3.10.7`), `provider`, `geolocator`, `permission_handler`, `shared_preferences`, `url_launcher`, `http`, `telephony`, `audioplayers`, `volume_controller`, `image_picker`, `flutter_launcher_icons` |
| **Nativo (Android / Kotlin)** | `MethodChannel` (`com.nivl.tg/disguise` e `com.nivl.tg/sms`), `PackageManager` (`activity-alias` para troca de ícone), `SmsManager` |
| **Backend & Banco de Dados** | Firebase Authentication, Cloud Firestore, Firebase Storage |
| **Dashboard Web** | HTML5, CSS3, Bootstrap 5, Bootstrap Icons, JavaScript (ES6+), Firebase JS SDK v8, Leaflet.js |

---

## 📂 Estrutura do Projeto

```text
projeto_tg/
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml                  # Permissões e activity-alias (Disfarce)
│       ├── kotlin/com/nivl/tg/MainActivity.kt   # MethodChannels (troca de ícone e SMS nativo)
│       └── res/                                 # Recursos nativos, strings e ícones (mipmap-*)
├── assets/
│   └── icon/
│       ├── icone_app.png                        # Ícone oficial (Botão de Pânico)
│       └── icone_calculadora.png                # Ícone do modo disfarce (Calculadora)
├── lib/
│   ├── main.dart                                # Ponto de entrada, tema e roteamento inicial
│   ├── services/
│   │   └── auth_service.dart                    # Integração com Firebase Auth e Firestore
│   ├── screens/
│   │   ├── login_screen.dart                    # Tela de login
│   │   ├── register_screen.dart                 # Tela de cadastro
│   │   ├── main_screen.dart                     # Navegação principal e diálogo de boas-vindas
│   │   ├── calculator_screen.dart               # Tela do modo disfarce (Calculadora)
│   │   ├── account_settings_screen.dart         # Configurações (Disfarce, Senha, Sirene, Canal SOS)
│   │   └── tabs/
│   │       ├── home_tab.dart                    # Botão SOS, contagem, falso cancelar e sirene
│   │       ├── contacts_tab.dart                # Gerenciamento de contatos de emergência
│   │       └── profile_tab.dart                 # Dados do perfil e foto
│   └── utils/
│       └── tutorial_utils.dart                  # Modal explicativo de funcionamento
├── web/
│   └── dashboard/
│       ├── index.html                           # Shell principal da Central SOS
│       ├── css/style.css                        # Estilização do painel
│       ├── js/
│       │   ├── firebase-config.js               # Configuração do Firebase Web
│       │   └── main.js                          # Roteamento SPA dos módulos
│       └── pages/
│           ├── dashboard.html                   # Painel de Ocorrências
│           ├── cidadaos.html                    # Gestão de Cidadãs
│           ├── alertas.html                     # Histórico Técnico
│           └── mapa.html                        # Mapa de Ocorrências (Leaflet)
├── flutter_launcher_icons_calculator.yaml       # Configuração do ícone alternativo (Calculadora)
└── pubspec.yaml                                 # Dependências e configuração do ícone principal
```

---

## 🗄️ Estrutura de Dados no Cloud Firestore

* **Coleção `users/{uid}`:** armazena dados cadastrais (`name`, `email`, `phone`, `photoBase64`, `preferredMethod`) e o array `contacts` (contatos de emergência).
* **Coleção `alerts_history/{docId}`:** armazena cada evento emitido (`userId`, `userName`, `type` — *Alerta Emitido*, *Falso Cancelar* ou *Cancelamento Real* —, `method`, `locationLink` e `timestamp`).

---

## 🚀 Como Executar o Projeto

### Pré-requisitos
* [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado e configurado (`Dart ^3.10.7`)
* Android Studio / SDK do Android (API 36 / minSdk 24)
* Conta/projeto configurado no Firebase com o arquivo `android/app/google-services.json`

### 1. Executar o Aplicativo Mobile
Na raiz do projeto (`projeto_tg/`):

```bash
# Instalar as dependências
flutter pub get

# Executar em dispositivo físico ou emulador Android
flutter run
```

> **Nota sobre o Modo Disfarce no Android:** ao alternar o ícone do aplicativo, o sistema operacional encerra o processo atual para recarregar os componentes do launcher. Se o app estiver rodando via `flutter run` (modo debug) com o disfarce ativado e você tentar iniciar novamente pelo Android Studio, desative o disfarce ou desinstale o build antigo (`adb uninstall com.nivl.tg`) para restaurar o ponto de entrada padrão `MainActivity`.

### 2. Atualizar os Ícones do Aplicativo (Opcional)
Caso substitua as imagens em `assets/icon/`, execute ambos os comandos **a partir da raiz do projeto**:

```bash
# Gera o ícone principal (Botão de Pânico)
dart run flutter_launcher_icons

# Gera o ícone alternativo (Calculadora)
dart run flutter_launcher_icons -f flutter_launcher_icons_calculator.yaml
```

### 3. Executar a Central SOS (Dashboard Web)
Como o dashboard carrega seus módulos dinamicamente via `fetch()`, é necessário servi-lo por meio de um servidor HTTP local (evitando bloqueios de CORS do protocolo `file://`).

Exemplo usando Python ou VS Code Live Server na pasta `web/dashboard`:

```bash
cd web/dashboard
python -m http.server 8000
```
Depois, acesse no navegador: `http://localhost:8000`

---

## 🔮 Trabalhos Futuros

* Validação do protótipo com o público-alvo em conjunto com serviços da rede de proteção, observados os cuidados éticos;
* Criação de componente voltado à saúde (compartilhamento do histórico de acionamentos mediante consentimento da usuária para subsidiar identificação da violência e notificação);
* Apagamento automático das mensagens de alerta enviadas no aparelho da usuária;
* Confirmação de recebimento/socorro por parte do contato confiável;
* Desenvolvimento e adaptação completa para iOS;
* Integração institucional direta com serviços oficiais de emergência;
* Captura automática de evidências (áudio/foto) e acionamento por comando de voz;
* Ampliação de conteúdos informativos de apoio (orientações sobre direitos e medidas protetivas);
* Implementação de autenticação por biometria aliada à verificação de CPF no cadastro, reforçando a segurança no acesso, prevenindo cadastros indevidos e assegurando o uso exclusivo pelo público-alvo feminino, em conformidade com a **LGPD**.

---

## 📄 Licença

Projeto desenvolvido para fins acadêmicos (Trabalho de Graduação).
