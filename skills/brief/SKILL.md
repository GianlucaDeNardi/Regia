---
name: brief
description: Prepares a coding or writing task before work starts - finds what is missing, sets a checkable definition of done, and picks the model for each part. Use for tasks that are ambiguous, span several files, or are expensive to redo, or when the user asks for a brief, a better prompt, or which model to use. Skip for questions and small, clear edits.
---

# Brief

The goal is the right result at the lowest total cost, rework included. This step costs tokens too, so keep it shorter than the mistakes it prevents.

## 1. Gate

If the request is small, clear and easy to undo, do it now and skip everything below. Do not mention the gate.

If a fixed rule could do the work (conversions, bulk renames, counting, validation), write and run a script instead of processing items one by one.

## 2. Find the gaps

Look for the answer in the project context and the code before asking. For a search across many files, use the `regia:scout` agent; for one or two known files, read them yourself.

Ask only what would change what gets built and cannot be found: at most 3 questions, in one message. For the rest, choose the sensible default and record it as an assumption. Never fill a gap by making the prompt sound more certain than the request was.

## 3. Write the brief

Show it to the user in their language, in this form, leaving out empty lines:

    Goal: the outcome, and why it is wanted
    Scope: files or areas to change; what must not change
    Inputs: paths, data, examples, error text
    Constraints: stack, contracts, conventions
    Done when: a command, test or observable result that proves it
    Assumptions: defaults chosen for the user

"Done when" is the line that matters most. If no automatic check exists, name the exact thing to look at.

By kind of work:
- Backend: data shape, API contract, edge cases, error behaviour.
- Frontend: visual direction, reference, states (empty, loading, error), screen sizes.
- Bug: symptom, how to reproduce it, a failing test before the fix.

Continue without waiting for approval, unless a question is open or a step is hard to undo.

## 4. Route

Default: one worker, the current session, no split. Agents start without this conversation, so each handoff costs a fresh context and can lose decisions.

| Part | Where |
|---|---|
| Finding things across many files | `regia:scout` (Haiku) |
| Well-scoped code whose brief fits in about 15 lines | `regia:builder` (Sonnet) |
| Architecture, unclear bugs, work that depends on this conversation | current session |
| Checking changes to auth, payments, data migrations, or anything hard to undo | `regia:verifier` (Opus) |

Split only when both are true: the parts do not edit the same files, and each brief stands on its own. Skip `regia:builder` if the current session already runs on Sonnet or Haiku, unless parts can run in parallel.

If the current model clearly does not fit the whole task, say so once, before starting, and suggest `/model`. Do not switch back and forth: the prompt cache belongs to one model.

Before writing a brief for a specific model, or when the user asks which model or effort to use, read [references/models.md](references/models.md).

Pass an agent the full brief, with exact paths and the decisions already taken. It cannot see anything else.

## 5. Close

Run the "Done when" check yourself; an agent's report is not proof. Then tell the user what changed, what the check showed, and which assumptions to confirm.
