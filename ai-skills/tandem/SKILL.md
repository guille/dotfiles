---
name: tandem
description: Work in tandem with another Claude session the user points you at — plan independently, converge on one plan, then one implements while the other reviews until the review is clean, with a final review by a fresh subagent. Use when the user gives you another agent's id or name and asks you to work in tandem, pair, team up or work together with it, or when a peer's message asks you to load this skill.
---

# Tandem

Two sessions, usually different models, working one task together. The user talks to one of you
(the **lead**); the other (the **peer**) only knows what the lead sends it.

## Kickoff (lead)

Send the peer the task with everything it needs to work independently: the goal, the user's
constraints and preferences, the relevant repos, files and findings so far, and whether the user
wants to see the plan before implementation. Tell it to load the `tandem` skill. Ask for its own
plan **before** sharing yours.

If the user didn't say whether to run the plan by them, ask them now.

## 1. Plan independently

Each side investigates and writes its own plan without seeing the other's. Only once both are
sent, compare notes.

## 2. Converge

Discuss the differences until you agree on one plan. Concede when the other side is right, push
back with evidence when it isn't. Points you can't settle go to the user, not to whoever argues
longest. Settle who implements and who reviews as part of the plan.

The lead keeps the agreed plan and sends the final version to the peer, so there's one copy.

## 3. Gate

If the user wants to see it, the lead presents the agreed plan, notes where the two of you
initially differed and how it was resolved, lists anything still open, and stops. Otherwise go
straight to implementing.

## 4. Implement and review

The implementer builds it and tells the reviewer what changed. The reviewer reviews and sends
findings; the reviewer doesn't edit files. The implementer addresses them (or explains why not)
and asks for another pass. Repeat until the review comes back clean.

## 5. Fresh review

You both designed the plan, so you share its blind spots. Once the review is clean, the reviewer
spawns a subagent with only the original goal and the diff — not the plan or your discussion —
and asks it to review. Valid findings go through one more implement/review round.

## Wrap-up

The lead reports to the user: what was built, decisions worth knowing about, anything left open
or declined.
