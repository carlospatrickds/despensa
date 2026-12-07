# Despensa — Controle inteligente de compras e estoque (MVP 0.1)

## O que já está implementado
- PWA responsiva com navegação por módulos.
- Importação de arquivos PDF/imagem e captura por câmera do celular.
- Cadastro de produtos com unidade-base, conteúdo por embalagem e estoque mínimo.
- Registro manual de compras com entrada automática no estoque.
- Registro de consumo, perda e ajuste.
- Saldo calculado pela soma das movimentações (não sobrescreve o histórico).
- Painel, relatórios mensais/trimestrais/anuais e exportação CSV.
- Campos de configuração Supabase e endpoint de IA.
- Esquema SQL inicial com tabelas e RLS.
- Edge Function de exemplo para análise de imagens por IA.

## Limitações conhecidas desta entrega
1. O frontend opera em modo local (localStorage) até a conexão real com Supabase ser implementada e configurada.
2. O upload de PDF é reconhecido pela interface, mas a extração automática de PDF ainda precisa de pipeline de renderização/OCR.
3. A função de IA é um esqueleto para imagens; precisa ser implantada e testada no projeto Supabase. A resposta da IA ainda não é convertida automaticamente em itens da compra nesta versão.
4. A aplicação não possui autenticação/tela de residência nesta primeira entrega.
5. Conversões são controladas por unidade compatível; o cadastro deve usar unidade-base coerente. Não misture massa e volume sem densidade específica.
6. A soma de compras no dashboard é baseada nos valores totais das notas; o relatório por segmento usa os totais dos itens lançados.

## Como testar localmente
PWA/service worker exige origem HTTP/HTTPS. Na pasta do projeto, com Python instalado:
```bash
python -m http.server 8000
```
Abra `http://localhost:8000`. Para testar no celular, publique em hospedagem HTTPS ou use um túnel seguro na mesma rede.

## Instalação como PWA
Publique os arquivos `index.html`, `styles.css`, `app.js`, `manifest.webmanifest` e `sw.js` em HTTPS. No Android, use o menu do navegador > Instalar aplicativo/Adicionar à tela inicial.

## Configurar Supabase
1. Crie um projeto Supabase.
2. Abra SQL Editor e execute `supabase/schema.sql`.
3. Configure autenticação e o fluxo seguro de criação de residência/membros.
4. Configure URL e chave pública no menu Conexões do app.
5. **A sincronização de dados ainda não está ligada nesta versão**: o schema está preparado, mas é necessário implementar o adaptador de persistência/autenticação antes de usar como base compartilhada.

## Configurar IA
1. Implante a função `supabase/functions/analisar-nota`.
2. Configure `OPENAI_API_KEY` como secret da Edge Function.
3. Informe o endpoint da função em Conexões.
4. Nesta etapa a função analisa imagens. Para PDF, adicionar conversão de páginas em imagens/OCR e controle de tamanho.
5. A análise deve sempre ser revisada pelo usuário antes de virar compra/estoque.

## Próximas etapas recomendadas
- Autenticação Supabase e múltiplos membros da residência.
- Sincronização real de produtos, compras e movimentos.
- Tela de revisão das sugestões da IA e associação com catálogo.
- Extração de PDF multipágina e OCR com fallback.
- Armazenamento seguro de documentos originais.
- Lotes e validade por lote; previsão de duração do estoque.
- Preço médio e comparação por kg/L/unidade.


## Identidade visual
A interface utiliza amarelo, preto, cinza e azul índigo, conforme identidade visual definida para o projeto.
