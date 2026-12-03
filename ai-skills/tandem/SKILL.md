---
name: tandem
description: Work in tandem with another Claude session the user points you at — plan independently, converge on one plan and the axes it will be reviewed on, then one implements while the other reviews until every axis is clean, with a final review by a fresh subagent. Use when the user gives you another agent's id or name and asks you to work in tandem, pair, team up or work together with it, or when a peer's message asks you to load this skill.
---

# Tandem

Two sessions, usually different models, working one task together. The user talks to one of you
(the **lead**); the other (the **peer**) only knows what the lead sends it.

The bar is a design you'd be content to maintain, not a diff that works. Extra review rounds are
expected and cost less than a weak design reaching the user: don't stop at the first pass that
finds no bugs.

## Kickoff (lead)

Send the peer the task with everything it needs to work independently: the goal, the user's
constraints and preferences, the relevant repos, files and findings so far, and whether the user
wants to see the plan before implementation. Tell it to load the `tandem` skill. Ask for its own
plan **before** sharing yours.

Split facts, duplicate judgement: assign the questions that have one factual, verifiable answer to avoid needlessly duplicating work, and keep independence for the ones that have many.

If the user didn't say whether to run the plan by them, ask them now.

## 1. Plan independently

Each side investigates and writes its own plan without seeing the other's. Only once both are
sent, compare notes.

## 2. Converge

Discuss the differences until you agree on one plan. Concede when the other side is right, push
back with evidence when it isn't. Points you can't settle go to the user, not to whoever argues
longest. Settle who implements and who reviews as part of the plan.

Agree on the **review axes** as part of the plan. Two are always on the list:

- **Correctness**: it does what was asked, including the edge cases.
- **Design**: architecture, clarity and maintainability. Invariants hold by construction rather
  than by assertion or convention; arithmetic and rules live in small pure functions with tests;
  state that must change together can only change together; functions and parameter lists don't
  grow; there is one source of truth for each fact.

Add whichever others the task calls for: performance, UX, user delight, security, compatibility,
and so on. For each axis write one line saying what good means for this task and how it will be
checked (a measurement, a test, a read of the code).

The lead keeps the agreed plan and axes and sends the final version to the peer, so there's one
copy. For a trivial change the lead may say so at kickoff and keep only correctness; the wrap-up
then says the design pass was skipped.

## 3. Gate

If the user wants to see it, the lead presents the agreed plan and the review axes, notes where
the two of you initially differed and how it was resolved, lists anything still open, and stops.
Otherwise go straight to implementing.

## 4. Implement and review

The implementer builds it and tells the reviewer what changed. The reviewer reviews and sends
findings; the reviewer doesn't edit files. The implementer addresses them (or explains why not)
and asks for another pass.

The reviewer gives a verdict **per axis**, each time:

- Review against the source (the user's ask, the proposal), not only the agreed plan. List every
  requirement that was weakened, replaced or dropped; one without a stated reason is a finding.
- Passing checks on one axis says nothing about another. Tests, benchmarks and screenshots
  passing is not a design verdict.
- Before calling the design axis clean, write the strongest case that the design is wrong or
  could be simpler, and name the one thing you'd change with another day. "Nothing" needs a
  reason.
- When you are anchored on the plan for an axis (design usually), spawn a subagent for that axis
  alone, with the goal, the diff and the axis's definition, and treat its findings as your own.

Repeat until every agreed axis is clean. An axis you didn't review is not clean; say so. A
finding the implementer disagrees with goes to the user as an open point, it isn't dropped.

## 5. Fresh review

You both designed the plan, so you share its blind spots. Once every axis is clean, the reviewer
spawns a subagent with only the original goal, the review axes and the diff — not the plan or
your discussion. Ask it two things: what is wrong, per axis, and how it would have built this
from the goal alone compared with what was built. Valid findings go through another
implement/review round, and anything that changed gets its checks rerun.

## Wrap-up

The lead reports to the user: what was built, the verdict on each review axis (including any
skipped or waived, and why), what the design enforces by construction versus only checks or
leaves to convention, decisions worth knowing about, and anything left open or declined.
