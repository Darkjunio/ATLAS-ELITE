# ATLAS — Elite Coaching

Plataforma web SaaS para administradores, personal trainers e alunos. Stack: Next.js 15, React 19, TypeScript, Tailwind, Supabase/PostgreSQL.

## Estado desta entrega

Este pacote contém a base executável do projeto, identidade visual, login Supabase, área autenticada por perfil, painel inicial, cadastro de alunos, cadastro de exercícios e criação inicial de programas, além do esquema SQL com políticas RLS.

**O projeto Supabase ATLAS ELITE já foi criado e o esquema inicial foi aplicado.** O fluxo completo de convite/vinculação de contas de alunos, construtor detalhado de treinos, avaliações, relatórios, cobrança e administração global ainda precisa ser concluído e testado. Não use dados reais de saúde até concluir a revisão de segurança e privacidade.

## 1. Supabase já provisionado

1. O projeto já está criado: `atlas-elite` (região São Paulo, `sa-east-1`).
2. O esquema inicial, as políticas RLS e a biblioteca inicial de exercícios já foram aplicados.
3. Em Authentication > URL Configuration, configure a URL local `http://localhost:3000` e, depois, a URL de produção da Vercel.
4. O `.env.example` já contém a URL e a chave publishable pública deste projeto. Copie-o para `.env.local`:

```env
NEXT_PUBLIC_SUPABASE_URL=https://SEU_PROJETO.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=sb_publishable_lfjSlnX5UzcDJjm62x1OdQ_Ceo3gh3U
```

Nunca coloque `service_role` ou qualquer secret key no frontend ou em variáveis `NEXT_PUBLIC_`. A chave `sb_publishable_` é própria para uso público no cliente.

## 2. Primeiro administrador

1. Crie sua conta de usuário em Supabase > Authentication > Users (ou habilite temporariamente o cadastro por e-mail e registre-se pela API).
2. Depois que o usuário existir, execute no SQL Editor, substituindo o e-mail:

```sql
update public.profiles p
set role = 'admin'
from auth.users u
where p.id = u.id and lower(u.email) = lower('SEU_EMAIL');
```

O papel admin nunca deve ser atribuído por um formulário público.

## 3. Rodar localmente

Requer Node.js 20.9 ou superior.

```bash
npm install
cp .env.example .env.local
# preencher as variáveis do Supabase
npm run dev
```

Abra http://localhost:3000.

## 4. Publicar na Vercel

1. Envie este repositório para um repositório Git privado.
2. Na Vercel, importe o repositório.
3. Adicione `NEXT_PUBLIC_SUPABASE_URL` e `NEXT_PUBLIC_SUPABASE_ANON_KEY` nas Environment Variables para Production, Preview e Development.
4. Faça o deploy.
5. Adicione o domínio de produção em Supabase > Authentication > URL Configuration e configure Redirect URLs.
6. Teste login, logout, isolamento de perfis e RLS com contas separadas antes de liberar acesso.

## Papéis e dados

- `admin`: administração global; conceder manualmente por SQL.
- `personal`: profissional; acesso aos próprios alunos e exercícios privados.
- `student`: aluno; acesso aos próprios treinos e registros.

A migration contém tabelas e políticas RLS iniciais. Faça uma auditoria independente das políticas antes de produção, especialmente para dados de avaliação física e qualquer informação de saúde.

## Scripts

- `npm run dev`: desenvolvimento
- `npm run build`: build de produção
- `npm run start`: servidor de produção
- `npm run typecheck`: verificação TypeScript

## Próximas entregas necessárias

1. Cadastro/convite seguro de profissionais e alunos e vínculo `students.user_id`.
2. Organização e memberships criadas no onboarding.
3. Construtor completo de treino com dias, exercícios, séries, repetições, carga, descanso e publicação.
4. Painel do aluno com execução de sessão e histórico.
5. Avaliações e medidas com relatórios PDF.
6. Administração global de profissionais, alunos, planos e auditoria.
7. Integração de pagamentos com provedor real e webhooks.
8. Conteúdo licenciado de biblioteca de exercícios, mídia e importação em massa.
9. Testes automatizados e auditoria de segurança/RLS.

## Vincular um aluno a uma conta

O vínculo de aluno com login (`students.user_id`) está previsto no banco. Nesta primeira entrega, a criação segura de convites e contas de alunos ainda não está automatizada. Para teste controlado, crie o usuário em Authentication > Users e vincule o UUID:

```sql
update public.students s
set user_id = 'UUID_DO_USUARIO_AUTH'
where s.id = 'UUID_DO_REGISTRO_DO_ALUNO';

update public.profiles
set role = 'student'
where id = 'UUID_DO_USUARIO_AUTH';
```

Faça isso somente em ambiente de teste e confirme que o aluno está associado ao registro correto. O fluxo de convite automatizado será necessário antes de disponibilizar a plataforma comercialmente.

## Cadastro de profissionais

A rota `/cadastro` permite que um profissional crie conta por e-mail/senha. O trigger cria um perfil `personal`, uma organização privada e a membership inicial. Configure confirmação de e-mail e URLs de redirecionamento no Supabase Auth. O cadastro público não pode criar administradores.
