# Fenix

A private, self-hosted Rails app driving image generation through
ComfyUI. Text-to-image is the first surface; further modes land as
clients of the same abstractions.

## Stack

Rails 8.1 · Ruby 4.0 (`.ruby-version`, chruby) · PostgreSQL · GoodJob ·
Solid Cache/Cable · Tailwind (no Node) · Hotwire · importmap · Phlex
(all-Ruby views). No Redis anywhere, ever.

## View layer

Phlex components live in `app/components/`: the shared component kit is
`app/components/kit/` (`Components::Kit::*` — every surface composes
from it, the law is "pages render kit components and nothing else"),
and pages sit in `app/components/pages/` (`Components::Pages::*`)
composing kit components. Controllers render Phlex directly with
`layout: false`; `Components::Kit::PageShell` is the layout. All styling
is component classes in `app/assets/stylesheets/kit.css` under
`@layer components` — zero Tailwind utilities in markup, kit internals
included.

## Running it

```
bin/dev          # foreground server (respects FENIX_PORT/PORT)
bin/dev start    # daemon: web + GoodJob workers + Tailwind watcher
bin/dev restart  # the habit, not kill
bin/dev status|stop|logs
```

Self-hosted assumptions: PostgreSQL and a ComfyUI endpoint reachable
from the app, configured via `FENIX_*` environment variables — see
AGENTS.md for the full list.

## Development

lefthook gates every commit (rubocop + reek on staged files); CI runs
rubocop + reek + RSpec on every PR and merges on green. `bin/quality`
runs the local gates on demand.
