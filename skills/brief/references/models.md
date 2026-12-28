# Models: when to use them and how to brief them

Verified: 2026-12-28, for Opus 5.6, Sonnet 5.6, Haiku 5.5, Fable 5.2.
If a newer model is in use, or this date is more than 3 months old, tell the user and check the sources below before relying on it.

## Choosing

| Model | Use for | Starting effort |
|---|---|---|
| Haiku 5.5 | Search, extraction, classification, high volume | medium; low only for short, simple jobs |
| Sonnet 5.6 | Bug fixes, scoped code, data analysis, content | medium |
| Opus 5.6 | Long autonomous coding, large refactors, systems design | medium; try low where quality holds |
| Fable 5.2 | Hours-long runs or reasoning where Opus falls short at high effort | high |

Adjust effort before changing model. Backend or frontend does not decide the model; difficulty and scope do. Thinking cannot be turned off on Sonnet 5.6, Opus 5.6 or Fable 5.2: lower the effort instead.

## Briefing any model

- State the outcome and the reason for each unusual constraint.
- Long material first, the request last.
- 3 to 5 varied examples when the format matters.
- Give a way to check the result.

## Briefing one model

**Haiku 5.5**: at low and medium effort it may report code as done without running it, so name the check to run. In long prompts at low effort it can stop early or search too little; say when the job counts as finished.

**Sonnet 5.6**: can ask too much or make extra edits. Say which choices it may make alone and ask for the smallest complete change. It follows format rules literally, so drop rules you do not need. Ask it to report failures, assumptions and anything untested.

**Opus 5.6**: may stop over minor side effects; say which steps need approval and that the rest do not. Keeps visual work plain unless asked for more. At low or medium effort, ask it to work out calculations before giving a number.

**All of them**: do not ask for the reasoning to be written in the answer; it can trigger a refusal.

## Sources

- https://platform.claude.com/docs/en/about-claude/models/choosing-a-model
- https://platform.claude.com/docs/en/build-with-claude/effort
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-6
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-sonnet-5-6
- https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-haiku-5-5
