# KiaDynBC — NFMS

Aplicação AL para Microsoft Dynamics 365 Business Central voltada à gestão de frota KINTO. Reúne processos comerciais, contratos, faturamento e operação de veículos, com configuração por país (BR/AR).

## Versão e plataforma

- **App:** KiaDynBC 1.2.1.4 (`app.json`)
- **Business Central:** plataforma e aplicação 29.0; runtime AL 18.0
- **Licença-alvo:** Essential
- **Dependências declaradas:** nenhuma

## Funcionalidades no app

| Área | Funcionalidades disponíveis no código |
|---|---|
| Comercial e pricing | Prospects, cotações e itens; matriz de valor residual (RV); cálculo de custos, impostos, depreciação, fluxo de caixa e indicadores (ROI/IRR); classificação e aprovação de cotações. |
| Contratos | Criação de contrato a partir de cotação aprovada; contrato por veículo, condições versionadas, aditivos, reajustes por índice, avaliação e histórico de alterações. |
| Billing | Geração e aprovação de linhas mensais; faturamento por faturas de venda do BC; créditos de serviço e notas de crédito; produtos financeiros e ajustes de preço. |
| Manutenção | Planos e faixas de manutenção, tickets e linhas de serviço, gestão de pool/saldos, importação de planos e cobrança de serviços adicionais. |
| Multas | Cadastro e gestão de multas, vínculo ao contrato pela data da infração, indicação de condutor, taxas e cobrança via billing, erros de integração e reconciliação de pagamento ao fornecedor. |
| Frota | Inventário de veículos, alterações de status e placa com ledger de movimentações, dispositivos telemáticos e histórico, aging, apólices e snapshots de fechamento mensal. |
| Seguros e atendimento | Cotações e apólices, coberturas, sinistros com eventos e decisão da seguradora; casos de destruição total podem encerrar contrato e gerar settlement. |
| Encerramento | Terminação, pré-encerramento, devolução, checklist e danos, recuperação, substituição de veículo, settlement e fechamento de quilometragem. |
| Remarketing | Configuração de canais e fontes de preço, ofertas, cálculo de preço de venda, registro de venda e custos. |
| Integração e administração | APIs do BC para pricing, cotações, fluxo de caixa, validações, aprovações, billing e contratos; configuração por país, permissões, perfil de pricing, instalação e atualização do app. |

As rotinas existem no app, mas sua operação pode depender de dados de configuração, ações explícitas/Job Queue e serviços externos. A presença de páginas API não significa que conectores de terceiros estejam configurados. D9/contabilidade, emissão fiscal e integrações bancárias/SAP não são fluxos completos fornecidos por este app.

## Estrutura do projeto

```text
app.json                 — identidade, versão, plataforma, runtime e faixas de IDs
src/
  Codeunit/              — motores de negócio, cálculos, integrações e instalação
  Enum/                  — enums e estados dos processos
  Page/                  — páginas de usuário, APIs e páginas de configuração
  PageExt/               — extensões de páginas padrão do Business Central
  PermissionSets/        — conjuntos de permissões
  Profile/               — perfil/Role Center de pricing
  Table/                 — tabelas e ledgers do domínio KINTO
  TableExt/              — extensões de tabelas padrão do Business Central
Translations/            — arquivos XLIFF, incluindo pt-BR e o arquivo gerado
Docs/                    — documentação funcional, técnica e materiais do usuário
```

O código contém **381 arquivos AL**: Codeunit (52), Enum (73), Page (136), PageExt (10), PermissionSets (4), Profile (1), Table (93) e TableExt (12). As pastas `EnumExt`, `Report`, `ReportExt` e `XmlPort` existem, mas atualmente não contêm arquivos AL.

## Documentação

| Documento | Conteúdo |
|---|---|
| [Manual do usuário v7](Docs/kiadynbc-manual-usuario-v7.docx) | Operação e administração do app |
| [Apresentação](Docs/kiadynbc-apresentacao-v1.pptx) | Visão geral da solução |
| [Escopo NFMS](Docs/escopo-kiadynbc-nfms.md) | Domínios funcionais e contexto |
| [Desenho técnico](Docs/desenho-tecnico-kiadynbc-nfms.md) | Modelo de dados, arquitetura e integrações |
| [Fluxo de processo](Docs/fluxo-processo-kiadynbc-nfms.md) | Fluxo comercial, billing e operação |
| [Revisão do app](Docs/revisao-kiadynbc-2026-10-28.md) | Lacunas, configuração e fórmulas identificadas na versão 1.2.0.5 |

## Build e publicação

1. Abra a pasta do projeto no VS Code com a extensão AL instalada.
2. Baixe os símbolos do ambiente Business Central de destino.
3. Compile/publice com **F5** ou gere o pacote AL pela paleta de comandos.
4. Antes de editar traduções, regenere/atualize `Translations/KiaDynBC.g.xlf` pelo build e edite o XLIFF do idioma em `Translations/`.

## Testes

O app de testes E2E e o carregamento de dados de demonstração são mantidos separadamente no repositório [KiaDynBC-Test](https://github.com/RogerioBraz/KiaDynBC-Test). Consulte esse repositório para os cenários e instruções de execução; ele não está incluído nesta árvore.

## Convenções AL

- Objetos e membros em PascalCase; nomes de arquivos no padrão `<NomeDoObjeto>.<Tipo>.al`.
- Novos IDs devem respeitar `idRanges` do [app.json](app.json) e não colidir entre tipos de objeto.
- Defina a No. Series antes do `Insert` quando a lógica de `OnInsert` só atribui uma série vazia.
- As captions dos campos e valores de enum devem acompanhar as traduções.
