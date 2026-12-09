# Stingy (Mão de Vaca)

**Meu querido diário de despesas.**

Aplicativo desenvolvido em Flutter para auxiliar no controle de gastos do dia a dia. A proposta é permitir que o usuário registre suas despesas por meio de comandos de voz, como:

> "Gastei 45 reais no almoço com cartão de crédito."

A partir da fala, o aplicativo identifica informações como valor, categoria e forma de pagamento, registrando os dados localmente para facilitar o acompanhamento financeiro.

---

## Equipe

- Francisco José Carvalho Silva de Goés Oliveira
- Reginaldo Silva de Oliveira
- Beatriz da Cruz Bacelar

---

## Funcionalidades

| Funcionalidade | Situação |
|---|---|
| CRUD de despesas | Pronto |
| CRUD de categorias | Pronto |
| Banco de dados local (SQLite) | Pronto |
| Dashboard mensal (total, gráfico por categoria e últimas movimentações) | Pronto |
| Captura de voz em português (pt-BR) | Implementada |
| Extração de valor, categoria e forma de pagamento a partir da fala | Pronto |
| Execução em segundo plano | Implementada |
| Gravação de áudio pela barra de notificações | Implementada |
| Envio de despesas pela notificação, sem abrir o aplicativo | Implementado |
| Dashboard semanal | Pendente |
| Alertas de limite de orçamento | Pendente |

---

## Correções e melhorias implementadas

### Correções de erros

- **Dependência inválida (`material_ui: any`):** Correção das importações em `pubspec.yaml`, `lib/main.dart`, `lib/app.dart` e `lib/core/theme/app_theme.dart`, substituindo referências inválidas por `package:flutter/material.dart`.
- **Restrição de SDK:** Ajuste da restrição de SDK no `pubspec.yaml` de `^3.13.5` para `^3.5.0`.
- **Permissões e configurações Android:** Inclusão das permissões `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MICROPHONE` e `POST_NOTIFICATIONS` no `AndroidManifest.xml`, além da correção de blocos `<queries>` duplicados e do registro do serviço em primeiro plano.
- **Cadastro de despesas sem categoria:** Remoção do bloqueio que impedia salvar despesas quando nenhuma categoria estava cadastrada, permitindo registros com `category_id` nulo.
- **Formatação de valores e datas:** Correção da exibição de valores monetários para o formato brasileiro (R$ 45,00) e datas para um formato mais legível.
- **Rótulos dos formulários:** Ajuste dos títulos de despesas e categorias para diferenciar corretamente os modos de criação e edição.
- **Diálogo de exclusão:** Correção da exibição de descrições vazias, evitando apresentar o texto `null`.

### Modernização da interface

A tela inicial (`DashboardPage`) recebeu melhorias visuais e estruturais:

- Novo cabeçalho minimalista.
- Cartão principal com destaque visual e gradiente sutil.
- Hierarquia tipográfica revisada.
- Botões de ações rápidas modernizados.
- Cartão dedicado à ativação e desativação do modo de execução em segundo plano.

---

## Execução em segundo plano

O aplicativo conta com um serviço nativo Android (`VoiceForegroundService.kt`) que permite continuar utilizando funcionalidades de voz mesmo quando o Stingy está minimizado.

O serviço utiliza `foregroundServiceType="microphone"` e mantém uma notificação persistente na barra de notificações.

### Funcionalidades da notificação

A notificação disponibiliza quatro ações:

| Botão | Função |
|---|---|
| **Gravar** | Inicia a escuta utilizando o `SpeechRecognizer` nativo do Android, mesmo com o aplicativo minimizado. |
| **Parar** | Encerra a captação de áudio e apresenta o texto reconhecido na notificação. |
| **Enviar** | Envia o texto reconhecido ao `ExpenseParser` e registra a despesa no SQLite sem precisar abrir o aplicativo. |
| **Desativar** | Encerra o serviço de execução em segundo plano. |

### Gerenciamento de permissões

O aplicativo utiliza o pacote `permission_handler` para gerenciar as permissões necessárias:

- Acesso ao microfone.
- Exibição de notificações.
- Execução de serviços em primeiro plano.

### Limitações e observações

- **Android 14 ou superior (API 34+):** O serviço de microfone exige que a permissão `RECORD_AUDIO` seja concedida antes de sua inicialização. Esse fluxo é tratado em `BackgroundVoiceService.startService()`.
- **Restrições de fabricantes:** Dispositivos Xiaomi, Samsung e Huawei podem encerrar serviços em segundo plano de maneira agressiva. Para melhorar a continuidade da execução, recomenda-se desativar a otimização de bateria para o Stingy.
- **Aplicativo encerrado manualmente:** Caso o usuário remova o aplicativo da lista de aplicativos recentes, o texto enviado pela notificação permanece armazenado em `SharedPreferences` e é registrado automaticamente no banco de dados quando o Stingy for aberto novamente.

---

## Como executar o aplicativo

### Requisitos

- Flutter instalado e configurado.
- Dart compatível com a restrição de SDK definida no `pubspec.yaml`.
- Android Studio ou VS Code.
- Dispositivo Android físico ou emulador Android.
- Para testar o reconhecimento de voz, recomenda-se um dispositivo com Google Speech Services.

### 1. Preparar o projeto

Abra o terminal na pasta principal do projeto (`stingy2/`) e execute:

```bash
flutter clean
flutter pub get
```

### 2. Conectar o dispositivo

Você pode utilizar:

- Um celular Android com **Depuração USB** habilitada.
- Um emulador Android, preferencialmente com API 34 ou 35.

### 3. Executar o aplicativo

No terminal, execute:

```bash
flutter run
```

### 4. Testar a gravação em segundo plano

Após iniciar o aplicativo:

1. Acesse a tela inicial.
2. Ative a opção **Gravação na notificação**.
3. Conceda as permissões de microfone e notificações solicitadas.
4. Minimize o aplicativo.
5. Abra a barra de notificações.
6. Utilize os botões **Gravar**, **Parar** e **Enviar** para registrar uma despesa sem precisar abrir o aplicativo.

---

## Testes e validação

Para verificar possíveis problemas no código, execute:

### Análise estática

```bash
flutter analyze
```

### Testes automatizados

```bash
flutter test
```

Recomenda-se também testar o reconhecimento de voz e as ações da notificação em um dispositivo Android físico.

---

## Estrutura do projeto

```text
lib/
├── main.dart                  # Ponto de entrada da aplicação
├── app.dart                   # MaterialApp e configuração do tema
├── core/
│   ├── theme/                 # Cores e tema visual
│   └── utils/
│       └── formatters.dart    # Formatação de moedas e datas
├── data/
│   ├── models/                # Expense, Category e CategoryTotal
│   ├── database/              # Abertura do SQLite e criação das tabelas
│   ├── repositories/          # Camada de acesso ao banco de dados
│   └── services/              # Reconhecimento de voz e interpretação de comandos
└── ui/
    ├── home/                  # Abas e barra de navegação
    ├── dashboard/             # Painel e seus componentes
    ├── voice/                 # Confirmação de despesas e avisos de microfone
    ├── expenses/              # Lista e formulário de despesas
    └── categories/            # Lista e formulário de categorias
```

### Organização da arquitetura

O projeto utiliza uma separação entre interface, dados e serviços.

As telas não acessam diretamente o banco de dados. O acesso é realizado por meio dos repositórios, responsáveis pelas operações SQL e pelo retorno de modelos tipados, evitando o uso direto de estruturas genéricas como `Map`.

---

## Tecnologias utilizadas

- **Flutter:** desenvolvimento da interface e estrutura multiplataforma.
- **Dart:** linguagem de programação.
- **SQLite:** armazenamento local das despesas e categorias.
- **SpeechRecognizer (Android):** reconhecimento de voz nativo para execução em segundo plano.
- **Speech to Text:** suporte ao reconhecimento de voz na aplicação.
- **ExpenseParser:** interpretação dos comandos de voz e extração das informações das despesas.
- **Permission Handler:** gerenciamento das permissões do dispositivo.
- **SharedPreferences:** armazenamento temporário de informações pendentes de processamento.

---

## Observações finais

O Stingy busca simplificar o controle financeiro pessoal por meio de uma interface intuitiva, armazenamento local e registro de despesas por voz.

A funcionalidade de execução em segundo plano amplia essa proposta, permitindo registrar gastos diretamente pela barra de notificações, sem a necessidade de abrir o aplicativo a cada nova despesa.