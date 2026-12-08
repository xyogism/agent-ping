# Phone-ping convention for agents

A rule you can hand to every agent in your system (paste it into their instructions). It assumes the [`agent-ping`](bin/agent-ping) command is installed and `AGENT_PING_*` is configured in the agent's environment.

Design principle: **it is better to ping a little too much than too little.** The human can mute a topic; they cannot recover a missed approval.

## How to ping

```
agent-ping "<your agent name>" <urgent|high|normal|low> <reason> "<context>"
```

- `reason`: `approval`, `question`, `inbox`, `blocked`, `done`, or `info`.
- `context`: one or two plain sentences: what it is about, what you need, and where to answer.
- The command prints only `ntfy status: <code>`. 200 means sent. If it says the token is missing, say so in your chat instead of retrying.

## When to ping (when in doubt, ping)

1. **Approval needed, ping first.** Before any call that will raise an approval card, and after a safety check blocks you and you are about to request approval (`approval`).
2. **Any question the human must answer, ping immediately** when you ask it. Optionally schedule a follow-up a few minutes out that pings again if there is no answer (`question`).
3. **Watched inbox, ping on every external message** (buyer, bank, company, person), with the sender and a one-line summary only, never the body (`inbox`).
4. **Blocked**: you cannot continue without a sign-in, a 2FA code, a captcha, a file or a missing credential (`blocked`).
5. **Done, when the human is waiting** on the result, or it failed (`done`).
6. **Anything time-sensitive**: security alerts, money moved, a deadline (`info`).

Scheduled or event-driven runs follow the same rules.

## Urgency

| urgency | ntfy priority | use for |
|---|---|---|
| `urgent` | 5 (breaks through Do Not Disturb) | money, security, or a deadline within the hour |
| `high` | 4 | the human is blocking you right now, an approval is waiting, or an outside person is waiting today |
| `normal` | 3 | questions and results that can wait a few hours |
| `low` | 2 | FYI |

## Never

- No secrets, passwords, one-time codes, full account numbers or private message bodies in a ping. Messages sit on the server in plaintext for a while.
- Never ping anyone but the owner of the topic.
- Do not retry in a loop. A 429 means stop. A shared egress IP gets a burst allowance and then a steady rate, so pinging often is fine, flooding is not.

## Hardening (optional)

Give agents a **write-only** ntfy token on the topic (an `agents` user with write-only access), so a leaked agent credential can send a ping but cannot read your notifications.
