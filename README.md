# Regia

Plugin per Claude Code che fa due cose:

1. **Prepara il task prima di eseguirlo.** Trova cosa manca, fissa un criterio verificabile di "fatto" e assegna ogni parte al modello più economico in grado di farla bene.
2. **Tiene aggiornato il contesto del progetto.** Un file breve, `.claude/context.md`, che ogni nuova sessione carica da sola.

Stato: v0.1.0, sperimentale. Il risparmio di token **non è ancora misurato**: vedi [Misurare](#misurare).

## Installazione

In Claude Code:

    /plugin marketplace add GianlucaDeNardi/regia
    /plugin install regia@gianlucadenardi

Senza GitHub, da una copia locale della cartella:

    /plugin marketplace add ./regia
    /plugin install regia@gianlucadenardi

Servono `git` e `bash` (su Windows, Git Bash).

## Uso

| Comando | Cosa fa |
|---|---|
| `/regia:context` | Crea o aggiorna il contesto del progetto. Da lanciare una volta per progetto |
| `/regia:brief <task>` | Prepara il task, sceglie i modelli ed esegue |

Claude può attivare `brief` anche da solo sui task ambigui o ampi. Quelli piccoli e chiari partono subito.

## Agenti

| Agente | Modello | Effort | Compito |
|---|---|---|---|
| `scout` | Haiku | medium | Cerca nel codice, sola lettura |
| `builder` | Sonnet | medium | Implementa una modifica ben delimitata |
| `verifier` | Opus | medium | Controllo indipendente, solo per modifiche ad alto rischio |

Di norma lavora la sessione corrente, senza agenti: ognuno parte da zero e ha un costo. Il task si divide solo se le parti non toccano gli stessi file e ogni brief si regge da solo.

## Come si aggiorna il contesto

- A fine risposta uno script conta i file cambiati dall'ultimo aggiornamento, senza usare token. Da 5 in su chiede a Claude di aggiornare il contesto, al massimo una volta per sessione.
- All'avvio, se il contesto è rimasto indietro, una riga avvisa Claude di fidarsi del codice.
- Le righe superate vengono sostituite, non accumulate. Il limite è 120 righe.
- Un controllo segnala percorsi inesistenti e possibili segreti. Riconosce solo i formati più comuni: rileggi il file prima di pubblicarlo.

Per cambiare la soglia: variabile d'ambiente `REGIA_CONTEXT_THRESHOLD` (`0` disattiva l'automatismo).

`.claude/context.md` va nel repo, quindi è pubblico quanto il repo. La memoria automatica di Claude Code resta invece sul tuo computer: le due cose convivono.

## Misurare

Prendi 10 task reali già svolti e rifalli da uno stesso commit in tre modi: Sonnet da solo, `opusplan`, Regia. Per ognuno annota:

| Task | Modo | Costo (`/usage`) | Correzioni manuali | Test superati |
|---|---|---|---|---|

Se Regia non batte `opusplan` su costo o correzioni, va semplificata o abbandonata.

## Manutenzione

Le indicazioni sui modelli stanno solo in [`skills/brief/references/models.md`](skills/brief/references/models.md), con data di verifica e fonti ufficiali. È il file da aggiornare quando esce un nuovo modello.

I file letti dal modello sono in inglese; le risposte arrivano nella lingua dell'utente.

    bash tests/context_test.sh
    claude plugin validate --strict .
