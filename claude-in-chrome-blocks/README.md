# Claude in Chrome: "This site is not allowed due to safety restrictions" (Amazon), tested

Since December 5, 2026, Claude in Chrome refuses Amazon's store fronts with:

```
This site is not allowed due to safety restrictions.
```

On December 8, 2026 (05:56-06:00 UTC) I gave 14 addresses to Claude in Chrome's `navigate` tool from Claude Code, one by one, in one tab, and wrote down only whether it opened the address or returned the error. Nothing on any page was clicked or read.

| Address | Result |
|---|---|
| www.amazon.com, www.amazon.in, www.amazon.co.uk, www.amazon.de, www.amazon.co.jp | blocked |
| sellercentral.amazon.com, sellercentral.amazon.de, vendorcentral.amazon.com, kdp.amazon.com, advertising.amazon.com, aws.amazon.com | opened |
| www.ebay.com, www.flipkart.com, github.com | opened |

Full log: [run-2026-12-08.md](run-2026-12-08.md). On December 5 the main report ([anthropics/claude-code#114233](https://github.com/anthropics/claude-code/issues/114233)) also had advertising.amazon.com and KDP reports blocked, so the block was narrower by December 8. Only the home page of each store was tried; the table is only true for that date.

Write-up with what Anthropic's help pages say and what you can do: https://nilaykabariya.blog/agents/claude-in-chrome-this-site-is-not-allowed-due-to-safety-restrictions
