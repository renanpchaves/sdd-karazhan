# Fontes — 004-revisor-ui

Pesquisa feita em 2026-12-08. Os números `[Fn]` são citados no `principios-ui.md` e na `spec.md`. A prioridade foi a fonte primária (W3C, órgão de governo, autor do método, documentação oficial); fonte secundária aparece só quando não havia primária e vem marcada como tal.

## Skills instaladas (base do papel)

- [S1] impeccable 4.9.0: `~/.claude/skills/impeccable/SKILL.md`. Lidos por inteiro: `SKILL.md`, `reference/craft-floor.md`, `reference/critique.md`, `reference/audit.md`, `reference/polish.md`, `reference/operate.md`, `reference/clarify.md`, `reference/harden.md` (parte de i18n e texto), `reference/component-review.md`, `reference/animate.md` (tempo e acessibilidade). Os demais 40 arquivos de referência (build, live, generate, hooks, document etc.) foram lidos só pelos títulos de seção: tratam de construir, não de revisar.
- [S2] design-taste-frontend: `~/.claude/skills/design-taste-frontend/SKILL.md`. Lidos por inteiro: seções 0 a 4, 5.D, 6, 9, 11 e 14 do `SKILL.md`; `references/critique.md`; `references/tells.md`; `references/app-screens.md` §11, §13 e §14; `references/copy.md` §6 e §7. Os demais (`motion.md`, `imagery.md`, `research.md`, `scenes.md`, `layout.md`, `type.md`, `colour.md`) foram lidos pelos títulos.
- [S3] frontend-design (plugin oficial `claude-plugins-official/frontend-design` 1.1.1): `skills/frontend-design/SKILL.md`, lido por inteiro. A cópia sincronizada em `~/.claude/skills/synced/*/frontend-design/SKILL.md` difere só na redação de quatro parágrafos (mesmas regras).

## Acessibilidade e lei

- [F1] W3C. *Web Content Accessibility Guidelines (WCAG) 2.2*, Recomendação de 2023-10-05. https://www.w3.org/TR/WCAG22/
- [F2] W3C WAI. *What's New in WCAG 2.2*. https://www.w3.org/WAI/standards-guidelines/wcag/new-in-22/
- [F3] W3C WAI. *WCAG 2 FAQ* (atualização de definições de dez/2024). https://www.w3.org/WAI/standards-guidelines/wcag/faq/
- [F4] W3C. *WCAG 3.0 Working Draft*, 2026-09-10 (todos os requisitos em status "developing"; não é norma). https://www.w3.org/TR/wcag-3.0/ e https://www.w3.org/WAI/news/2026-09-10/wcag3/
- [F5] W3C WAI. *Understanding 1.4.10 Reflow*. https://www.w3.org/WAI/WCAG21/Understanding/reflow.html
- [F6] W3C WAI. *How to Meet WCAG (Quick Reference)*, inclui 1.4.12 Text Spacing. https://www.w3.org/WAI/WCAG22/quickref/
- [F7] W3C WAI. *ARIA Authoring Practices Guide — Read Me First* ("No ARIA is better than bad ARIA"). https://www.w3.org/WAI/ARIA/apg/practices/read-me-first/
- [F8] ETSI. *EN 301 549 V4.1.1 (2026-09)*, adota a WCAG 2.2. https://www.etsi.org/deliver/etsi_en/301500_301599/301549/04.01.01_60/en_301549v040101p.pdf
- [F9] AccessibleEU (Comissão Europeia). *The European accessibility standard EN 301 549 has been updated*, 2026-09-07: até a citação no Jornal Oficial, a referência harmonizada continua a V3.2.1 (WCAG 2.1 AA). https://accessible-eu-centre.ec.europa.eu/content-corner/news/european-accessibility-standard-en-301-549-has-been-updated-2026-09-07_en
- [F10] Federal Register (EUA, DOJ). *Extension of Compliance Dates… ADA Title II web rule*, 2026-04-20: WCAG 2.1 AA, prazos movidos para 2027-04-26 e 2028-04-26. https://www.federalregister.gov/documents/2026/04/20/2026-07663/extension-of-compliance-dates-for-nondiscrimination-on-the-basis-of-disability-accessibility-of-web
- [F11] ABNT. *NBR 17225:2025 — Acessibilidade em conteúdo e aplicações web — Requisitos* (baseada na WCAG 2.2). Registro na Biblioteca Digital da Anvisa: https://bibliotecadigital.anvisa.gov.br/jspui/handle/anvisa/20335 . Apresentação do NIC.br (Reinaldo Ferraz): https://bibliotecadigital.acervo.nic.br/server/api/core/bitstreams/0d05e045-b9d6-4773-84c1-589ee6f8948c/content
- [F12] APCA (proposta de contraste perceptual, não é norma W3C). https://git.apcacontrast.com/documentation/WhyAPCA
- [F13] GOV.UK Service Manual. *Testing with assistive technologies*. https://www.gov.uk/service-manual/technology/testing-with-assistive-technologies
- [F14] Deque. *Automated Testing Identifies 57% of Digital Accessibility Issues* (medido por volume de problemas; por critério, 20–30%). https://www.deque.com/blog/automated-testing-study-identifies-57-percent-of-digital-accessibility-issues/ e https://github.com/dequelabs/axe-core
- [F15] MDN. *prefers-reduced-motion*. https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@media/prefers-reduced-motion

## Usabilidade, hierarquia, estados

- [F16] Nielsen, J. *10 Usability Heuristics for User Interface Design*, NN/g (1994, revisto em 2020). https://www.nngroup.com/articles/ten-usability-heuristics/
- [F17] NN/g. *Visual Hierarchy in UX: Definition* (cor/contraste, escala, agrupamento; até 3 tamanhos; teste do olho semicerrado). https://www.nngroup.com/articles/visual-hierarchy-ux-definition/
- [F18] NN/g. *Error-Message Guidelines* e *An Error Messages Scoring Rubric*. https://www.nngroup.com/articles/error-message-guidelines/ · https://www.nngroup.com/articles/error-messages-scoring-rubric/
- [F19] NN/g. *Designing Empty States in Complex Applications: 3 Guidelines* (Kaplan, 2021). https://www.nngroup.com/articles/empty-state-interface-design/
- [F20] Nielsen, J. *Response Times: The 3 Important Limits* (0,1 s, 1 s, 10 s). https://www.nngroup.com/articles/response-times-3-important-limits/
- [F21] NN/g. *Skeleton Screens 101* e *Progress Indicators Make a Slow System Less Insufferable*. https://www.nngroup.com/articles/skeleton-screens/ · https://www.nngroup.com/articles/progress-indicators/
- [F22] Laws of UX (Yablonski): Hick, Fitts, Jakob, limiar de Doherty (secundária, compila os artigos originais). https://lawsofux.com/

## Formulários e microcopy

- [F23] GOV.UK Design System. *Error message*, *Error summary* e *Recover from validation errors*. https://design-system.service.gov.uk/components/error-message/ · https://design-system.service.gov.uk/components/error-summary/ · https://design-system.service.gov.uk/patterns/validation/
- [F24] Baymard Institute. *Field Label UX: Place Labels Above the Field* e *Mobile Form Usability: Never Use Inline Labels*. https://baymard.com/blog/mobile-form-usability-label-position · https://baymard.com/blog/mobile-forms-avoid-inline-labels
- [F25] Microsoft. *Writing style — Windows apps*. https://learn.microsoft.com/en-us/windows/apps/design/style/writing-style
- [F26] Atlassian Design System. *Button — usage*. https://atlassian.design/components/button/usage
- [F27] Apple. *Human Interface Guidelines — Buttons* e *Accessibility* (alvo de 44×44 pt). https://developer.apple.com/design/human-interface-guidelines/buttons · https://developer.apple.com/design/human-interface-guidelines/accessibility

## Tipografia, movimento, responsividade, sistema

- [F28] Butterick, M. *Practical Typography — Line length* e *Summary of key rules* (45–90 caracteres; 15–25 px na web; entrelinha 120–145%). https://practicaltypography.com/line-length.html · https://practicaltypography.com/summary-of-key-rules.html
- [F29] Google. *Material Design 3 — Easing and duration* (saída mais curta que entrada; duração proporcional à área). https://m3.material.io/styles/motion/easing-and-duration
- [F30] Google. *Material Design 3 — Touch targets* (48×48 dp). https://m3.material.io/foundations/designing/structure
- [F31] web.dev. *Accessible tap targets*. https://web.dev/articles/accessible-tap-targets
- [F32] MDN. *CSS container queries*. https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Containment/Container_queries
- [F33] Design Tokens Community Group. *Design Tokens Format Module 2025.10* (primeira versão estável, 2025-10-28; não é norma W3C). https://www.designtokens.org/tr/2025.10/ · https://www.w3.org/community/design-tokens/2025/10/28/design-tokens-specification-reaches-first-stable-version/

## Anti-"cara de template de IA"

- [F34] Anthropic. *Prompting for frontend aesthetics* (cookbook): convergência distribucional para Inter, Roboto, gradiente roxo sobre branco, pouca animação. https://platform.claude.com/cookbook/coding-prompting-for-frontend-aesthetics · https://github.com/anthropics/claude-cookbooks/blob/main/coding/prompting_for_frontend_aesthetics.ipynb
- [F35] Anthropic. *Improving frontend design through Skills*. https://claude.com/resources/articles/improving-frontend-design-through-skills
- [F36] (secundária, comunidade) funboy322/avoid-ai-design: registro das "correções" que viraram o novo padrão (creme + terracota, mono). https://github.com/funboy322/avoid-ai-design

## Padrões enganosos

- [F37] Comissão Europeia. *The Digital Services Act* (art. 25: proíbe interface enganosa em plataformas online). https://digital-strategy.ec.europa.eu/en/policies/digital-services-act
- [F38] Brignull, H. *Deceptive Design* (catálogo e livro). https://deceptive.design/

## Como bons times fazem revisão de design

- [F39] GitLab Handbook. *Merge Request Reviews* (Product Designer revisa todo MR com mudança visível ou de leitor de tela; sempre num ambiente rodando, porque captura de tela esconde hover e acessibilidade; não-bloqueante marcado como tal; follow-up com rótulo "Deferred UX"). https://handbook.gitlab.com/handbook/product/ux/product-designer/mr-reviews/
- [F40] GitLab Docs. *Code Review Guidelines* (tabela de aprovação: mudança de UX aprovada por Product Designer) e *Design and user interface changes*. https://docs.gitlab.com/development/code_review/ · https://docs.gitlab.com/development/contributing/design/
- [F41] Conventional Comments (rótulos `issue`, `suggestion`, `nitpick`; decorações `blocking`/`non-blocking`). https://conventionalcomments.org/
- [F42] NN/g. *Design Critiques: Encourage a Positive Culture to Improve Products* (crítica amarrada a objetivos, não a gosto; facilitador; escopo combinado antes). https://www.nngroup.com/articles/design-critiques/
- [F43] Playwright. *Visual comparisons* (`toHaveScreenshot`, máscaras, limiar). https://playwright.dev/docs/test-snapshots

## E-mail e relatório HTML (fechamento de 2026-12-08)

- [F44] Adobe Experience League (Marketo Engage). *Design accessible content* (`role="presentation"` só em tabela de layout; `lang` no `<html>`). https://experienceleague.adobe.com/en/docs/marketo/using/product-docs/email-marketing/email-designer/accessible-content
- [F45] UW–Madison Information Technology. *HTML email accessibility and usability*. https://it.wisc.edu/learn/make-it-accessible/html-email-accessibility-and-usability/
- [F46] Litmus. *Build Accessible Emails: How to Make Your Code More Accessible* (secundária, de fornecedor; texto puro, tema escuro). https://www.litmus.com/blog/7-simple-tricks-to-make-your-email-code-more-accessible
- [F47] Can I email (tabelas de suporte a HTML e CSS por cliente de e-mail): https://www.caniemail.com/features/css-variables/ · https://www.caniemail.com/features/html-style/ · https://www.caniemail.com/features/css-position/ · https://www.caniemail.com/features/css-display/

## Notas sobre as fontes

- WCAG 2.2 é a referência técnica atual. A WCAG 3 continua rascunho em 2026-12-08 [F4], e a lei ainda cita WCAG 2.1 AA nos EUA [F10] e na referência harmonizada da UE [F9]; a NBR 17225 já segue a 2.2 [F11]. Como a 2.2 contém a 2.1, revisar contra 2.2 AA cobre as três.
- Os números de cobertura de teste automático [F14] são do próprio fornecedor. O GOV.UK [F13] chega à mesma conclusão sem número: ferramenta automática não basta.
- As datas e percentuais de fontes secundárias ([F22], [F36], [F46]) não foram conferidos nos originais. Algumas páginas do Can I email [F47] têm meses ou anos sem atualização: conferir a página viva antes de decidir por um cliente.
