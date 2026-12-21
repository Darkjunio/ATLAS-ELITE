# ATLAS ELITE — Plataforma de treinamento

Aplicação web para gestão de personal trainers e alunos, construída com Next.js App Router, React, TypeScript, Tailwind CSS e Supabase Auth/Postgres.

## O que está implementado

- Login por e-mail e senha, cadastro de profissionais, confirmação de e-mail, recuperação e redefinição de senha.
- Perfis separados: administrador, personal trainer e aluno.
- Provisionamento automático de workspace privado para cada profissional.
- Cadastro e gestão de alunos, com convite individual de uso único e validade de 14 dias para vincular a conta do aluno.
- Biblioteca global inicial e biblioteca privada de exercícios.
- Construtor de treinos com divisão por dias, seleção de exercícios, séries, repetições, descanso, carga, cadência, método e observações.
- Publicação e arquivamento de programas.
- Área do aluno com treinos publicados e registro de séries e sessões.
- Avaliações físicas com peso, altura, percentual de gordura e observações.
- Relatórios operacionais e exportação CSV de avaliações.
- Administração de perfis e permissões, auditoria, cadastro de planos e gestão manual de assinaturas.
- Central de privacidade com registro de consentimentos e solicitações de acesso, exportação, correção e exclusão de dados.
- Biblioteca global inicial com 31 exercícios e instruções textuais editoriais.
- Políticas RLS no banco para separar os dados por usuário/organização.

## Projeto Supabase conectado

O projeto `atlas-elite` já foi provisionado na região São Paulo (`sa-east-1`), com 22 tabelas públicas, RLS habilitado em todas elas e 31 exercícios globais iniciais. A auditoria do Supabase não reporta alertas de segurança ou saúde. Os privilégios diretos dos papéis de API também foram reduzidos: sessões anônimas não têm acesso direto às tabelas da aplicação e operações administrativas de tabela foram removidas do papel autenticado. A revisão de desempenho identificou chaves estrangeiras sem índice; a migration `015` adiciona os índices correspondentes. Como o banco ainda tem pouco uso, o advisor também marca índices recém-criados como “não utilizados”; isso é esperado até que existam consultas reais suficientes.

- Project ref: `xdejjgfvmystxtxyvugg`
- URL: `https://xdejjgfvmystxtxyvugg.supabase.co`
- A chave `sb_publishable_...` abaixo é pública e própria para o frontend. Nunca adicione `service_role` ou secret keys ao repositório.

## Configuração local e Vercel

1. Use Node.js 22 ou superior.
2. Copie `.env.example` para `.env.local`.
3. Instale dependências com `npm install`.
4. Execute `npm run dev` para desenvolvimento ou `npm run build` para validar produção.
5. Na Vercel, importe o repositório e configure as duas variáveis abaixo em Production, Preview e Development.

```env
NEXT_PUBLIC_SUPABASE_URL=https://xdejjgfvmystxtxyvugg.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=sb_publishable_lfjSlnX5UzcDJjm62x1OdQ_Ceo3gh3U
```

Depois do deploy, no Supabase Dashboard, abra Authentication → URL Configuration e configure:

- Site URL: URL principal do deploy Vercel.
- Redirect URLs: `http://localhost:3000/**` e a URL de produção, incluindo `https://SEU-DOMINIO/**` quando houver domínio próprio.

Confirmação de e-mail deve permanecer habilitada em produção. Ajuste o template de confirmação para usar a URL pública do site.

## Primeiro administrador da plataforma

O primeiro administrador é uma operação deliberadamente manual: nenhum cadastro público pode conceder a si mesmo privilégios administrativos.

1. Crie sua conta profissional pela rota `/cadastro` e confirme o e-mail.
2. Entre uma vez para garantir que o perfil foi provisionado.
3. No Supabase Dashboard → SQL Editor, execute o comando abaixo substituindo o e-mail pelo e-mail usado na conta proprietária:

```sql
update public.profiles p
set role = 'admin'
from auth.users u
where p.id = u.id
  and lower(u.email) = lower('SEU-EMAIL-DE-ADMINISTRADOR');
```

4. Saia e entre novamente para atualizar as permissões da sessão.

Não publique o painel administrativo antes de concluir esta etapa e proteger a conta proprietária com senha forte e MFA.

## Fluxo de convite do aluno

1. O personal cadastra o aluno na área Alunos.
2. Clica em **Gerar convite**. O código é copiado para a área de transferência.
3. Envia o código ao aluno por canal privado.
4. O aluno acessa `/cadastro-aluno`, cria a conta e informa o código.
5. Se a confirmação de e-mail estiver ativa, o aluno confirma o endereço e volta à mesma página, escolhe **Já confirmei**, entra com e-mail/senha e conclui o vínculo.

Os códigos aleatórios de 24 caracteres são armazenados como hash SHA-256 no banco, expiram em 14 dias e só podem ser usados uma vez. Uma conta profissional que já gerencia alunos não pode ser convertida em aluno pelo convite, evitando perda acidental do workspace.

## Estrutura do banco

As migrations versionadas (001–018) estão em `supabase/migrations`. Os arquivos `001–014` formam uma sequência consolidada para reproduzir o schema e as regras atuais em um projeto Supabase novo. O banco conectado já tinha 17 revisões históricas aplicadas (algumas etapas intermediárias foram consolidadas nos arquivos locais); as migrations `015_index_foreign_keys`, `016_restrict_api_database_privileges`, `017_restrict_sensitive_updates_and_relations` e `018_default_deny_unneeded_updates` foram aplicadas também ao banco conectado, totalizando 21 revisões registradas. Em um projeto novo, execute `001–018` em ordem. No projeto conectado atual, não execute novamente as migrations iniciais.

Tabelas centrais: `profiles`, `organizations`, `memberships`, `students` (inclui confirmação de consentimento), `student_invites`, `privacy_consents`, `privacy_requests`, `exercises`, `exercise_media`, `exercise_variations`, `workouts`, `workout_days`, `workout_exercises`, `workout_sessions`, `exercise_sets`, `assessments`, `measurements`, `plans`, `subscriptions`, `payments`, `notifications` e `audit_logs`.

Todas as tabelas públicas têm RLS habilitado. As chaves secretas do Supabase nunca são necessárias no cliente.

## Limites de integração

- Cadastro e gestão de planos e leitura de assinaturas estão implementados. Cobrança recorrente real ainda depende da escolha e credenciais de um gateway (por exemplo, Stripe ou Mercado Pago); o app não finge processar pagamentos.
- A biblioteca inicial contém conteúdo textual editorial próprio. Mídias de exercícios devem ser adicionadas somente com direitos de uso/licença confirmados.
- O app registra medidas físicas e exige consentimento explícito para o vínculo do aluno, prescrição e avaliações. O workspace inclui histórico de consentimentos e central de solicitações LGPD. Antes de disponibilizar ao público, o operador ainda deve preencher a identificação legal e o canal de contato do controlador na Política de Privacidade e revisar os termos com assessoria jurídica.

## Validação técnica atual

- Supabase: 22/22 tabelas públicas com RLS habilitado; zero chaves estrangeiras sem índice; zero privilégios diretos em tabelas para `anon`; zero permissões `TRUNCATE`, `REFERENCES`, `TRIGGER` ou `MAINTAIN` para `authenticated`; nenhuma permissão de `UPDATE` em nível de tabela para o papel autenticado, com atualizações concedidas somente nas colunas necessárias; sessões e séries são verificadas para pertencer ao mesmo treino/aluno.
- Código: análise sintática de todos os 17 arquivos TypeScript/TSX/MJS sem erros; verificação estática auxiliar sem inconsistências detectadas.
- Build Next.js de produção e lint ESLint ainda precisam ser executados em um ambiente com as dependências instaladas. O ambiente de desenvolvimento usado para preparar este pacote não consegue resolver o registro npm, então `next build` não pôde ser concluído aqui.

## Scripts

- `npm run dev` — servidor local.
- `npm run build` — build de produção.
- `npm run start` — servidor de produção.
- `npm run lint` — análise ESLint.
- `npm run typecheck` — verificação TypeScript.

## Estrutura

```text
app/
  cadastro/          cadastro de profissionais
  cadastro-aluno/    ativação de convite de aluno
  recuperar-senha/   solicitação de recuperação
  redefinir-senha/   definição de nova senha
  workspace/         aplicação autenticada
components/
  workspace.tsx      painel e fluxos de trabalho
lib/
  supabase.ts        cliente Supabase
supabase/migrations/ schema, segurança e evolução do banco
```
