# agent-ping

A tiny CLI that lets an AI agent (or any script) **tap a human on the shoulder** through a self-hosted [ntfy](https://ntfy.sh) server: one command, one push notification on your phone.

I run a team of AI agents that coordinate parts of my life and business. They do a lot on their own, but some things need a human: an approval, a sign-in code, a question only I can answer. Agents are good at *asking* and bad at *knowing when I've seen it*. `agent-ping` is the "human in the loop" primitive that fixes that: a single, boring, auditable command that every agent shares, with a written [convention](CONVENTION.md) for when to use it and when not to.

*Built with Grok: the script and the convention doc were written and iterated on with Grok-powered agents, which are also its heaviest users.*

## Install

```sh
git clone https://github.com/xyogism/agent-ping
install -m 755 agent-ping/bin/agent-ping ~/.local/bin/
```

Needs `bash`, `curl` and `python3` (stdlib only).

## Configure

```sh
export AGENT_PING_URL=https://ntfy.example.com   # your ntfy server
export AGENT_PING_TOPIC=my-private-topic         # topic your phone subscribes to
export AGENT_PING_TOKEN=...                      # optional: bearer token with write access
```

Keep the token in your secret store or the agent's environment, never in a repo or chat. It is sent to `curl` on stdin, so it never appears in the process list or in output.

## Use

```sh
agent-ping "<agent name>" <urgent|high|normal|low> <reason> "<context>"

agent-ping "builder" high approval "Deploy is ready; need a yes/no. Answer in the builder chat."
agent-ping "scraper" low done "Nightly export finished."
agent-ping --dry-run "builder" normal question "Which branch?"   # prints the JSON, sends nothing
```

`reason` is one of `approval`, `question`, `inbox`, `blocked`, `done`, `info`. Urgency maps to ntfy priority (`urgent`=5 breaks through Do Not Disturb, `high`=4, `normal`=3, `low`=2) and each reason gets an emoji tag so you can triage from the lock screen. The command prints only `ntfy status: <http code>` and exits non-zero unless the server answered 200.

## The convention

[CONVENTION.md](CONVENTION.md) is the rule I give every agent: when to ping (approval needed, a question for the human, an external message arrived, blocked, done, anything time-sensitive), how urgent each case is, and what must never go in a ping (secrets, codes, private message bodies).

## Tests

```sh
tests/test.sh
```

Spins up a throwaway local HTTP server and checks the payload, the auth header, and input validation.

## License

MIT
