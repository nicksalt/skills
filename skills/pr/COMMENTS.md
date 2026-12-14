# Leaving PR comments

Applies to every comment an agent posts on the user's behalf, on GitHub or Azure DevOps.

## Bots and people

Reply to review bots (Greptile, Macroscope, CodeRabbit, docs bots and the
like) yourself, then resolve the thread.

Leave replies to people to the user. When a person's review comment asks for a
change, verify and fix it as you would a bot finding, then draft the reply for
the user: what changed (or why you declined), the commit, any before/after
evidence, and the thread link. Write it in the user's voice skill, if one is
installed, and without the attribution note, since the user posts it as their
own. Hand the draft over in your next message and leave the thread open, its
status unchanged. A comment that asks for no change gets no draft: name it in
your report.

Reply to a person yourself only when the user asks you to, in the format
below.

## Format

On GitHub, prefix the comment with this note callout:

```md
> [!NOTE]
> 🤖 **<model> responding on behalf of <user>**

Actual comment starts here.
```

Use the human-readable model name the harness, runtime info or model catalog
reports (not a raw slug), and the user's name or GitHub login. Trust the
reported model name even when it is newer than your training cutoff.

Name the harness alone only when it exposes no model, and never substitute
another model's name.

Azure DevOps doesn't render GitHub callouts. Start the comment with this line instead, followed by a blank line:

```md
> 🤖 **<model> responding on behalf of <user>**
```

Before posting, check the entire comment, including quoted text and
attachments, for secrets and private details.

Keep the attribution inside the note and the actual reply outside it. The
context line must start with the robot emoji. Do not add a horizontal rule,
Setext underline, heading, signature footer, or a second attribution.

Apply this format to top-level PR comments, inline review comments, replies to
bots or reviewers, and written explanations used before resolving or
dismissing feedback. Do not add it to PR descriptions, commit messages, or text
the user explicitly asked to post verbatim without attribution.

Write the comment itself in a direct style:

- Lead with the conclusion.
- Cite the relevant code, behavior, check, or reproduction.
- Keep it concise and avoid filler, canned thanks, or status narration.
- Distinguish verified facts from judgment.

Preview the final Markdown before posting so quoting and blank lines render as
shown. After posting, verify that the platform returned the comment, review or thread ID.
Resolve a review thread only after its response was posted successfully.
