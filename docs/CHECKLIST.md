# Checklist

| Id | Feature | Depende de | Estado | Prova |
|---|---|---|---|---|
| T1 | O autor testa à mão, num jogo, a build de `dev` | | todo | |
| D1 | Outcome guarda `rolled` e `foe_rolled` | | dev | em `main` desde `afd3181`; o Pocket Festival e o Scrap Tribes já usam |
| D2 | PathManager e AssetManager acham o arquivo exportado | | dev | em `main` desde `d58f38e`; o Scrap Tribes já usa |
| T2 | O clone próprio, o Flow e o `CLAUDE.md` | | dev | `flow.py` abre o cabeçalho; `flow.py --workspace` lista a lib |
| T3 | [P] O projeto-hospedeiro da suíte | | todo | |
| T4 | O pf na D5Star `v0.17.1` (sessão do pf) | | done | pf 0.43.8 (`1627ca6`, T12 do pf): o submódulo em `57d0103` (`v0.17.1`); a suíte inteira (674) e a build exportada, conferidas pela cabeça no git do pf em 2026-12-03 |
| T5 | O pf com a `w4v3s` como submódulo (sessão do pf) | | done | pf `7ef2e1b` + `1627ca6`: `addons/w4v3s` = Slaxis/w4v3s `f2dbfb8` (`v0.1.0`); `game/modules/w4v3s` = `module/` da lib = `0a3bba25` em 934010f, em HEAD e na lib; `tests/test_w4_copia.gd` vigia a cópia; `uses` com `w4v3s` |
| T6 | O sw1 no Flow (sessão do sw1) | | todo | |
| T7 | O sw1 na D5Star `v0.17.1` (sessão do sw1) | T6 | todo | |
| T8 | A H3X4X e a C4RD5 no GitHub | T11 | done | 2026-12-03: o autor criou `Slaxis/h3x4x` e `Slaxis/c4rd5`; a cabeça enviou `main`, `dev` e `v0.1.0`; `ls-remote` = local (h3x4x `93964b0f`, c4rd5 `5e5f34a1`) |
| T9 | O sw1 com a H3X4X e a C4RD5 como submódulos (sessão do sw1) | T8, T6 | todo | |
| T10 | [P] `Gaming/` como repo git | | done | 2026-12-03: `git init` em `Gaming/` (`0a80e41`), só `CLAUDE.md`, `.claude/`, `.gitignore` e `.gitattributes`; os projetos ficam fora; sem remoto; `flow.py --workspace` igual |
| T11 | As letras dos ids e a versão inicial das libs | | done | 2026-12-03: mantidas as recomendadas (`D/H/K/A/S`, 0.1.0); o autor criou os repos com esses nomes sobre a proposta |
| T12 | Apagar o `FLOW-SETUP.md` | T9 | todo | |
| T13 | O SW4RM, com o histórico do F00LZ | T9 | todo | |
| D3 | O major das Things (escopo do autor) | T13 | todo | |
| D4 | A D5Star acha o módulo que uma lib traz (w4v3s:R1) | | todo | |
| T14 | FlagFootballManager e SugarLoaf no workspace | | todo | |
| T15 | Os jogos da LXZ no workspace | | todo | |
