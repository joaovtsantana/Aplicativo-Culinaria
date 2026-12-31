# Recipe Project

Aplicativo Flutter para buscar receitas, criar uma conta local, salvar receitas favoritas e gerenciar o perfil do usuário.

## Funcionalidades

### Autenticação local

- Criação de conta com nome, e-mail e senha.
- Validação do nome, do formato do e-mail e de senha com pelo menos 6 caracteres.
- Login com e-mail e senha.
- E-mails normalizados para letras minúsculas e sem espaços nas extremidades.
- Mensagens para credenciais inválidas e e-mail já cadastrado.
- Senhas armazenadas como hash SHA-256 no SQLite, nunca em texto puro.

### Cache de acesso

- Opção **Remember my access** no login.
- Quando habilitada, a sessão é salva localmente.
- O aplicativo tenta restaurar automaticamente a sessão ao abrir.
- O cache guarda o e-mail e o hash da senha para validar a sessão; a senha original não é salva.
- O botão **Sign out** no perfil remove a sessão lembrada e retorna à tela de login.
- Se a senha for alterada, o hash da sessão é atualizado automaticamente.

### Busca de receitas

- Campo de busca por prato ou ingrediente.
- Busca acionada pelo botão de seta, pelo teclado ou pelo botão de envio do teclado.
- Integração com a API Spoonacular usando o endpoint `complexSearch`.
- Retorno de até 20 resultados por busca.
- Exibição de título e imagem da receita.
- Filtro local por nome entre os resultados carregados.
- Mensagem quando nenhum resultado corresponde ao filtro.
- Cards de busca clicáveis.
- Tela de detalhes com imagem, resumo, ingredientes, tempo, porções e modo de preparo.
- Tela de detalhes responsiva para celular, tablet e desktop.
- Receitas salvas abrem os detalhes completos; favoritos antigos buscam os dados atualizados pela Spoonacular usando o ID da receita.
- Estado de carregamento, resultado vazio e mensagens de erro de API ou conexão.
- Fallback visual com ícone de restaurante quando a receita não possui imagem ou a imagem falha.

### Receitas salvas

- Ícone de marcador em cada card para salvar ou remover uma receita.
- Receitas salvas persistem no banco local mesmo depois de fechar o aplicativo.
- Os favoritos são vinculados ao usuário atual.
- Ícone **Saved recipes** no topo da tela inicial.
- Tela com a lista de receitas salvas, ordenadas da mais recente para a mais antiga.
- Remoção de uma receita diretamente pelo mesmo botão de marcador.
- Estado vazio quando ainda não existem receitas salvas.

### Receitas próprias

- Botão **Create your own recipe** na tela inicial.
- Cadastro de nome, ingredientes e modo de preparo.
- Escolha se a receita será pública ou privada.
- Seleção de imagem na criação e edição da receita.
- Tela de seleção com as opções **Photos / Gallery** e **Documents**.
- Imagens próprias são enviadas ao Storage do Supabase e ficam disponíveis na comunidade.
- Validação dos três campos antes de salvar.
- Tela **My recipes** para consultar as receitas criadas pelo usuário.
- Expansão de cada receita para visualizar ingredientes e modo de preparo.
- Botão de edição em cada receita própria, atualizando a cópia local e a publicação correspondente na comunidade.
- Exclusão de receitas próprias.
- Dados persistidos localmente e vinculados ao usuário atual.
- Ao criar uma receita, ela também é publicada no Supabase para aparecer na comunidade.
- Receitas privadas permanecem em **My recipes** e não aparecem na comunidade.
- Cada receita própria mantém o ID da publicação no Supabase, garantindo que edições atualizem a receita correta.

### Comunidade online

- Tela **Community recipes** para visualizar receitas públicas de todos os usuários.
- Aba **Users** para pesquisar usuários por username e filtrar suas receitas.
- A aba **Users** usa a tabela `public_profiles` do Supabase e não exibe autores antigos sem perfil sincronizado.
- Busca local de receitas da comunidade pelo nome.
- Publicação online usando a API REST do Supabase.
- Leitura pública das receitas marcadas como públicas.
- Atualização em tempo real da comunidade usando Supabase Realtime.
- Salvamento local das receitas da comunidade para consultar depois.
- Tela de receitas comunitárias salvas.
- Avaliação das receitas com notas de 1 a 5 estrelas.
- Média e quantidade de avaliações por receita.
- Comentários públicos nas receitas da comunidade.
- O autor da receita não pode criar comentário próprio; pode apenas responder comentários de terceiros.
- O autor pode editar o nome, ingredientes e modo de preparo da receita publicada.
- O SQLite continua sendo usado como cópia local das receitas do próprio usuário.

### Perfil

- Ícone de perfil no topo da tela inicial.
- Avatar do usuário com upload de foto pelo aplicativo Fotos no macOS.
- Exibição do nome e do e-mail do usuário.
- Username obrigatório e único no cadastro.
- Usernames aleatórios são gerados automaticamente para contas locais antigas.
- Contador de receitas próprias vinculadas ao usuário.
- Lista das receitas criadas pelo usuário dentro do perfil.
- Troca de senha pelo perfil.
- A troca exige a senha atual, uma nova senha com pelo menos 6 caracteres e confirmação da nova senha.
- Mensagens de sucesso e erro durante a troca de senha.
- Opção para sair da conta e limpar o cache de acesso.

## Fluxo principal

1. O aplicativo inicializa o banco SQLite.
2. A tela de autenticação verifica se existe uma sessão lembrada.
3. Se houver uma sessão válida, o usuário é encaminhado diretamente para a busca.
4. Caso contrário, o usuário pode entrar ou criar uma conta.
5. Na tela inicial, o usuário pesquisa receitas pela Spoonacular.
6. Cada resultado pode ser salvo como favorito.
7. Os favoritos podem ser acessados pelo ícone de marcador no topo.
8. O usuário pode criar e consultar suas próprias receitas.
9. O perfil permite alterar a senha ou sair da conta.

## Estrutura do projeto

```text
lib/
├── core/
│   ├── config/app_config.dart       # Configuração da Spoonacular
│   └── theme/app_theme.dart         # Tema visual do aplicativo
├── database/
│   └── local_database.dart           # SQLite e migrações do banco
├── features/
│   ├── auth/presentation/pages/
│   │   └── auth_page.dart            # Login, cadastro e restauração de sessão
│   ├── home/presentation/
│   │   ├── pages/home_page.dart      # Busca de receitas
│   │   ├── pages/create_recipe_page.dart
│   │   ├── pages/my_recipes_page.dart
│   │   ├── pages/public_recipes_page.dart
│   │   ├── pages/edit_public_recipe_page.dart
│   │   ├── pages/recipe_detail_page.dart
│   │   ├── pages/saved_community_recipes_page.dart
│   │   ├── pages/saved_recipes_page.dart
│   │   └── widgets/recipe_card.dart  # Card com ação de salvar
│   └── profile/presentation/pages/
│       └── profile_page.dart         # Perfil, troca de senha e saída
├── models/
│   ├── app_user.dart                 # Modelo de usuário
│   ├── ingredient.dart               # Modelo de ingrediente
│   ├── recipe.dart                   # Modelo de receita da Spoonacular
│   └── user_recipe.dart              # Modelo de receita criada pelo usuário
├── repositories/
│   ├── auth_repository.dart          # Cadastro, login e senha
│   ├── recipe_repository.dart        # Abstração da busca
│   ├── saved_recipe_repository.dart  # CRUD das receitas salvas
│   ├── saved_community_recipe_repository.dart
│   ├── recipe_feedback_repository.dart # Avaliações e comentários online
│   ├── public_recipe_repository.dart  # Publicação e leitura no Supabase
│   └── user_recipe_repository.dart   # CRUD das receitas próprias
├── services/
│   └── spoonacular_service.dart      # Cliente HTTP da Spoonacular
└── main.dart                         # Inicialização do aplicativo
```

## Banco de dados local

O banco é criado em `recipe_project.db` usando `sqflite`. A versão atual é a **6**.

### Tabela `users`

| Campo | Descrição |
| --- | --- |
| `id` | Identificador do usuário |
| `name` | Nome exibido no perfil |
| `email` | E-mail único e normalizado |
| `password_hash` | Hash SHA-256 da senha |
| `created_at` | Data de criação da conta |

### Tabela `auth_session`

Armazena uma única sessão lembrada localmente. Contém o ID do usuário, e-mail e hash da senha para validar a sessão na próxima abertura.

### Tabela `saved_recipes`

| Campo | Descrição |
| --- | --- |
| `user_id` | Usuário proprietário do favorito |
| `recipe_id` | ID da receita na Spoonacular |
| `title` | Título salvo para funcionar offline |
| `image_url` | URL da imagem salva |
| `saved_at` | Data e hora em que foi salva |

`user_id` e `recipe_id` formam a chave primária, impedindo duplicação da mesma receita para o mesmo usuário.

### Tabela `user_recipes`

| Campo | Descrição |
| --- | --- |
| `id` | Identificador da receita própria |
| `user_id` | Usuário proprietário da receita |
| `title` | Nome da receita |
| `ingredients` | Ingredientes informados pelo usuário |
| `instructions` | Modo de preparo informado pelo usuário |
| `created_at` | Data e hora de criação |

### Tabela `saved_community_recipes`

| Campo | Descrição |
| --- | --- |
| `user_id` | Usuário que salvou a receita |
| `public_recipe_id` | ID da receita publicada no Supabase |
| `author_name` | Autor da receita |
| `author_key` | Identificador local do autor |
| `title` | Título da receita |
| `ingredients` | Ingredientes da receita |
| `instructions` | Modo de preparo |
| `saved_at` | Data e hora em que foi salva |

As tabelas `recipe_ratings` e `recipe_comments` ficam no Supabase. O arquivo `supabase_schema.sql` cria essas tabelas, suas chaves estrangeiras, permissões e políticas RLS. Os comentários usam `parent_id` para representar respostas.

## Configuração do Supabase

O aplicativo usa a API REST do Supabase para publicar e listar receitas da comunidade. A URL e a Publishable key ficam em `lib/core/config/app_config.dart` e podem ser substituídas por variáveis de compilação:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://seu-projeto.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sua-chave-publica
```

Para criar a tabela e as políticas de segurança, execute o conteúdo de [`supabase_schema.sql`](./supabase_schema.sql) no **Supabase Dashboard → SQL Editor**.

O aplicativo usa somente a Publishable key. Nunca use uma `sb_secret` ou `service_role` no Flutter.

> A política de publicação atual permite que qualquer cliente com a chave pública envie uma receita informando o nome do autor. Para produção, o ideal é substituir a autenticação local pelo Supabase Auth e usar `auth.uid()` nas políticas RLS.

## Configuração da Spoonacular

O serviço busca a chave nesta ordem:

1. Variável de compilação `SPOONACULAR_API_KEY`.
2. Valor definido em `lib/core/config/app_config.dart`.

Para executar sem deixar a chave no código-fonte, use:

```bash
flutter run --dart-define=SPOONACULAR_API_KEY=SUA_CHAVE
```

Não publique chaves reais em repositórios. A API é usada pelo serviço `SpoonacularService`, que trata timeout, erro de conexão, resposta inválida e erros HTTP.

## Como executar

Pré-requisitos:

- Flutter instalado e configurado.
- Um dispositivo, emulador ou navegador compatível.
- Uma chave da API Spoonacular para realizar buscas.

Comandos:

```bash
flutter pub get
flutter run --dart-define=SPOONACULAR_API_KEY=SUA_CHAVE
```

Para verificar o projeto:

```bash
flutter analyze
flutter test
```

## Dependências principais

- `http`: comunicação com a Spoonacular.
- `crypto`: geração do hash das senhas.
- `sqflite`: banco SQLite em dispositivos móveis.
- `sqflite_common_ffi`: suporte SQLite em desktop.
- `path`: construção do caminho do banco.
- `material_ui` e Material 3: componentes e estilo da interface.

## Limitações atuais

- Os dados são locais ao dispositivo; não existe backend ou sincronização entre dispositivos.
- As receitas salvas armazenam os dados básicos retornados pela busca, não o passo a passo completo da receita.
- As receitas próprias atualmente armazenam texto de ingredientes e preparo, sem foto ou edição posterior.
- A sincronização online depende da tabela e das políticas criadas pelo arquivo `supabase_schema.sql`.
- A publicação usa a autenticação local atual apenas para informar o nome do autor; ainda não há Supabase Auth.
- Não há recuperação de senha por e-mail.
- A sessão lembrada é local e pode ser removida pelo botão **Sign out**.
- A busca depende de internet e de uma chave válida da Spoonacular.
- A autenticação usa SHA-256 local para o protótipo. Em produção, recomenda-se um backend com gerenciamento de identidade, hash adaptativo e armazenamento seguro de credenciais.

## Testes

O projeto possui um teste inicial em `test/widget_test.dart` que verifica a inicialização do widget principal `RecipeApp`.
