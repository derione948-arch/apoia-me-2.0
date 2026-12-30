# Apoia-me 🇦🇴

Plataforma de crowdfunding em português, com valores em Kwanza (Kz), interface responsiva e estrutura PWA.

## Executar localmente
```bash
npm install
npm run dev
```
Para gerar a versão de produção: `npm run build`.

## Funcionalidades incluídas no protótipo
- Página inicial, pesquisa e filtro pelas 10 categorias.
- Detalhe da campanha e partilha pelo WhatsApp.
- Formulário de criação de vaquinha com estado inicial Em análise.
- Fluxo de doação com dados bancários, comprovativo obrigatório e estado Pendente.
- Painel de administração para aprovar/rejeitar campanhas e doações.
- Cálculo de taxa configurável e líquido do criador.
- Manifesto PWA e service worker.

## Acesso de demonstração
- Administrador: `admin@apoia.me`
- Palavra-passe: `Apoia2026!`

## Aviso importante — protótipo
Esta versão guarda dados no armazenamento local do navegador (localStorage). O login é demonstrativo, os comprovativos não são enviados para um servidor e o painel administrativo não tem autenticação segura. Não utilizar para receber dinheiro real. Antes de produção, integrar Supabase (Auth, Postgres e Storage), implementar políticas RLS, validação de ficheiros, trilha de auditoria e autenticação de administrador no servidor. Os dados bancários são valores de demonstração e devem ser substituídos pelo administrador.

A aprovação de doações é a única ação que incrementa o total angariado; a taxa e o valor líquido são calculados com base nas doações aprovadas.
